-- 0124 Owner accounts on the website, leads and abandoned applications, the
--      platform's own email, and the salon's Razorpay keys from the applicant
--      - ADR-44 (decisions of 6 Dec 2026)
--
-- 0123 made the application the owner's whole relationship with the website:
-- verify a number, fill the form, pay. This turns it into an ACCOUNT:
--
--   1. One "Log in / Create account" page. A new owner gives a name, a mobile
--      number and a city, and proves the number by OTP. A returning owner gives
--      only the number. Either way they land on their dashboard, which shows
--      where the application stands - before payment, after it, and once live.
--   2. The same page serves Crayora: a number that belongs to an active
--      operator is sent to the console's own login (Cloudflare Access, then
--      password and authenticator). The website grants an operator NOTHING;
--      it only knows where to send them, and only after the OTP.
--   3. Every account is a LEAD in the console from the moment it exists, with
--      its stage (account, plan, wizard, ready, checkout, paid, review, live),
--      click-to-call, notes, and a status Crayora sets.
--   4. Abandoned applications - a plan chosen, no payment - get at most three
--      reminder emails (about 1 hour, 1 day and 3 days after the owner last
--      did anything), never more, and one click stops them.
--   5. Crayora is emailed when an account is created and when a paid salon is
--      waiting for review; the owner when the salon is created, when Crayora
--      sends a note, and when it goes live. Sent by the platform-mailer Edge
--      Function from Crayora's Gmail, through an outbox here.
--   6. The applicant may enter the salon's own Razorpay keys - before
--      activation only. They are verified with Razorpay, go straight to Vault,
--      are never shown back, and once the salon is live only Crayora changes
--      them (RULES 8.12, amended). PayU and PhonePe are shown, not built.
--
-- Nothing here touches the money rules: the subscription is still paid to
-- Crayora's account (0123), customer money still settles only into the salon's
-- own Razorpay account, and activation is still a human act.

-- ---------------------------------------------------------------------------
-- 1. Operators can be recognised by their mobile number
-- ---------------------------------------------------------------------------

alter table public.platform_admins add column phone_hash bytea;

create unique index platform_admins_phone_unique
  on public.platform_admins (phone_hash) where phone_hash is not null;

comment on column public.platform_admins.phone_hash is
  'Peppered hash of the operator''s mobile (0124). Lets the website''s one login page send an operator to the console after the OTP. Grants nothing: the console still requires Cloudflare Access, a password and an authenticator.';

-- An operator sets their own number, from the console (audited).
create or replace function app_admin.set_operator_phone(p_actor_admin_id uuid, p_phone text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hash bytea;
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  if coalesce(btrim(p_phone), '') = '' then
    update public.platform_admins set phone_hash = null where id = p_actor_admin_id;
  else
    v_hash := app.phone_hash(p_phone);
    -- A number that is a salon login cannot also be an operator's: the login
    -- page would not know which door to open.
    if exists (select 1 from public.users u where u.phone_hash = v_hash and u.active) then
      raise exception 'app_admin: that number is a salon login; use another' using errcode = '22023';
    end if;
    update public.platform_admins set phone_hash = v_hash where id = p_actor_admin_id;
  end if;

  perform app_admin.audit(null, p_actor_admin_id, 'operator.phone_set', 'platform_admins',
    p_actor_admin_id::text, null, null,
    jsonb_build_object('has_phone', coalesce(btrim(p_phone), '') <> ''));
end;
$$;

-- ---------------------------------------------------------------------------
-- 2. The application becomes an account
-- ---------------------------------------------------------------------------

alter table public.salon_applications
  add column owner_name           text check (owner_name is null or length(owner_name) between 2 and 80),
  add column city                 text check (city is null or length(city) between 2 and 60),
  -- A browser's token lasts 30 days from its last use.
  add column token_expires_at     timestamptz not null default now() + interval '30 days',
  add column last_active_at       timestamptz not null default now(),
  add column plan_chosen_at       timestamptz,
  add column checkout_at          timestamptz,
  -- Reminder emails: one click stops them, from a link that needs no login.
  add column unsubscribe_token    uuid not null unique default extensions.gen_random_uuid(),
  add column emails_off_at        timestamptz,
  -- Crayora's view of the lead.
  add column lead_status          text not null default 'open'
                                  check (lead_status in ('open', 'contacted', 'not_interested')),
  add column lead_note            text check (lead_note is null or length(lead_note) <= 2000),
  -- A note Crayora sends the owner while reviewing ("your Razorpay keys
  -- failed - please enter them again"). Shown on their dashboard, emailed.
  add column review_note          text check (review_note is null or length(review_note) <= 2000),
  add column review_note_at       timestamptz,
  -- The salon's payment webhook path, decided now so the applicant can add the
  -- webhook in Razorpay before the salon exists. Becomes salons.webhook_token.
  add column webhook_token        text not null unique
                                  default encode(extensions.gen_random_bytes(24), 'hex'),
  -- The salon's own gateway, as entered by the applicant. The secret is in
  -- Vault; these are its handle and the facts that are safe to show.
  add column gateway              text check (gateway in ('razorpay', 'payu', 'phonepe')),
  add column gateway_key_id       text,
  add column gateway_last4        text check (gateway_last4 is null or length(gateway_last4) <= 8),
  add column gateway_mode         text check (gateway_mode in ('live', 'test')),
  add column gateway_vault_id     uuid,
  add column gateway_verified_at  timestamptz;

comment on column public.salon_applications.gateway_vault_id is
  'Vault handle of the applicant-entered Razorpay secret (0124), until the salon is created; then it moves to salon_integrations and this is cleared. Never returned by any function.';

-- ---------------------------------------------------------------------------
-- 3. The outbox: the platform's own email (Crayora -> Crayora, Crayora -> owner)
-- ---------------------------------------------------------------------------
--
-- A platform table like salon_applications: no salon_id (an account has no
-- salon yet), forced RLS, no policies, service_role only. Each row is one
-- email to one address; `kind` picks the template in the mailer and `params`
-- fills it. `dedupe_key` makes "send this once" a constraint, not a hope.

create table public.platform_emails (
  id              uuid primary key default extensions.gen_random_uuid(),
  kind            text not null check (kind ~ '^(admin|owner)_[a-z_]+$'),
  to_email        text not null check (to_email ~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$'),
  application_id  uuid references public.salon_applications(id) on delete set null,
  params          jsonb not null default '{}'::jsonb check (jsonb_typeof(params) = 'object'),
  dedupe_key      text unique,
  status          text not null default 'queued'
                  check (status in ('queued', 'sending', 'sent', 'failed', 'skipped')),
  attempts        int not null default 0 check (attempts >= 0),
  not_before      timestamptz not null default now(),
  lease_until     timestamptz,
  last_error      text,
  created_at      timestamptz not null default now(),
  sent_at         timestamptz
);

create index platform_emails_due_idx on public.platform_emails (not_before)
  where status in ('queued', 'sending');
create index platform_emails_app_idx on public.platform_emails (application_id);

alter table public.platform_emails enable row level security;
alter table public.platform_emails force row level security;
revoke all on public.platform_emails from public, anon, authenticated;

comment on table public.platform_emails is
  'Outbox for the platform''s own email (0124, ADR-44): Crayora''s alerts about applications and the owner''s emails about theirs. Sent by the platform-mailer Edge Function. No policies; service_role only.';

create or replace function app.mail_enqueue(
  p_kind        text,
  p_to          text,
  p_params      jsonb,
  p_application uuid,
  p_dedupe      text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(p_to, '') !~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$' then
    return;   -- no address, no email: never an error for the caller
  end if;
  insert into public.platform_emails (kind, to_email, params, application_id, dedupe_key)
  values (p_kind, lower(btrim(p_to)), coalesce(p_params, '{}'::jsonb), p_application, p_dedupe)
  on conflict (dedupe_key) do nothing;
end;
$$;

-- One copy to every active operator.
create or replace function app.mail_admins(
  p_kind        text,
  p_params      jsonb,
  p_application uuid,
  p_dedupe      text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
begin
  for r in select id, email from public.platform_admins where active loop
    perform app.mail_enqueue(p_kind, r.email, p_params, p_application,
                             p_dedupe || ':' || r.id::text);
  end loop;
end;
$$;

revoke all on function app.mail_enqueue(text, text, jsonb, uuid, text) from public, anon, authenticated;
revoke all on function app.mail_admins(text, jsonb, uuid, text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 4. Where an application stands - ONE definition, for the dashboard, the
--    console's leads list and the reminders
-- ---------------------------------------------------------------------------

create or replace function app.signup_stage(p_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
           when a.status = 'provisioned' and s.status = 'active' then 'live'
           when a.status = 'provisioned' then 'review'
           when a.status = 'paid' then 'paid'
           when a.status = 'payment_pending' then 'checkout'
           when a.plan_chosen_at is not null and cardinality(app.signup_missing(a.data)) = 0 then 'ready'
           when a.plan_chosen_at is not null
                and (coalesce(a.data #>> '{salon,display_name}', '') <> ''
                     or coalesce(a.data #>> '{owner,email}', '') <> '') then 'wizard'
           when a.plan_chosen_at is not null then 'plan'
           else 'account'
         end
    from public.salon_applications a
    left join public.salons s on s.id = a.provisioned_salon_id
   where a.id = p_id
$$;

revoke all on function app.signup_stage(uuid) from public, anon, authenticated;

-- The owner's email, if the form has a usable one.
create or replace function app.signup_owner_email(p_data jsonb)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when coalesce(p_data #>> '{owner,email}', '') ~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$'
              then lower(btrim(p_data #>> '{owner,email}')) end
$$;

revoke all on function app.signup_owner_email(jsonb) from public, anon, authenticated;

-- A new account is a lead: Crayora hears about it once.
create or replace function app.signup_announce_lead(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  a public.salon_applications%rowtype;
begin
  select * into a from public.salon_applications where id = p_id;
  if a.id is null or a.owner_name is null then
    return;
  end if;
  perform app.mail_admins('admin_new_lead',
    jsonb_build_object('owner_name', a.owner_name, 'owner_phone', a.owner_phone,
                       'city', a.city, 'application_id', a.id),
    a.id, 'lead:' || a.id::text);
end;
$$;

revoke all on function app.signup_announce_lead(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 5. Logging in: one page for new owners, returning owners and Crayora
-- ---------------------------------------------------------------------------

drop function public.signup_otp_complete(uuid, text, bytea);

create or replace function public.signup_otp_complete(
  p_challenge_id uuid,
  p_phone        text,
  p_token_hash   bytea,
  p_name         text default null,
  p_city         text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hash    bytea := app.phone_hash(p_phone);
  v_matched bytea;
  v_id      uuid;
  v_name    text := nullif(left(btrim(coalesce(p_name, '')), 80), '');
  v_city    text := nullif(left(btrim(coalesce(p_city, '')), 60), '');
  v_row     public.salon_applications%rowtype;
begin
  if p_token_hash is null or length(p_token_hash) <> 32 then
    raise exception 'signup_otp_complete: token hash must be 32 bytes' using errcode = '22023';
  end if;
  if v_name is not null and length(v_name) < 2 then v_name := null; end if;
  if v_city is not null and length(v_city) < 2 then v_city := null; end if;

  update public.signup_otp_challenges
     set consumed_at = now()
   where id = p_challenge_id and phone_hash = v_hash
     and consumed_at is null and expires_at > now()
  returning phone_hash into v_matched;

  if v_matched is null then
    return jsonb_build_object('ok', false, 'reason', 'expired');
  end if;

  -- Everything below is asked only now that the number is PROVEN, so no answer
  -- tells anybody anything about a number they do not hold.

  -- Crayora: sent to the console's own login. No token, no session.
  if exists (select 1 from public.platform_admins where phone_hash = v_hash and active) then
    return jsonb_build_object('ok', true, 'admin', true);
  end if;

  -- A returning owner: the open application, else the one that made their
  -- salon. The token is rotated, so an older browser loses access.
  select * into v_row from public.salon_applications
   where phone_hash = v_hash
   order by (status <> 'provisioned') desc, created_at desc
   limit 1;

  if v_row.id is not null then
    update public.salon_applications
       set token_hash       = p_token_hash,
           token_expires_at = now() + interval '30 days',
           last_active_at   = now(),
           owner_name       = coalesce(owner_name, v_name),
           city             = coalesce(city, v_city),
           updated_at       = now()
     where id = v_row.id
    returning * into v_row;
    perform app.signup_announce_lead(v_row.id);
    return jsonb_build_object('ok', true, 'application_id', v_row.id, 'resumed', true,
                              'needs_profile', v_row.owner_name is null or v_row.city is null);
  end if;

  -- One phone, one salon: a number that is already a login anywhere (a salon
  -- made in the console, or staff elsewhere) cannot start another here.
  if exists (select 1 from public.users u where u.phone_hash = v_hash and u.active) then
    return jsonb_build_object('ok', false, 'reason', 'already_owner');
  end if;

  insert into public.salon_applications (token_hash, phone_hash, owner_phone, owner_name, city, data)
  values (p_token_hash, v_hash, app.canonical_phone(p_phone), v_name, v_city,
          jsonb_build_object(
            'owner', jsonb_build_object('name', coalesce(v_name, '')),
            'salon', jsonb_build_object('phone', app.canonical_phone(p_phone),
                                        'address', jsonb_build_object('city', coalesce(v_city, '')))))
  returning id into v_id;

  perform app.signup_announce_lead(v_id);

  return jsonb_build_object('ok', true, 'application_id', v_id, 'resumed', false,
                            'needs_profile', v_name is null or v_city is null);
end;
$$;

-- "Log in" with only a number, for a number that has no account yet: the page
-- asks for the name and city after the OTP, and this records them.
create or replace function public.signup_profile(
  p_id         uuid,
  p_token_hash bytea,
  p_name       text,
  p_city       text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app  public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_name text := left(btrim(coalesce(p_name, '')), 80);
  v_city text := left(btrim(coalesce(p_city, '')), 60);
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if length(v_name) < 2 or length(v_city) < 2 then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end if;

  update public.salon_applications
     set owner_name = v_name,
         city       = v_city,
         -- Pre-fill the form, without overwriting anything typed there.
         data = case when v_app.status in ('draft', 'payment_pending') then
                  jsonb_set(jsonb_set(data, '{owner}',
                      coalesce(data -> 'owner', '{}'::jsonb)
                        || jsonb_build_object('name', coalesce(nullif(data #>> '{owner,name}', ''), v_name))),
                    '{salon}',
                    coalesce(data -> 'salon', '{}'::jsonb)
                      || jsonb_build_object('address',
                           coalesce(data #> '{salon,address}', '{}'::jsonb)
                             || jsonb_build_object('city',
                                  coalesce(nullif(data #>> '{salon,address,city}', ''), v_city))))
                else data end,
         last_active_at = now(),
         updated_at = now()
   where id = v_app.id;

  perform app.signup_announce_lead(v_app.id);
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.signup_logout(p_id uuid, p_token_hash bytea)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- The stored hash becomes one nobody holds the token for.
  update public.salon_applications
     set token_hash = extensions.digest(extensions.gen_random_bytes(32), 'sha256'),
         token_expires_at = now()
   where id = p_id and token_hash = p_token_hash;
  return jsonb_build_object('ok', true);
end;
$$;

-- A token now expires. Same signature as 0123's, so every caller keeps working.
create or replace function app.signup_row(p_id uuid, p_token_hash bytea)
returns public.salon_applications
language sql
stable
security definer
set search_path = ''
as $$
  select a.* from public.salon_applications a
   where a.id = p_id and a.token_hash = p_token_hash and a.token_expires_at > now()
$$;

revoke all on function app.signup_row(uuid, bytea) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 6. The dashboard's one read
-- ---------------------------------------------------------------------------

-- Now volatile: a read is also the owner being active, which slides the token
-- and holds back the reminder emails.
create or replace function public.signup_load(p_id uuid, p_token_hash bytea)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app    public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_salon  public.salons%rowtype;
  v_int    public.salon_integrations%rowtype;
  v_gw     jsonb;
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;

  update public.salon_applications
     set last_active_at = now(), token_expires_at = now() + interval '30 days'
   where id = v_app.id;

  select * into v_salon from public.salons where id = v_app.provisioned_salon_id;

  -- What is safe to show about the salon's gateway: whether keys are in, the
  -- PUBLIC key id, the mode, the last four characters. Never the secret.
  if v_salon.id is not null then
    select * into v_int from public.salon_integrations
     where salon_id = v_salon.id and provider = 'razorpay';
    v_gw := jsonb_build_object(
      'provider', coalesce(v_app.gateway, case when v_int.vault_secret_id is not null then 'razorpay' end),
      'key_id', v_int.public_key_id,
      'last4', v_int.last4,
      'mode', case when v_int.public_key_id like 'rzp_live_%' then 'live'
                   when v_int.public_key_id like 'rzp_test_%' then 'test' end,
      'added', v_int.vault_secret_id is not null,
      'status', v_int.status,
      'verified_at', v_app.gateway_verified_at,
      'locked', v_salon.status <> 'setup');
  else
    v_gw := jsonb_build_object(
      'provider', v_app.gateway,
      'key_id', v_app.gateway_key_id,
      'last4', v_app.gateway_last4,
      'mode', v_app.gateway_mode,
      'added', v_app.gateway_vault_id is not null,
      'status', case when v_app.gateway_vault_id is not null then 'untested' else 'missing' end,
      'verified_at', v_app.gateway_verified_at,
      'locked', false);
  end if;

  return jsonb_build_object(
    'ok', true,
    'status', v_app.status,
    'stage', app.signup_stage(v_app.id),
    'plan', v_app.plan,
    'plan_chosen', v_app.plan_chosen_at is not null,
    'data', v_app.data,
    'owner_phone', v_app.owner_phone,
    'owner_name', v_app.owner_name,
    'city', v_app.city,
    'missing', to_jsonb(app.signup_missing(v_app.data)),
    'join_code', v_salon.join_code,
    'salon_status', v_salon.status,
    'salon_name', coalesce(v_salon.display_name, v_app.data #>> '{salon,display_name}'),
    'amount_paise', v_app.amount_paise,
    'paid_at', v_app.paid_at,
    'review_note', v_app.review_note,
    'review_note_at', v_app.review_note_at,
    'webhook_token', coalesce(v_salon.webhook_token, v_app.webhook_token),
    'gateway', v_gw,
    'emails_off', v_app.emails_off_at is not null);
end;
$$;

-- ---------------------------------------------------------------------------
-- 7. Saving: also marks the plan chosen and the owner active
-- ---------------------------------------------------------------------------

create or replace function public.signup_save(
  p_id         uuid,
  p_token_hash bytea,
  p_plan       text,
  p_data       jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_app.status not in ('draft', 'payment_pending') then
    -- Paid: the form is what was bought. Nothing more is edited here.
    return jsonb_build_object('ok', false, 'reason', 'locked');
  end if;
  if p_plan is not null and not exists (select 1 from public.plans where code = p_plan) then
    return jsonb_build_object('ok', false, 'reason', 'unknown_plan');
  end if;
  if p_data is null or jsonb_typeof(p_data) <> 'object' then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end if;
  -- A small logo rides in the form; anything larger is refused rather than
  -- stored (the page resizes it to 512px before sending).
  if pg_column_size(p_data) > 600000 then
    return jsonb_build_object('ok', false, 'reason', 'too_large');
  end if;

  -- Changing the PLAN after an order was made drops back to draft: the order
  -- was for the old plan's amount, and a fresh one is made at checkout. Any
  -- other edit keeps the order, so a payment already in flight still matches.
  if p_plan is not null and p_plan <> v_app.plan then
    update public.salon_applications
       set plan = p_plan, data = p_data, status = 'draft',
           razorpay_order_id = null, amount_paise = null,
           plan_chosen_at = coalesce(plan_chosen_at, now()),
           last_active_at = now(), token_expires_at = now() + interval '30 days',
           updated_at = now()
     where id = v_app.id;
  else
    update public.salon_applications
       set data = p_data,
           plan_chosen_at = case when p_plan is not null then coalesce(plan_chosen_at, now())
                                 else plan_chosen_at end,
           last_active_at = now(), token_expires_at = now() + interval '30 days',
           updated_at = now()
     where id = v_app.id;
  end if;

  return jsonb_build_object('ok', true, 'missing', to_jsonb(app.signup_missing(p_data)));
end;
$$;

-- When the owner first reached payment - the moment an application becomes an
-- abandoned CART rather than an abandoned form.
create or replace function public.signup_order_recorded(
  p_id           uuid,
  p_token_hash   bytea,
  p_order_id     text,
  p_amount_paise bigint
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
begin
  if v_app.id is null or v_app.status not in ('draft', 'payment_pending') then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if p_amount_paise <> (select monthly_price_paise from public.plans where code = v_app.plan) then
    raise exception 'signup_order_recorded: amount is not the plan''s price' using errcode = '22023';
  end if;
  update public.salon_applications
     set status = 'payment_pending', razorpay_order_id = p_order_id,
         amount_paise = p_amount_paise,
         checkout_at = coalesce(checkout_at, now()), last_active_at = now(),
         updated_at = now()
   where id = v_app.id;
  return jsonb_build_object('ok', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- 8. The salon's own Razorpay keys, from the applicant - before activation only
-- ---------------------------------------------------------------------------
--
-- RULES 8.12 (amended 6 Dec 2026): a salon's provider credentials are set by
-- Crayora in the console - with ONE exception. While the salon is not yet live,
-- its applicant may enter its Razorpay keys on the website. The Edge Function
-- checks them with Razorpay first; they go straight to Vault; nothing returns
-- them. The moment the salon is activated this refuses, and only the console's
-- set_integration_secret can change them.
--
-- p_secret is the JSON the per-salon Razorpay code reads (_shared/razorpay.ts):
-- {"key_secret": ..., "webhook_secret": ...}.

create or replace function public.signup_gateway_save(
  p_id         uuid,
  p_token_hash bytea,
  p_provider   text,
  p_key_id     text,
  p_secret     text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app    public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_status public.salon_status;
  v_key    text := btrim(coalesce(p_key_id, ''));
  v_parsed jsonb;
  v_last4  text;
  v_mode   text;
  v_secret uuid;
  v_old    uuid;
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if p_provider is distinct from 'razorpay' then
    -- PayU and PhonePe are on the page as "coming soon", not here.
    return jsonb_build_object('ok', false, 'reason', 'unsupported');
  end if;
  if v_key !~ '^rzp_(live|test)_[A-Za-z0-9]{8,32}$' then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end if;
  begin
    v_parsed := p_secret::jsonb;
  exception when others then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end;
  if length(coalesce(v_parsed ->> 'key_secret', '')) < 8
     or length(coalesce(v_parsed ->> 'webhook_secret', '')) < 8 then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end if;

  v_last4 := right(v_parsed ->> 'key_secret', 4);
  v_mode  := case when v_key like 'rzp_live_%' then 'live' else 'test' end;

  -- THE LOCK. A live salon's keys are Crayora's to change, in the console.
  if v_app.provisioned_salon_id is not null then
    select status into v_status from public.salons where id = v_app.provisioned_salon_id;
    if v_status is distinct from 'setup'::public.salon_status then
      return jsonb_build_object('ok', false, 'reason', 'locked');
    end if;
  end if;

  v_secret := vault.create_secret(
    jsonb_build_object('key_secret', v_parsed ->> 'key_secret',
                       'webhook_secret', v_parsed ->> 'webhook_secret')::text,
    format('application:%s:razorpay:%s', v_app.id, extensions.gen_random_uuid()),
    'Razorpay keys entered by a salon applicant (0124). Never read back through any API.');

  if v_app.provisioned_salon_id is null then
    -- Not a salon yet: held on the application, moved over when it is created.
    -- The previous one was never used by anything, so it is removed.
    v_old := v_app.gateway_vault_id;
    update public.salon_applications
       set gateway = 'razorpay', gateway_key_id = v_key, gateway_last4 = v_last4,
           gateway_mode = v_mode, gateway_vault_id = v_secret,
           gateway_verified_at = now(), last_active_at = now(), updated_at = now()
     where id = v_app.id;
    if v_old is not null then
      delete from vault.secrets where id = v_old;
    end if;
  else
    -- A salon in setup: straight into its integration row, as the console's
    -- set_integration_secret does - status `untested` until Crayora tests it.
    update public.salon_integrations
       set vault_secret_id = v_secret, public_key_id = v_key, last4 = v_last4,
           status = 'untested'::public.integration_status, last_tested_at = null,
           updated_at = now()
     where salon_id = v_app.provisioned_salon_id
       and provider = 'razorpay'::public.integration_provider;
    update public.salon_applications
       set gateway = 'razorpay', gateway_key_id = v_key, gateway_last4 = v_last4,
           gateway_mode = v_mode, gateway_verified_at = now(),
           last_active_at = now(), updated_at = now()
     where id = v_app.id;

    insert into public.audit_log
      (salon_id, actor_user_id, actor_kind, action, entity, entity_id, reason, before_state, after_state)
    values
      (v_app.provisioned_salon_id, null, 'self_signup', 'integration.secret_set_by_applicant',
       'salon_integrations', 'razorpay', null, null,
       jsonb_build_object('provider', 'razorpay', 'last4', v_last4, 'mode', v_mode,
                          'application_id', v_app.id));

    perform app.mail_admins('admin_keys_added',
      jsonb_build_object('owner_name', v_app.owner_name,
                         'salon_name', v_app.data #>> '{salon,display_name}',
                         'salon_id', v_app.provisioned_salon_id, 'mode', v_mode),
      v_app.id, 'keys:' || v_app.id::text || ':' || v_secret::text);
  end if;

  return jsonb_build_object('ok', true, 'mode', v_mode, 'last4', v_last4);
end;
$$;

-- "I use PayU / PhonePe": recorded, so Crayora knows who is waiting for it.
create or replace function public.signup_gateway_interest(
  p_id         uuid,
  p_token_hash bytea,
  p_provider   text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if p_provider not in ('payu', 'phonepe') then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end if;
  -- Never overwrites keys that are in: a Razorpay salon stays Razorpay.
  update public.salon_applications
     set gateway = p_provider, updated_at = now(), last_active_at = now()
   where id = v_app.id and gateway_key_id is null;
  return jsonb_build_object('ok', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- 9. Creating the salon: 0123's, plus the webhook path, the applicant's keys
--    and the emails - all in the same transaction
-- ---------------------------------------------------------------------------

create or replace function app.signup_after_provision(p_app_id uuid, p_salon_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  a       public.salon_applications%rowtype;
  v_email text;
  v_code  text;
begin
  select * into a from public.salon_applications where id = p_app_id;

  -- The webhook path the applicant may already have put into Razorpay.
  update public.salons set webhook_token = a.webhook_token where id = p_salon_id;

  if a.gateway_vault_id is not null then
    update public.salon_integrations
       set vault_secret_id = a.gateway_vault_id, public_key_id = a.gateway_key_id,
           last4 = a.gateway_last4, status = 'untested'::public.integration_status,
           last_tested_at = null, updated_at = now()
     where salon_id = p_salon_id and provider = 'razorpay'::public.integration_provider;
    update public.salon_applications set gateway_vault_id = null where id = a.id;

    insert into public.audit_log
      (salon_id, actor_user_id, actor_kind, action, entity, entity_id, reason, before_state, after_state)
    values
      (p_salon_id, null, 'self_signup', 'integration.secret_set_by_applicant',
       'salon_integrations', 'razorpay', null, null,
       jsonb_build_object('provider', 'razorpay', 'last4', a.gateway_last4,
                          'mode', a.gateway_mode, 'application_id', a.id));
  end if;

  select join_code into v_code from public.salons where id = p_salon_id;
  v_email := app.signup_owner_email(a.data);

  perform app.mail_admins('admin_review',
    jsonb_build_object('owner_name', coalesce(a.owner_name, a.data #>> '{owner,name}'),
                       'owner_phone', a.owner_phone, 'owner_email', v_email,
                       'city', coalesce(a.city, a.data #>> '{salon,address,city}'),
                       'salon_name', a.data #>> '{salon,display_name}',
                       'plan', a.plan, 'amount_paise', a.amount_paise,
                       'join_code', v_code, 'salon_id', p_salon_id,
                       'keys', case when a.gateway_key_id is not null then a.gateway_mode else 'none' end),
    a.id, 'review:' || a.id::text);

  perform app.mail_enqueue('owner_received', v_email,
    jsonb_build_object('owner_name', coalesce(a.owner_name, a.data #>> '{owner,name}'),
                       'salon_name', a.data #>> '{salon,display_name}',
                       'plan', a.plan, 'amount_paise', a.amount_paise, 'join_code', v_code,
                       'keys_added', a.gateway_key_id is not null),
    a.id, 'received:' || a.id::text);
end;
$$;

revoke all on function app.signup_after_provision(uuid, uuid) from public, anon, authenticated;

create or replace function app.provision_application(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app      public.salon_applications%rowtype;
  v_plan     public.plans%rowtype;
  d          jsonb;
  v_missing  text[];
  v_salon    uuid := extensions.gen_random_uuid();
  v_owner    uuid := extensions.gen_random_uuid();
  v_code     text;
  v_addr     text;
  v_s        jsonb;
  v_staff    uuid;
  v_name     text;
  v_langs    text[];
  v_stylists text[];
begin
  select * into v_app from public.salon_applications where id = p_id for update;
  if v_app.id is null then
    raise exception 'provision_application: no application %', p_id;
  end if;
  if v_app.status = 'provisioned' then
    return jsonb_build_object('ok', true, 'salon_id', v_app.provisioned_salon_id,
             'join_code', (select join_code from public.salons where id = v_app.provisioned_salon_id));
  end if;
  if v_app.status <> 'paid' or v_app.razorpay_payment_id is null then
    raise exception 'provision_application: application % is not paid', p_id;
  end if;

  d := v_app.data;
  v_missing := app.signup_missing(d);
  if cardinality(v_missing) > 0 then
    raise exception 'provision_application: incomplete (%)', array_to_string(v_missing, ', ');
  end if;

  -- Paid, but the number became a login somewhere since (added as staff by
  -- another salon). A person must sort it out - and refund if needed.
  if exists (select 1 from public.users u where u.phone_hash = v_app.phone_hash and u.active) then
    raise exception 'provision_application: the owner''s number is already an active login';
  end if;

  select * into v_plan from public.plans where code = v_app.plan;
  v_code := app_admin.generate_join_code();
  v_addr := concat_ws(', ',
              nullif(btrim(d #>> '{salon,address,line1}'), ''),
              nullif(btrim(d #>> '{salon,address,line2}'), ''),
              nullif(btrim(d #>> '{salon,address,city}'), ''),
              nullif(btrim(d #>> '{salon,address,state}'), '') ||
                coalesce(' ' || nullif(btrim(d #>> '{salon,address,pincode}'), ''), ''));
  select array_agg(x) into v_langs from jsonb_array_elements_text(d -> 'languages') x;

  insert into public.salons (
    id, legal_name, display_name, join_code, status,
    address, phone, email, gst_number, timezone, languages, working_hours,
    grievance_name, grievance_email, grievance_phone
  )
  values (
    v_salon, btrim(d #>> '{salon,legal_name}'), btrim(d #>> '{salon,display_name}'),
    v_code, 'setup'::public.salon_status,
    v_addr, d #>> '{salon,phone}',
    coalesce(nullif(btrim(d #>> '{salon,email}'), ''), btrim(d #>> '{owner,email}')),
    nullif(upper(btrim(coalesce(d #>> '{salon,gst_number}', ''))), ''),
    'Asia/Kolkata', v_langs, d -> 'hours',
    btrim(d #>> '{privacy,name}'),
    nullif(btrim(coalesce(d #>> '{privacy,email}', '')), ''),
    nullif(btrim(coalesce(d #>> '{privacy,phone}', '')), '')
  );

  -- No setup fee (decision of 5 Dec 2026). Recorded as waived so nothing that
  -- still reads the old fee shows this salon as owing one.
  insert into public.subscriptions (
    salon_id, plan, status, setup_fee_paise, setup_fee_status, setup_fee_reference,
    monthly_price_paise, billing_starts_on, renews_at
  )
  values (
    v_salon, v_plan.code, 'active'::public.subscription_status, 0,
    'waived'::public.setup_fee_status, 'No setup fee - self-signup (0123)',
    v_plan.monthly_price_paise, current_date, now() + interval '1 month'
  );

  -- The first month, as Razorpay confirmed it.
  insert into public.subscription_payments
    (salon_id, amount_paise, months, period_start, period_end, reference, paid_on,
     recorded_by, source)
  values
    (v_salon, v_app.amount_paise, 1, now(), now() + interval '1 month',
     'razorpay:' || v_app.razorpay_payment_id, coalesce(v_app.paid_at, now())::date,
     null, 'razorpay');

  insert into public.users (id, salon_id, role, name, phone, phone_hash, active)
  values (v_owner, v_salon, 'owner'::public.user_role, btrim(d #>> '{owner,name}'),
          v_app.owner_phone, v_app.phone_hash, true);

  insert into public.salon_integrations (salon_id, provider, status)
  select v_salon, p.provider, 'missing'::public.integration_status
    from unnest(enum_range(null::public.integration_provider)) as p(provider);

  for v_s in select * from jsonb_array_elements(d -> 'services') loop
    insert into public.services (salon_id, name, category, price_paise, duration_minutes,
                                 repeat_cycle_days)
    values (v_salon, left(btrim(v_s ->> 'name'), 80),
            nullif(left(btrim(coalesce(v_s ->> 'category', '')), 40), ''),
            (v_s ->> 'price_rupees')::bigint * 100,
            (v_s ->> 'duration_minutes')::int,
            case when coalesce(v_s ->> 'repeat_days', '') ~ '^[0-9]{1,3}$'
                  and (v_s ->> 'repeat_days')::int between 1 and 365
                 then (v_s ->> 'repeat_days')::int end);
  end loop;

  -- Stylists, each working the salon's hours, so the salon is BOOKABLE the
  -- day it is switched on (0098: no schedule, no free times). With none
  -- named, the owner is the one stylist.
  select coalesce(array_agg(left(btrim(x), 60)) filter (where length(btrim(x)) > 0), '{}')
    into v_stylists
    from jsonb_array_elements_text(coalesce(d -> 'stylists', '[]'::jsonb)) x;
  if cardinality(v_stylists) = 0 then
    v_stylists := array[btrim(d #>> '{owner,name}')];
  end if;

  foreach v_name in array v_stylists loop
    insert into public.staff (salon_id, name) values (v_salon, v_name) returning id into v_staff;
    -- 0104's trigger gave the stylist a default 10:00-17:00 week; the owner
    -- has just told us the real one.
    delete from public.staff_schedules where staff_id = v_staff;
    insert into public.staff_schedules (salon_id, staff_id, day_of_week, starts_at, ends_at)
    select v_salon, v_staff, (h ->> 'day')::smallint, (h ->> 'starts')::time, (h ->> 'ends')::time
      from jsonb_array_elements(d -> 'hours') h
     where coalesce((h ->> 'open')::boolean, false);
  end loop;

  -- RULES 6.5: audited in the same transaction. The actor is the owner,
  -- proven by OTP and payment, not a Crayora operator.
  insert into public.audit_log
    (salon_id, actor_user_id, actor_kind, action, entity, entity_id, reason, before_state, after_state)
  values
    (v_salon, null, 'self_signup', 'salon.self_signup_provisioned', 'salons', v_salon::text,
     null, null,
     jsonb_build_object('application_id', v_app.id, 'plan', v_plan.code,
                        'amount_paise', v_app.amount_paise,
                        'payment', 'razorpay:' || v_app.razorpay_payment_id,
                        'join_code', v_code, 'status', 'setup'));

  update public.salon_applications
     set status = 'provisioned', provisioned_salon_id = v_salon,
         provisioned_at = now(), last_error = null, updated_at = now()
   where id = v_app.id;

  -- 0124: the webhook path, the applicant's Razorpay keys, and the emails to
  -- Crayora ("review this salon") and the owner ("we have it").
  perform app.signup_after_provision(v_app.id, v_salon);

  return jsonb_build_object('ok', true, 'salon_id', v_salon, 'join_code', v_code);
end;
$$;

revoke all on function app.provision_application(uuid) from public, anon, authenticated;

-- Paid, but the salon could not be created: Crayora must hear about it by
-- email too, not only from the alert.
create or replace function app.signup_try_provision(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_out jsonb;
  v_err text;
begin
  begin
    v_out := app.provision_application(p_id);
  exception when others then
    v_err := left(sqlerrm, 300);
    update public.salon_applications
       set last_error = v_err, updated_at = now()
     where id = p_id;
    perform app.mail_admins('admin_paid_not_created',
      (select jsonb_build_object('owner_name', owner_name, 'owner_phone', owner_phone,
                                 'salon_name', data #>> '{salon,display_name}',
                                 'error', v_err, 'application_id', id)
         from public.salon_applications where id = p_id),
      p_id, 'stuck:' || p_id::text);
    return jsonb_build_object('ok', true, 'status', 'paid', 'provisioned', false);
  end;
  return jsonb_build_object('ok', true, 'status', 'provisioned', 'provisioned', true,
                            'join_code', v_out ->> 'join_code');
end;
$$;

revoke all on function app.signup_try_provision(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 10. Going live: the owner is told, by email, the moment Crayora activates
-- ---------------------------------------------------------------------------

create or replace function app.signup_salon_went_live()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  a public.salon_applications%rowtype;
begin
  select * into a from public.salon_applications where provisioned_salon_id = new.id;
  if a.id is not null then
    perform app.mail_enqueue('owner_live', app.signup_owner_email(a.data),
      jsonb_build_object('owner_name', coalesce(a.owner_name, a.data #>> '{owner,name}'),
                         'salon_name', new.display_name, 'join_code', new.join_code,
                         'owner_phone', a.owner_phone),
      a.id, 'live:' || a.id::text);
  end if;
  return null;
end;
$$;

revoke all on function app.signup_salon_went_live() from public, anon, authenticated;

create trigger salons_signup_went_live
  after update of status on public.salons
  for each row
  when (old.status = 'setup' and new.status = 'active')
  execute function app.signup_salon_went_live();

-- ---------------------------------------------------------------------------
-- 11. Abandoned applications: at most three reminders, then silence
-- ---------------------------------------------------------------------------
--
-- Who: chose a plan, did not pay, has an email in the form, has not turned
-- reminders off, and Crayora has not marked "not interested".
-- When: 1 hour, then 1 day, then 3 days after the owner LAST did anything -
-- coming back resets the clock - and each only after the one before it.
-- Each is a dedupe key, so no tick can send one twice.

create or replace function app.signup_enqueue_reminders()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  r      record;
  v_n    int := 0;
  v_step int;
  v_wait interval;
  v_prev timestamptz;
begin
  for r in
    select a.id, a.owner_name, a.plan, a.data, a.last_active_at, a.unsubscribe_token,
           app.signup_owner_email(a.data) as email, app.signup_stage(a.id) as stage,
           (select count(*) from public.platform_emails e
             where e.application_id = a.id and e.kind = 'owner_reminder') as sent,
           (select max(e.created_at) from public.platform_emails e
             where e.application_id = a.id and e.kind = 'owner_reminder') as last_sent
      from public.salon_applications a
     where a.status in ('draft', 'payment_pending')
       and a.plan_chosen_at is not null
       and a.emails_off_at is null
       and a.lead_status <> 'not_interested'
       and a.last_active_at < now() - interval '1 hour'
       and app.signup_owner_email(a.data) is not null
     limit 200
  loop
    v_step := r.sent + 1;
    if v_step > 3 then continue; end if;
    v_wait := case v_step when 1 then interval '1 hour'
                          when 2 then interval '1 day'
                          else interval '3 days' end;
    v_prev := coalesce(r.last_sent, '-infinity'::timestamptz);
    -- Long enough since they were last here, AND since the last reminder.
    if r.last_active_at > now() - v_wait or v_prev > now() - v_wait + interval '1 hour' then
      continue;
    end if;

    perform app.mail_enqueue('owner_reminder', r.email,
      jsonb_build_object('step', v_step, 'stage', r.stage,
                         'owner_name', coalesce(r.owner_name, r.data #>> '{owner,name}'),
                         'salon_name', r.data #>> '{salon,display_name}',
                         'plan', r.plan,
                         'missing', to_jsonb(app.signup_missing(r.data)),
                         'unsubscribe_token', r.unsubscribe_token),
      r.id, 'reminder:' || r.id::text || ':' || v_step);
    v_n := v_n + 1;
  end loop;
  return v_n;
end;
$$;

revoke all on function app.signup_enqueue_reminders() from public, anon, authenticated;

-- One click from the email, no login: the token in the link is the proof.
create or replace function public.signup_unsubscribe(p_token uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  update public.salon_applications
     set emails_off_at = coalesce(emails_off_at, now())
   where unsubscribe_token = p_token
  returning id into v_id;
  if v_id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  update public.platform_emails set status = 'skipped'
   where application_id = v_id and kind = 'owner_reminder' and status = 'queued';
  return jsonb_build_object('ok', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- 12. The mailer's two calls
-- ---------------------------------------------------------------------------

-- Schedules any reminders that are due, then leases up to p_limit emails for
-- five minutes. A crashed mailer's lease runs out and the next tick retries.
create or replace function public.mail_claim(p_limit int default 20)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_out jsonb;
begin
  perform app.signup_enqueue_reminders();

  with picked as (
    select id from public.platform_emails
     where (status = 'queued' or (status = 'sending' and lease_until < now()))
       and not_before <= now()
     order by created_at
     limit least(greatest(coalesce(p_limit, 20), 1), 100)
     for update skip locked
  ), claimed as (
    update public.platform_emails e
       set status = 'sending', lease_until = now() + interval '5 minutes',
           attempts = e.attempts + 1
      from picked
     where e.id = picked.id
    returning e.id, e.kind, e.to_email, e.params, e.attempts
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'kind', kind, 'to', to_email,
                                               'params', params, 'attempt', attempts)), '[]'::jsonb)
    into v_out
    from claimed;

  return v_out;
end;
$$;

create or replace function public.mail_done(p_id uuid, p_ok boolean, p_error text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_ok then
    update public.platform_emails
       set status = 'sent', sent_at = now(), lease_until = null, last_error = null
     where id = p_id;
  else
    -- Five tries, further apart each time, then it stays failed for a person.
    update public.platform_emails
       set status = case when attempts >= 5 then 'failed' else 'queued' end,
           not_before = now() + (interval '2 minutes' * power(2, attempts)),
           lease_until = null,
           last_error = left(coalesce(p_error, 'unknown'), 300)
     where id = p_id;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- 13. The console's lead and review actions (audited, RULES 6.5)
-- ---------------------------------------------------------------------------

create or replace function app_admin.set_lead(
  p_actor_admin_id uuid,
  p_application_id uuid,
  p_status         text,
  p_note           text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_before jsonb;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if p_status not in ('open', 'contacted', 'not_interested') then
    raise exception 'app_admin: unknown lead status %', p_status using errcode = '22023';
  end if;

  select jsonb_build_object('lead_status', lead_status, 'had_note', lead_note is not null)
    into v_before
    from public.salon_applications where id = p_application_id;
  if v_before is null then
    raise exception 'app_admin: no application %', p_application_id;
  end if;

  update public.salon_applications
     set lead_status = p_status,
         lead_note = nullif(left(btrim(coalesce(p_note, '')), 2000), ''),
         updated_at = now()
   where id = p_application_id;

  perform app_admin.audit(
    (select provisioned_salon_id from public.salon_applications where id = p_application_id),
    p_actor_admin_id, 'signup.lead_updated', 'salon_applications', p_application_id::text,
    null, v_before, jsonb_build_object('lead_status', p_status));
end;
$$;

create or replace function app_admin.send_signup_note(
  p_actor_admin_id uuid,
  p_application_id uuid,
  p_note           text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  a      public.salon_applications%rowtype;
  v_note text := left(btrim(coalesce(p_note, '')), 2000);
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if length(v_note) < 5 then
    raise exception 'app_admin: write the note first' using errcode = '22023';
  end if;
  select * into a from public.salon_applications where id = p_application_id;
  if a.id is null then
    raise exception 'app_admin: no application %', p_application_id;
  end if;

  update public.salon_applications
     set review_note = v_note, review_note_at = now(), updated_at = now()
   where id = a.id;

  perform app.mail_enqueue('owner_note', app.signup_owner_email(a.data),
    jsonb_build_object('owner_name', coalesce(a.owner_name, a.data #>> '{owner,name}'),
                       'salon_name', a.data #>> '{salon,display_name}', 'note', v_note),
    a.id, 'note:' || a.id::text || ':' || extract(epoch from now())::bigint);

  perform app_admin.audit(a.provisioned_salon_id, p_actor_admin_id, 'signup.note_sent',
    'salon_applications', a.id::text, null, null,
    jsonb_build_object('length', length(v_note)));
end;
$$;

-- ---------------------------------------------------------------------------
-- Grants: service_role only, like 0123's. The signup gate asserts it.
-- ---------------------------------------------------------------------------

do $$
declare
  f text;
begin
  foreach f in array array[
    'public.signup_otp_complete(uuid, text, bytea, text, text)',
    'public.signup_profile(uuid, bytea, text, text)',
    'public.signup_logout(uuid, bytea)',
    'public.signup_load(uuid, bytea)',
    'public.signup_save(uuid, bytea, text, jsonb)',
    'public.signup_order_recorded(uuid, bytea, text, bigint)',
    'public.signup_gateway_save(uuid, bytea, text, text, text)',
    'public.signup_gateway_interest(uuid, bytea, text)',
    'public.signup_unsubscribe(uuid)',
    'public.mail_claim(int)',
    'public.mail_done(uuid, boolean, text)'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end;
$$;

select app_admin.close_privileges();
