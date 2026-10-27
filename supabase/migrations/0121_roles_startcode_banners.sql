-- 0121 Three changes asked for on 27 Oct 2026.
--
-- 1. Staff and customer accounts are SEPARATE. Until now one phone number had
--    one sign-in account, and the login looked for a staff row first - so an
--    owner could never be a customer of any salon from that number, and the
--    two roles shared one account. Now the app says which it is signing in
--    as: the customer flow, or "Sign in as salon owner / staff". Each kind
--    gets its OWN account (auth_identities is keyed on phone AND kind), so
--    the staff account reaches only public.users and the customer account
--    only public.customers: nothing about one role leaks into the other's
--    session. An app that does not say (an older build) gets the old
--    behaviour - staff first - so nobody's sign-in changes under them.
--    Binding is untouched: one number, one CUSTOMER binding (RULES 4).
--
-- 2. The start code from the moment of booking. 0084 showed it only on the
--    day of the visit; a customer who booked for Saturday saw no code and
--    assumed none would come. my_start_code(booking) shows it on the booking
--    itself - the same code, to its own customer only, while it can be used.
--
-- 3. Banners an owner (or manager) uploads, for their customers' home screen.
--    The image lives in the public brand bucket under the salon's own folder,
--    written by the join Worker only for a signed-in owner or manager of THAT
--    salon (join/src/worker.ts); this table holds which banners show, in what
--    order, between which dates, and what a tap does.

-- ---------------------------------------------------------------------------
-- 1. One account per phone PER KIND
-- ---------------------------------------------------------------------------

alter table public.auth_identities
  add column kind text not null default 'customer' check (kind in ('customer', 'staff'));

-- An account already attached to a staff row (and to no customer) is a staff
-- account.
update public.auth_identities ai set kind = 'staff'
 where exists (select 1 from public.users u where u.auth_user_id = ai.auth_user_id)
   and not exists (select 1 from public.customer_identities ci where ci.auth_user_id = ai.auth_user_id);

alter table public.auth_identities drop constraint auth_identities_pkey;
alter table public.auth_identities add primary key (phone_hash, kind);

-- What this login is for, chosen by the app before the code is checked.
alter table public.otp_challenges
  add column login_as text not null default 'auto' check (login_as in ('auto', 'customer', 'staff'));

create or replace function public.otp_choose_role(p_challenge_id uuid, p_as text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_as not in ('auto', 'customer', 'staff') then
    raise exception 'otp_choose_role: unknown role %', p_as;
  end if;
  update public.otp_challenges set login_as = p_as
   where id = p_challenge_id and consumed_at is null;
end;
$$;

revoke all on function public.otp_choose_role(uuid, text) from public, anon, authenticated;
grant execute on function public.otp_choose_role(uuid, text) to service_role;

-- Which kind of account a challenge signs into. 'auto' is the old rule: staff
-- if the number is an active login of this salon, else customer.
create or replace function app.login_kind(p_challenge_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
           when c.login_as = 'staff' then 'staff'
           when c.login_as = 'customer' then 'customer'
           when exists (select 1 from public.users u
                         where u.salon_id = c.salon_id and u.phone_hash = c.phone_hash
                           and u.active) then 'staff'
           else 'customer'
         end
    from public.otp_challenges c
   where c.id = p_challenge_id
$$;

create or replace function public.otp_complete(p_challenge_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row   public.otp_challenges%rowtype;
  v_kind  text;
  v_auth  uuid;
  v_email text;
begin
  update public.otp_challenges
     set consumed_at = now()
   where id = p_challenge_id
     and consumed_at is null
     and expires_at > now()
  returning * into v_row;

  if v_row.id is null then
    return jsonb_build_object('ok', false, 'reason', 'expired');
  end if;

  v_kind := app.login_kind(p_challenge_id);

  select auth_user_id into v_auth
    from public.auth_identities where phone_hash = v_row.phone_hash and kind = v_kind;

  -- The account's own address when it exists (older staff accounts were made
  -- under the customer form); a new one gets the form for its kind.
  select u.email into v_email from auth.users u where u.id = v_auth;

  return jsonb_build_object(
    'ok', true,
    'salon_id', v_row.salon_id,
    'kind', v_kind,
    'identity', coalesce(v_email,
      encode(v_row.phone_hash, 'hex')
        || case when v_kind = 'staff' then '@staff.craysalon.invalid'
                else '@phone.craysalon.invalid' end),
    -- null means "first login - create the account and record it".
    'auth_user_id', v_auth
  );
end;
$$;

create or replace function public.otp_link_identity(p_challenge_id uuid, p_auth_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hash bytea;
begin
  select phone_hash into v_hash
    from public.otp_challenges
   where id = p_challenge_id
     and consumed_at is not null
     and consumed_at > now() - interval '5 minutes';

  if v_hash is null then
    raise exception 'otp_link_identity: no recently completed challenge %', p_challenge_id;
  end if;

  insert into public.auth_identities (phone_hash, auth_user_id, kind)
  values (v_hash, p_auth_user_id, app.login_kind(p_challenge_id));
end;
$$;

-- otp_finish_login: the 0034 body, with the role chosen rather than assumed.
create or replace function public.otp_finish_login(
  p_challenge_id uuid,
  p_auth_user_id uuid,
  p_consents     jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hash     bytea;
  v_salon    uuid;
  v_staff    record;
  v_bound    record;
  v_customer uuid;
  v_phone    text;
  v_kind     text;
begin
  select phone_hash, salon_id, phone into v_hash, v_salon, v_phone
    from public.otp_challenges
   where id = p_challenge_id
     and consumed_at is not null
     and consumed_at > now() - interval '5 minutes';

  if v_hash is null then
    raise exception 'otp_finish_login: no recently completed challenge %', p_challenge_id;
  end if;

  v_kind := app.login_kind(p_challenge_id);

  -- The plaintext number has done its only job the moment we are here. Wipe
  -- it now, whichever way this login turns out.
  update public.otp_challenges set phone = null where id = p_challenge_id;

  -- 0087: open, not writable - a lapsed salon's own people still log in.
  if not app.salon_open(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  if v_kind = 'staff' then
    select id, role::text as role, auth_user_id into v_staff
      from public.users
     where salon_id = v_salon and phone_hash = v_hash and active
     limit 1;

    -- Asked to sign in as staff with a number the salon has not added: no
    -- customer is made instead - the person asked for the other door.
    if v_staff.id is null then
      return jsonb_build_object('ok', false, 'reason', 'not_staff');
    end if;
    if v_staff.auth_user_id is not null and v_staff.auth_user_id <> p_auth_user_id then
      -- Attached to a different account. Never re-point it silently: that
      -- would hand an owner's access to whoever logged in second.
      return jsonb_build_object('ok', false, 'reason', 'account_conflict');
    end if;
    update public.users set auth_user_id = p_auth_user_id, updated_at = now()
     where id = v_staff.id and auth_user_id is null;
    return jsonb_build_object('ok', true, 'outcome', 'staff', 'role', v_staff.role);
  end if;

  -- The customer's door: a staff row for this number is not looked at. An
  -- owner can be their own salon's customer, on a separate account.
  select salon_id, customer_id, auth_user_id into v_bound
    from public.customer_identities where phone_hash = v_hash;

  if v_bound.salon_id is not null then
    if v_bound.salon_id <> v_salon then
      -- RULES 4.4: name no salon.
      return jsonb_build_object('ok', false, 'reason', 'already_bound');
    end if;
    return jsonb_build_object('ok', true, 'outcome', 'returning');
  end if;

  -- 0087: nobody NEW joins a salon whose subscription has lapsed.
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  insert into public.customers (salon_id, auth_user_id, phone_hash, phone)
  values (v_salon, p_auth_user_id, v_hash, v_phone)
  returning id into v_customer;

  insert into public.customer_identities (phone_hash, auth_user_id, salon_id, customer_id)
  values (v_hash, p_auth_user_id, v_salon, v_customer);

  insert into public.binding_events (phone_hash, kind, to_salon_id)
  values (v_hash, 'bind', v_salon);

  insert into public.consents (salon_id, customer_id, purpose, granted, source)
  values
    (v_salon, v_customer, 'service_communication', true, 'binding'),
    (v_salon, v_customer, 'promotional',
       coalesce((p_consents ->> 'promotional')::boolean, false), 'binding'),
    (v_salon, v_customer, 'whatsapp',
       coalesce((p_consents ->> 'whatsapp')::boolean, false), 'binding'),
    (v_salon, v_customer, 'photos', false, 'binding');

  delete from public.join_intents where phone_hash = v_hash;

  return jsonb_build_object('ok', true, 'outcome', 'bound');
end;
$$;

revoke all on function public.otp_complete(uuid) from public, anon, authenticated;
revoke all on function public.otp_link_identity(uuid, uuid) from public, anon, authenticated;
revoke all on function public.otp_finish_login(uuid, uuid, jsonb) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 2. The start code, on the booking
-- ---------------------------------------------------------------------------

create or replace function public.my_start_code(p_booking_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon    uuid := app.current_salon_id();
  v_customer uuid := app.current_customer_id();
begin
  if v_salon is null or v_customer is null then
    raise exception 'my_start_code: no customer in this session' using errcode = '42501';
  end if;
  -- Only the booking's own customer, only while it can still be used - the
  -- same rule as my_visits_today (0084). Staff never read a code.
  if not exists (select 1 from public.bookings b
                  where b.id = p_booking_id and b.salon_id = v_salon
                    and b.customer_id = v_customer
                    and b.status in ('pending', 'confirmed')) then
    return null;
  end if;
  return app.booking_start_code(v_salon, p_booking_id);
end;
$$;

revoke all on function public.my_start_code(uuid) from public, anon;
grant execute on function public.my_start_code(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Banners
-- ---------------------------------------------------------------------------

create table public.salon_banners (
  id         uuid primary key default extensions.gen_random_uuid(),
  salon_id   uuid not null references public.salons(id) on delete cascade,
  image_url  text not null,
  title      text check (title is null or char_length(title) <= 60),
  -- What a tap does: nothing, or one of the app's own places.
  action     text not null default 'none'
               check (action in ('none', 'book', 'bookings', 'wallet_add', 'refer', 'search')),
  sort       integer not null default 0,
  active     boolean not null default true,
  starts_at  timestamptz,
  ends_at    timestamptz,
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint salon_banners_window check (ends_at is null or starts_at is null or ends_at > starts_at)
);

create index salon_banners_salon_sort_idx on public.salon_banners (salon_id, sort);

alter table public.salon_banners enable row level security;
alter table public.salon_banners force row level security;

-- The salon's owner and managers see every banner, to manage them; everyone
-- else in the salon - customers, stylists - only what is live.
create policy salon_banners on public.salon_banners
  for select to authenticated
  using (salon_id = app.current_salon_id()
         and (app.current_app_role() in ('owner', 'manager')
              or (active
                  and (starts_at is null or starts_at <= now())
                  and (ends_at is null or ends_at > now()))));

revoke all on public.salon_banners from anon, authenticated;
grant select on public.salon_banners to authenticated;

create trigger salon_banners_pulse after insert or update or delete on public.salon_banners
  for each row execute function app.pulse_from_salon_row();

-- Where an uploaded banner may live: the join Worker's brand path, in THIS
-- salon's folder, content-addressed. Nothing else is accepted as an image.
create or replace function app.banner_url_ok(p_salon uuid, p_url text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_url ~ ('^https://craysalon-join\.crayoratech\.workers\.dev/brand/banners/'
                  || p_salon::text || '/[0-9a-f]{64}\.(jpg|png|webp)$')
$$;

create or replace function public.save_salon_banner(
  p_id        uuid,
  p_image_url text,
  p_title     text,
  p_action    text,
  p_active    boolean,
  p_starts_at timestamptz,
  p_ends_at   timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_user  uuid;
  v_id    uuid;
  v_live  integer;
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception 'save_salon_banner: only the owner or a manager' using errcode = '42501';
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'read_only');
  end if;
  if not app.banner_url_ok(v_salon, p_image_url) then
    return jsonb_build_object('ok', false, 'reason', 'image');
  end if;
  if p_ends_at is not null and p_starts_at is not null and p_ends_at <= p_starts_at then
    return jsonb_build_object('ok', false, 'reason', 'dates');
  end if;

  select u.id into v_user from public.users u
   where u.auth_user_id = (select auth.uid()) and u.salon_id = v_salon;

  if p_id is null then
    -- Five at most: a carousel nobody swipes to the end of is clutter.
    select count(*) into v_live from public.salon_banners where salon_id = v_salon;
    if v_live >= 5 then
      return jsonb_build_object('ok', false, 'reason', 'too_many');
    end if;
    insert into public.salon_banners
      (salon_id, image_url, title, action, active, starts_at, ends_at, sort, created_by)
    values
      (v_salon, p_image_url, nullif(btrim(coalesce(p_title, '')), ''), coalesce(p_action, 'none'),
       coalesce(p_active, true), p_starts_at, p_ends_at,
       (select coalesce(max(sort), 0) + 1 from public.salon_banners where salon_id = v_salon),
       v_user)
    returning id into v_id;
  else
    update public.salon_banners
       set image_url = p_image_url,
           title     = nullif(btrim(coalesce(p_title, '')), ''),
           action    = coalesce(p_action, 'none'),
           active    = coalesce(p_active, true),
           starts_at = p_starts_at,
           ends_at   = p_ends_at,
           updated_at = now()
     where id = p_id and salon_id = v_salon
    returning id into v_id;
    if v_id is null then
      return jsonb_build_object('ok', false, 'reason', 'not_found');
    end if;
  end if;
  return jsonb_build_object('ok', true, 'id', v_id);
end;
$$;

create or replace function public.delete_salon_banner(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception 'delete_salon_banner: only the owner or a manager' using errcode = '42501';
  end if;
  delete from public.salon_banners where id = p_id and salon_id = v_salon;
  return jsonb_build_object('ok', true);
end;
$$;

-- Move one banner up (-1) or down (+1) among its salon's.
create or replace function public.move_salon_banner(p_id uuid, p_step integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_ids   uuid[];
  v_i     integer;
  v_j     integer;
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception 'move_salon_banner: only the owner or a manager' using errcode = '42501';
  end if;
  select array_agg(id order by sort, created_at) into v_ids
    from public.salon_banners where salon_id = v_salon;
  v_i := array_position(v_ids, p_id);
  if v_i is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  v_j := v_i + sign(p_step)::integer;
  if v_j >= 1 and v_j <= cardinality(v_ids) then
    v_ids := v_ids[1:least(v_i, v_j) - 1]
             || array[v_ids[greatest(v_i, v_j)], v_ids[least(v_i, v_j)]]
             || v_ids[greatest(v_i, v_j) + 1:];
  end if;
  update public.salon_banners b set sort = x.n, updated_at = now()
    from unnest(v_ids) with ordinality as x(id, n)
   where b.id = x.id and b.salon_id = v_salon;
  return jsonb_build_object('ok', true);
end;
$$;

revoke all on function public.save_salon_banner(uuid, text, text, text, boolean, timestamptz, timestamptz)
  from public, anon;
grant execute on function public.save_salon_banner(uuid, text, text, text, boolean, timestamptz, timestamptz)
  to authenticated;
revoke all on function public.delete_salon_banner(uuid) from public, anon;
grant execute on function public.delete_salon_banner(uuid) to authenticated;
revoke all on function public.move_salon_banner(uuid, integer) from public, anon;
grant execute on function public.move_salon_banner(uuid, integer) to authenticated;
