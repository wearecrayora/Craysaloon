-- 0126 A staff login is added only for a number its holder has proved (6 Dec 2026).
--
-- Since 0106 the owner typed a name and a number and the login existed. The
-- number's holder was never asked. Two things follow from that, and both are
-- this product's own rules turned against a stranger:
--
--   * one number, one active binding (RULES 4.3). An owner who mistypes - or
--     an owner who means it - occupies somebody else's number. That person can
--     then not be added by their own salon, and is told only that the number
--     "already signs in to a salon".
--   * the number is personal data recorded about a person who never agreed to
--     it.
--
-- Now the owner types the name, the number and the role; 2Factor sends a code
-- to THAT number (Crayora's account, the same AUTOGEN/VERIFY as every login,
-- ADR-42); the staff member reads it out; the owner types it in. Only a code
-- 2Factor answers "OTP Matched" to creates the login.
--
--   staff_login_begin     the OWNER, from the app: every check add_staff_login
--                         made, plus SMS limits, BEFORE anything is spent
--   staff_login_record    service_role: the 2Factor session id, after the send
--   staff_login_attempt   service_role: counts the attempt BEFORE the check
--   staff_login_complete  service_role, only after "OTP Matched": re-checks
--                         everything (ten minutes is long enough for the
--                         number to be taken or the cap to be reached) and
--                         creates the login
--
-- The owner can call only the first. Nothing the owner can reach creates a
-- login: public.add_staff_login is dropped, so an older build cannot skip the
-- code - it fails, and the owner updates the app.
--
-- Crayora's console (app_admin.add_salon_login, 0105) is unchanged: an
-- audited operator act, for a salon whose owner is on the phone to support.

-- ---------------------------------------------------------------------------
-- 1. The in-flight verification
-- ---------------------------------------------------------------------------

create table public.staff_login_challenges (
  id              uuid primary key default extensions.gen_random_uuid(),
  salon_id        uuid not null references public.salons (id) on delete cascade,
  -- auth.uid() of the owner who started it. Only the same session finishes it.
  created_by      uuid not null,
  name            text not null check (length(name) between 1 and 80),
  role            text not null check (role in ('manager', 'staff')),
  phone           text not null,
  phone_hash      bytea not null,
  -- 2Factor's session id. Null until the send succeeds; never returned to the
  -- owner's app.
  verification_id text,
  attempts        int not null default 0 check (attempts >= 0),
  created_at      timestamptz not null default now(),
  expires_at      timestamptz not null default now() + interval '10 minutes',
  consumed_at     timestamptz
);

create index staff_login_challenges_salon_idx on public.staff_login_challenges (salon_id, phone_hash);

alter table public.staff_login_challenges enable row level security;
alter table public.staff_login_challenges force row level security;
revoke all on public.staff_login_challenges from public, anon, authenticated;

comment on table public.staff_login_challenges is
  'In-flight 2Factor checks of a staff member''s number while the owner adds them (0126). No policies: only the four staff_login_* definer functions touch it.';

-- ---------------------------------------------------------------------------
-- 2. The owner starts it
-- ---------------------------------------------------------------------------

create or replace function public.staff_login_begin(p_name text, p_phone text, p_role text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_name  text := nullif(btrim(coalesce(p_name, '')), '');
  v_hash  bytea;
  v_phone text;
  v_id    uuid;
begin
  if v_salon is null or app.current_app_role() is distinct from 'owner' or auth.uid() is null then
    raise exception 'staff_login_begin: only the salon''s owner adds logins'
      using errcode = '42501';
  end if;
  if p_role not in ('manager', 'staff') then
    return jsonb_build_object('ok', false, 'reason', 'bad_role');
  end if;
  if v_name is null or length(v_name) > 80 then
    return jsonb_build_object('ok', false, 'reason', 'name_required');
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  begin
    v_hash := app.phone_hash(p_phone);
    v_phone := app.canonical_phone(p_phone);
  exception when others then
    return jsonb_build_object('ok', false, 'reason', 'bad_phone');
  end;

  -- Refusals that need no SMS are given before one is sent.
  if app.login_cap_reached(v_salon, null) then
    return jsonb_build_object('ok', false, 'reason', 'plan_limit',
                              'limit', app.salon_login_cap(v_salon));
  end if;
  if exists (select 1 from public.users u where u.phone_hash = v_hash and u.active) then
    -- THAT it is taken, never where (RULES 4.4).
    return jsonb_build_object('ok', false, 'reason', 'number_in_use');
  end if;

  -- Every send is an SMS Crayora pays for. A salon adds a handful of people a
  -- year; these limits are far above that and far below "drain the account".
  if not app.rate_limit_hit('staff_otp_phone:' || encode(v_hash, 'hex'), 3, interval '10 minutes')
     or not app.rate_limit_hit('staff_otp_phone_day:' || encode(v_hash, 'hex'), 6, interval '1 day')
     or not app.rate_limit_hit('staff_otp_salon:' || v_salon::text, 10, interval '1 hour')
     or not app.rate_limit_hit('staff_otp_salon_day:' || v_salon::text, 30, interval '1 day') then
    return jsonb_build_object('ok', false, 'reason', 'rate_limited');
  end if;

  -- Challenges live minutes; a day of them is kept for a support call, and
  -- each new one clears this salon's older ones (no scheduler needed).
  delete from public.staff_login_challenges
   where salon_id = v_salon and created_at < now() - interval '1 day';

  -- A resend supersedes the earlier code for the same number.
  update public.staff_login_challenges set consumed_at = now()
   where salon_id = v_salon and phone_hash = v_hash and consumed_at is null;

  insert into public.staff_login_challenges (salon_id, created_by, name, role, phone, phone_hash)
  values (v_salon, auth.uid(), v_name, p_role, v_phone, v_hash)
  returning id into v_id;

  return jsonb_build_object('ok', true, 'challenge_id', v_id, 'mobile', v_phone);
end;
$$;

comment on function public.staff_login_begin(text, text, text) is
  'The owner starts adding a manager or stylist (0126): every refusal that needs no SMS, then a challenge. The staff-login Edge Function sends the code.';

-- ---------------------------------------------------------------------------
-- 3. The Edge Function's half: record, attempt, complete
-- ---------------------------------------------------------------------------

create or replace function public.staff_login_record(p_challenge_id uuid, p_verification_id text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.staff_login_challenges
     set verification_id = p_verification_id
   where id = p_challenge_id and verification_id is null and consumed_at is null;
  return found;
end;
$$;

-- Counts the attempt BEFORE the check, so a wrong code is always charged.
-- p_actor: the auth uid of the caller, from their verified JWT. A challenge is
-- finished only by the session that started it.
create or replace function public.staff_login_attempt(p_challenge_id uuid, p_actor uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.staff_login_challenges%rowtype;
begin
  update public.staff_login_challenges
     set attempts = attempts + 1
   where id = p_challenge_id
     and created_by = p_actor
     and verification_id is not null
     and consumed_at is null
     and expires_at > now()
     and attempts < 5
  returning * into v_row;

  if v_row.id is null then
    if exists (select 1 from public.staff_login_challenges
                where id = p_challenge_id and created_by = p_actor
                  and attempts >= 5 and consumed_at is null) then
      return jsonb_build_object('ok', false, 'reason', 'too_many_attempts');
    end if;
    -- Someone else's challenge and no challenge look the same.
    return jsonb_build_object('ok', false, 'reason', 'expired');
  end if;

  return jsonb_build_object('ok', true, 'verification_id', v_row.verification_id,
                            'attempts_left', 5 - v_row.attempts);
end;
$$;

-- 2Factor said "OTP Matched". Everything is checked again: the owner may have
-- lost the salon, the number may have been taken, the cap may have been
-- reached by another owner's tab in the last ten minutes.
create or replace function public.staff_login_complete(p_challenge_id uuid, p_actor uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_c  public.staff_login_challenges%rowtype;
  v_id uuid := extensions.gen_random_uuid();
begin
  update public.staff_login_challenges
     set consumed_at = now()
   where id = p_challenge_id
     and created_by = p_actor
     and verification_id is not null
     and consumed_at is null
     and expires_at > now()
  returning * into v_c;
  if v_c.id is null then
    return jsonb_build_object('ok', false, 'reason', 'expired');
  end if;

  -- Still this salon's owner? (A transfer, or an offboarding, in between.)
  if not exists (select 1 from public.users u
                  where u.salon_id = v_c.salon_id and u.role = 'owner'
                    and u.active and u.auth_user_id = p_actor) then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if not app.salon_writable(v_c.salon_id) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;
  if exists (select 1 from public.users u where u.phone_hash = v_c.phone_hash and u.active) then
    return jsonb_build_object('ok', false, 'reason', 'number_in_use');
  end if;
  if app.login_cap_reached(v_c.salon_id, null) then
    return jsonb_build_object('ok', false, 'reason', 'plan_limit',
                              'limit', app.salon_login_cap(v_c.salon_id));
  end if;

  -- users_login_cap (0125) still stands behind this insert.
  insert into public.users (id, salon_id, role, name, phone, phone_hash, active)
  values (v_id, v_c.salon_id, v_c.role::public.user_role, v_c.name, v_c.phone, v_c.phone_hash, true);

  insert into public.audit_log (salon_id, actor_user_id, actor_kind, action, entity,
                                entity_id, before_state, after_state)
  values (v_c.salon_id, p_actor, 'owner', 'login.added', 'users', v_id::text, null,
          jsonb_build_object('name', v_c.name, 'role', v_c.role,
                             'phone_last4', right(v_c.phone, 4), 'phone_verified', true));

  return jsonb_build_object('ok', true, 'id', v_id, 'name', v_c.name);
end;
$$;

do $$
declare f text;
begin
  foreach f in array array[
    'public.staff_login_record(uuid, text)',
    'public.staff_login_attempt(uuid, uuid)',
    'public.staff_login_complete(uuid, uuid)'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end;
$$;

revoke all on function public.staff_login_begin(text, text, text) from public, anon;
grant execute on function public.staff_login_begin(text, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 4. The unverified path is gone
-- ---------------------------------------------------------------------------

drop function if exists public.add_staff_login(text, text, text);

select app_admin.close_privileges();
