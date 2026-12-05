-- 0123 Salon owners sign up themselves, pay the first month, and the salon is
--      created - ADR-43
--
-- Decision of 5 Dec 2026, reversing RULES 2 ("no owner self-signup") and 6.1
-- ("salons are created only through the console"). The console path stays;
-- this adds a second, public one:
--
--   1. The owner verifies their mobile with an OTP (Crayora's 2Factor account,
--      0122 - the salon does not exist yet, so there is no other sender).
--   2. They fill an application, page by page. It is saved server-side as they
--      go, behind a token only their browser holds.
--   3. They pay the first month through CRAYORA's Razorpay account. This is
--      Crayora's own subscription revenue - not customer money - so it does
--      not touch the closed-loop rule (RULES 8): customer money still settles
--      only into the salon's own account.
--   4. The Edge Function confirms the payment WITH RAZORPAY (signature and the
--      payment's own status and amount) before anything here is called; then
--      signup_payment_confirmed records it and creates the salon in ONE
--      (sub)transaction, in `setup`.
--
-- WHAT STAYS EXACTLY AS IT WAS
--
--   * Activation is a human act (RULES 6.3). A paid, self-created salon sits in
--     `setup` - its code dark, nobody able to join - until Crayora reviews it,
--     enters the salon's own Razorpay keys (RULES 8.12: only Crayora ever
--     does) and switches it on. Payment cannot do that; nothing here calls
--     activate_salon.
--   * Provisioning is one transaction (RULES 6.2) and audited (6.5).
--   * One phone, one salon: a number that is already an active login anywhere
--     cannot start a second salon (resolve_otp_sender reads users by phone
--     with LIMIT 1, so two would be ambiguous). Checked only AFTER the OTP is
--     verified, so it is not an oracle for who runs a salon.
--
-- These are PLATFORM tables, not tenant tables: an application belongs to no
-- salon until it has paid, which is why it has `provisioned_salon_id` and not
-- `salon_id`. Like otp_challenges: forced RLS, no policies, no tenant grants,
-- touched only by service_role through the functions below.

-- ---------------------------------------------------------------------------
-- 1. Plans - the one price list (decision of 5 Dec 2026: no setup fee)
-- ---------------------------------------------------------------------------

create table public.plans (
  code                text primary key check (code in ('starter', 'growth', 'pro')),
  name                text not null,
  monthly_price_paise bigint not null check (monthly_price_paise > 0),
  -- null = unlimited
  staff_logins        integer check (staff_logins is null or staff_logins > 0),
  -- Entitlement keys. The website renders from these; enforcement in the app
  -- reads the same list (see ADR-43 - gating lands with the entitlement work).
  features            text[] not null default '{}',
  recommended         boolean not null default false,
  sort                smallint not null,
  updated_at          timestamptz not null default now()
);

alter table public.plans enable row level security;
alter table public.plans force row level security;
revoke all on public.plans from public, anon, authenticated;

comment on table public.plans is
  'The price list (0123). No setup fee. Read by the signup Edge Function and the console; prices are taken from HERE at checkout, never from the browser.';

insert into public.plans (code, name, monthly_price_paise, staff_logins, features, recommended, sort)
values
  ('starter', 'Starter', 499900, 2,
   array['branded_app', 'booking', 'wallet', 'reminders', 'receipts', 'offline', 'dashboard_today'],
   false, 1),
  ('growth', 'Growth', 899900, 5,
   array['branded_app', 'booking', 'wallet', 'reminders', 'receipts', 'offline', 'dashboard_today',
         'add_ons', 'birthday', 'banners'],
   false, 2),
  ('pro', 'Pro', 999900, null,
   array['branded_app', 'booking', 'wallet', 'reminders', 'receipts', 'offline', 'dashboard_today',
         'add_ons', 'birthday', 'banners',
         'referral', 'retention', 'announcements', 'custom_font', 'priority_support', 'future_features'],
   true, 3);

create or replace function public.plan_catalogue()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
           'code', p.code, 'name', p.name,
           'monthly_price_paise', p.monthly_price_paise,
           'staff_logins', p.staff_logins,
           'features', to_jsonb(p.features),
           'recommended', p.recommended) order by p.sort), '[]'::jsonb)
    from public.plans p
$$;

-- ---------------------------------------------------------------------------
-- 2. Online subscription payments
-- ---------------------------------------------------------------------------
--
-- 0087 recorded only OFFLINE payments, each by a named operator. A payment
-- made at signup was recorded by nobody - Razorpay confirmed it - so
-- recorded_by may now be null, but ONLY for a Razorpay payment, whose
-- reference is Razorpay's own payment id.

alter table public.subscription_payments
  add column source text not null default 'offline'
    check (source in ('offline', 'razorpay'));

alter table public.subscription_payments
  alter column recorded_by drop not null;

alter table public.subscription_payments
  add constraint subscription_payments_attributed
  check ((source = 'offline') = (recorded_by is not null));

comment on column public.subscription_payments.source is
  'offline: collected outside the system, recorded by an operator (0087). razorpay: paid at signup on Crayora''s Razorpay account, confirmed with Razorpay before it was recorded (0123); recorded_by is null and the reference is the Razorpay payment id.';

-- ---------------------------------------------------------------------------
-- 3. The owner's phone, verified before an application exists
-- ---------------------------------------------------------------------------

create table public.signup_otp_challenges (
  id              uuid primary key default extensions.gen_random_uuid(),
  phone_hash      bytea not null,
  -- 2Factor's session id. Never returned to the browser.
  verification_id text not null,
  attempts        int not null default 0 check (attempts >= 0),
  created_at      timestamptz not null default now(),
  expires_at      timestamptz not null default now() + interval '10 minutes',
  consumed_at     timestamptz
);

create index signup_otp_challenges_phone_idx on public.signup_otp_challenges (phone_hash);

alter table public.signup_otp_challenges enable row level security;
alter table public.signup_otp_challenges force row level security;
revoke all on public.signup_otp_challenges from public, anon, authenticated;

comment on table public.signup_otp_challenges is
  'In-flight 2Factor verifications for the salon-signup page (0123). Platform machinery, like otp_challenges: no policies, service_role only.';

-- ---------------------------------------------------------------------------
-- 4. The application
-- ---------------------------------------------------------------------------

create table public.salon_applications (
  id                    uuid primary key default extensions.gen_random_uuid(),
  -- sha256 of a random token only the owner's browser holds. Rotated on every
  -- fresh OTP login, so an old browser loses access when a new one proves the
  -- phone.
  token_hash            bytea not null,
  phone_hash            bytea not null,
  -- Needed to create the owner's login (users.phone). Canonical 10 digits.
  owner_phone           text not null check (owner_phone ~ '^[6-9][0-9]{9}$'),
  -- draft -> payment_pending -> paid -> provisioned. `paid` without
  -- `provisioned` means the money is in and the salon could not be created:
  -- alerted, and retried from the console.
  status                text not null default 'draft'
                          check (status in ('draft', 'payment_pending', 'paid', 'provisioned')),
  plan                  text not null default 'pro' references public.plans(code),
  data                  jsonb not null default '{}'::jsonb
                          check (jsonb_typeof(data) = 'object'),
  amount_paise          bigint check (amount_paise is null or amount_paise > 0),
  razorpay_order_id     text unique,
  razorpay_payment_id   text unique,
  provisioned_salon_id  uuid unique references public.salons(id) on delete set null,
  last_error            text,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  paid_at               timestamptz,
  provisioned_at        timestamptz
);

-- One open application per phone: a second browser continues the first.
create unique index salon_applications_one_open
  on public.salon_applications (phone_hash) where status <> 'provisioned';

alter table public.salon_applications enable row level security;
alter table public.salon_applications force row level security;
revoke all on public.salon_applications from public, anon, authenticated;

comment on table public.salon_applications is
  'Self-signup applications (0123, ADR-43). A platform table: it belongs to no salon until paid and provisioned, hence provisioned_salon_id, not salon_id. No policies; service_role only, through the signup_* functions. Holds the owner''s form, including a small logo as a data URL until Crayora publishes the branding.';

-- ---------------------------------------------------------------------------
-- 5. What a complete application needs - ONE definition, used at checkout
--    and again at provisioning
-- ---------------------------------------------------------------------------

create or replace function app.signup_missing(p jsonb)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_missing text[] := '{}';
  v_s       jsonb;
  v_open    int := 0;
  v_lang    text;
begin
  p := coalesce(p, '{}'::jsonb);

  if length(btrim(coalesce(p #>> '{owner,name}', ''))) < 2 then
    v_missing := array_append(v_missing, 'owner.name');
  end if;
  if coalesce(p #>> '{owner,email}', '') !~* '^[^@\s]+@[^@\s]+\.[a-z]{2,}$' then
    v_missing := array_append(v_missing, 'owner.email');
  end if;

  if length(btrim(coalesce(p #>> '{salon,display_name}', ''))) < 2 then
    v_missing := array_append(v_missing, 'salon.display_name');
  end if;
  if length(btrim(coalesce(p #>> '{salon,legal_name}', ''))) < 2 then
    v_missing := array_append(v_missing, 'salon.legal_name');
  end if;
  if coalesce(p #>> '{salon,phone}', '') !~ '^[6-9][0-9]{9}$' then
    v_missing := array_append(v_missing, 'salon.phone');
  end if;
  if length(btrim(coalesce(p #>> '{salon,address,line1}', ''))) < 3 then
    v_missing := array_append(v_missing, 'salon.address.line1');
  end if;
  if length(btrim(coalesce(p #>> '{salon,address,city}', ''))) < 2 then
    v_missing := array_append(v_missing, 'salon.address.city');
  end if;
  if length(btrim(coalesce(p #>> '{salon,address,state}', ''))) < 2 then
    v_missing := array_append(v_missing, 'salon.address.state');
  end if;
  if coalesce(p #>> '{salon,address,pincode}', '') !~ '^[1-9][0-9]{5}$' then
    v_missing := array_append(v_missing, 'salon.address.pincode');
  end if;
  -- Optional, but if given it must be a well-formed GSTIN.
  if coalesce(btrim(p #>> '{salon,gst_number}'), '') <> ''
     and upper(btrim(p #>> '{salon,gst_number}'))
         !~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$' then
    v_missing := array_append(v_missing, 'salon.gst_number');
  end if;

  -- Hours: at least one open day, each open day ending after it starts.
  if jsonb_typeof(p -> 'hours') <> 'array' then
    v_missing := array_append(v_missing, 'hours');
  else
    for v_s in select * from jsonb_array_elements(p -> 'hours') loop
      if coalesce((v_s ->> 'open')::boolean, false) then
        if (v_s ->> 'day') !~ '^[0-6]$'
           or coalesce(v_s ->> 'starts', '') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
           or coalesce(v_s ->> 'ends', '')   !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
           or (v_s ->> 'ends')::time <= (v_s ->> 'starts')::time then
          v_missing := array_append(v_missing, 'hours');
          exit;
        end if;
        v_open := v_open + 1;
      end if;
    end loop;
    if v_open = 0 and not ('hours' = any(v_missing)) then
      v_missing := array_append(v_missing, 'hours');
    end if;
  end if;

  -- Services: at least one, each with a name, a price and a duration.
  if jsonb_typeof(p -> 'services') <> 'array' or jsonb_array_length(p -> 'services') = 0
     or jsonb_array_length(p -> 'services') > 80 then
    v_missing := array_append(v_missing, 'services');
  else
    for v_s in select * from jsonb_array_elements(p -> 'services') loop
      if length(btrim(coalesce(v_s ->> 'name', ''))) = 0
         or coalesce(v_s ->> 'price_rupees', '') !~ '^[0-9]{1,6}$'
         or coalesce(v_s ->> 'duration_minutes', '') !~ '^[0-9]{1,3}$'
         or (v_s ->> 'duration_minutes')::int not between 5 and 600 then
        v_missing := array_append(v_missing, 'services');
        exit;
      end if;
    end loop;
  end if;

  if jsonb_typeof(coalesce(p -> 'stylists', '[]'::jsonb)) <> 'array'
     or jsonb_array_length(coalesce(p -> 'stylists', '[]'::jsonb)) > 30 then
    v_missing := array_append(v_missing, 'stylists');
  end if;

  -- DPDP ss.5 and 13: customers must be told who answers a question about
  -- their data. Activation refuses a salon without it (0053), so it is asked
  -- for here rather than discovered missing later.
  if length(btrim(coalesce(p #>> '{privacy,name}', ''))) < 2
     or (coalesce(p #>> '{privacy,email}', '') !~* '^[^@\s]+@[^@\s]+\.[a-z]{2,}$'
         and coalesce(p #>> '{privacy,phone}', '') !~ '^[6-9][0-9]{9}$') then
    v_missing := array_append(v_missing, 'privacy');
  end if;

  if jsonb_typeof(p -> 'languages') <> 'array' or jsonb_array_length(p -> 'languages') = 0 then
    v_missing := array_append(v_missing, 'languages');
  else
    for v_lang in select jsonb_array_elements_text(p -> 'languages') loop
      if v_lang not in ('en', 'hi', 'hi_Latn') then
        v_missing := array_append(v_missing, 'languages');
        exit;
      end if;
    end loop;
  end if;

  if coalesce(p #>> '{brand,colour}', '') <> ''
     and (p #>> '{brand,colour}') !~ '^#[0-9A-Fa-f]{6}$' then
    v_missing := array_append(v_missing, 'brand.colour');
  end if;

  if coalesce((p #>> '{consent,terms}')::boolean, false) is not true
     or coalesce((p #>> '{consent,dpa}')::boolean, false) is not true then
    v_missing := array_append(v_missing, 'consent');
  end if;

  return v_missing;
end;
$$;

revoke all on function app.signup_missing(jsonb) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 6. Phone verification - the same discipline as otp_begin / otp_attempt
-- ---------------------------------------------------------------------------

create or replace function public.signup_otp_begin(p_phone text, p_caller text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hash   bytea;
  v_caller text := coalesce(nullif(btrim(coalesce(p_caller, '')), ''), 'unknown');
begin
  begin
    v_hash := app.phone_hash(p_phone);
  exception when others then
    return jsonb_build_object('ok', false, 'reason', 'invalid_phone');
  end;

  -- Every send is an SMS Crayora pays for, from a public page.
  if not app.rate_limit_hit('signup_otp_phone:' || encode(v_hash, 'hex'), 3, interval '10 minutes')
     or not app.rate_limit_hit('signup_otp_phone_day:' || encode(v_hash, 'hex'), 8, interval '1 day')
     or not app.rate_limit_hit('signup_otp_caller:' || v_caller, 10, interval '10 minutes')
     or not app.rate_limit_hit('signup_otp_caller_day:' || v_caller, 30, interval '1 day')
     -- A ceiling on the whole page, so a botnet cannot drain the account.
     or not app.rate_limit_hit('signup_otp_global_day', 1000, interval '1 day') then
    return jsonb_build_object('ok', false, 'reason', 'rate_limited');
  end if;

  return jsonb_build_object('ok', true, 'mobile', app.canonical_phone(p_phone));
end;
$$;

create or replace function public.signup_otp_record(p_phone text, p_verification_id text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hash bytea := app.phone_hash(p_phone);
  v_id   uuid;
begin
  -- A resend supersedes the previous challenge.
  update public.signup_otp_challenges set consumed_at = now()
   where phone_hash = v_hash and consumed_at is null;

  insert into public.signup_otp_challenges (phone_hash, verification_id)
  values (v_hash, p_verification_id)
  returning id into v_id;
  return v_id;
end;
$$;

-- Counts the attempt BEFORE the check is made.
create or replace function public.signup_otp_attempt(p_challenge_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.signup_otp_challenges%rowtype;
begin
  update public.signup_otp_challenges
     set attempts = attempts + 1
   where id = p_challenge_id
     and consumed_at is null
     and expires_at > now()
     and attempts < 5
  returning * into v_row;

  if v_row.id is null then
    if exists (select 1 from public.signup_otp_challenges
                where id = p_challenge_id and attempts >= 5 and consumed_at is null) then
      return jsonb_build_object('ok', false, 'reason', 'too_many_attempts');
    end if;
    return jsonb_build_object('ok', false, 'reason', 'expired');
  end if;

  return jsonb_build_object('ok', true, 'verification_id', v_row.verification_id,
                            'attempts_left', 5 - v_row.attempts);
end;
$$;

-- 2Factor said "OTP Matched". Consume the challenge and open - or resume -
-- the application under a fresh browser token.
--
-- The browser sends the phone again (the challenge stores only its hash), and
-- it must hash to the challenge's: a caller cannot verify one number and open
-- an application for another.
create or replace function public.signup_otp_complete(
  p_challenge_id uuid,
  p_phone        text,
  p_token_hash   bytea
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
  v_resumed boolean;
begin
  if p_token_hash is null or length(p_token_hash) <> 32 then
    raise exception 'signup_otp_complete: token hash must be 32 bytes' using errcode = '22023';
  end if;

  update public.signup_otp_challenges
     set consumed_at = now()
   where id = p_challenge_id and phone_hash = v_hash
     and consumed_at is null and expires_at > now()
  returning phone_hash into v_matched;

  if v_matched is null then
    return jsonb_build_object('ok', false, 'reason', 'expired');
  end if;

  -- One phone, one salon. Asked only now that the phone is PROVEN, so the
  -- answer tells nobody anything about a number they do not hold.
  if exists (select 1 from public.users u where u.phone_hash = v_hash and u.active) then
    return jsonb_build_object('ok', false, 'reason', 'already_owner');
  end if;

  v_resumed := exists (select 1 from public.salon_applications
                        where phone_hash = v_hash and status <> 'provisioned');

  insert into public.salon_applications (token_hash, phone_hash, owner_phone, data)
  values (p_token_hash, v_hash, app.canonical_phone(p_phone),
          jsonb_build_object('salon', jsonb_build_object('phone', app.canonical_phone(p_phone))))
  on conflict (phone_hash) where status <> 'provisioned'
  do update set token_hash = excluded.token_hash, updated_at = now()
  returning id into v_id;

  return jsonb_build_object('ok', true, 'application_id', v_id, 'resumed', v_resumed);
end;
$$;

-- ---------------------------------------------------------------------------
-- 7. Reading and saving, behind the browser's token
-- ---------------------------------------------------------------------------

create or replace function app.signup_row(p_id uuid, p_token_hash bytea)
returns public.salon_applications
language sql
stable
security definer
set search_path = ''
as $$
  select a.* from public.salon_applications a
   where a.id = p_id and a.token_hash = p_token_hash
$$;

revoke all on function app.signup_row(uuid, bytea) from public, anon, authenticated;

create or replace function public.signup_load(p_id uuid, p_token_hash bytea)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_app  public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_code text;
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  select join_code into v_code from public.salons where id = v_app.provisioned_salon_id;
  return jsonb_build_object(
    'ok', true,
    'status', v_app.status,
    'plan', v_app.plan,
    'data', v_app.data,
    'owner_phone', v_app.owner_phone,
    'missing', to_jsonb(app.signup_missing(v_app.data)),
    'join_code', v_code);
end;
$$;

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
           razorpay_order_id = null, amount_paise = null, updated_at = now()
     where id = v_app.id;
  else
    update public.salon_applications
       set data = p_data, updated_at = now()
     where id = v_app.id;
  end if;

  return jsonb_build_object('ok', true, 'missing', to_jsonb(app.signup_missing(p_data)));
end;
$$;

-- ---------------------------------------------------------------------------
-- 8. Checkout: complete, then an order for the plan's price
-- ---------------------------------------------------------------------------

create or replace function public.signup_checkout(p_id uuid, p_token_hash bytea)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app     public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_missing text[];
  v_plan    public.plans%rowtype;
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_app.status in ('paid', 'provisioned') then
    return jsonb_build_object('ok', false, 'reason', 'already_paid');
  end if;

  -- The page cannot reach payment with a field missing, and this is why: the
  -- same check runs here, on the server, before any order exists.
  v_missing := app.signup_missing(v_app.data);
  if cardinality(v_missing) > 0 then
    return jsonb_build_object('ok', false, 'reason', 'incomplete', 'missing', to_jsonb(v_missing));
  end if;

  select * into v_plan from public.plans where code = v_app.plan;

  return jsonb_build_object(
    'ok', true,
    'plan', v_plan.code,
    'plan_name', v_plan.name,
    -- From the price list, never from the browser.
    'amount_paise', v_plan.monthly_price_paise,
    'existing_order_id',
      case when v_app.status = 'payment_pending'
            and v_app.amount_paise = v_plan.monthly_price_paise
           then v_app.razorpay_order_id end,
    'owner_name', v_app.data #>> '{owner,name}',
    'owner_email', v_app.data #>> '{owner,email}',
    'owner_phone', v_app.owner_phone,
    'salon_name', v_app.data #>> '{salon,display_name}');
end;
$$;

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
         amount_paise = p_amount_paise, updated_at = now()
   where id = v_app.id;
  return jsonb_build_object('ok', true);
end;
$$;

-- Called by the Edge Function ONLY after Razorpay itself said this payment is
-- captured, for this order, for this amount. Idempotent: the browser handler
-- and a later "check again" may both arrive.
create or replace function public.signup_payment_confirmed(
  p_id           uuid,
  p_order_id     text,
  p_payment_id   text,
  p_amount_paise bigint
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.salon_applications%rowtype;
begin
  select * into v_app from public.salon_applications where id = p_id for update;
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;

  if v_app.status in ('paid', 'provisioned') then
    if v_app.razorpay_payment_id = p_payment_id then
      -- The same payment again ("check again", or the handler and a retry):
      -- finish the salon if an earlier attempt could not.
      return app.signup_try_provision(v_app.id);
    end if;
    -- A SECOND payment for an application already paid. The money is real and
    -- must be refunded by a person: refused here, alerted by the caller.
    return jsonb_build_object('ok', false, 'reason', 'duplicate_payment');
  end if;

  if v_app.razorpay_order_id is distinct from p_order_id then
    return jsonb_build_object('ok', false, 'reason', 'order_mismatch');
  end if;
  if v_app.amount_paise is distinct from p_amount_paise then
    return jsonb_build_object('ok', false, 'reason', 'amount_mismatch');
  end if;

  update public.salon_applications
     set status = 'paid', razorpay_payment_id = p_payment_id,
         paid_at = now(), updated_at = now()
   where id = v_app.id;

  return app.signup_try_provision(v_app.id);
end;
$$;

-- ---------------------------------------------------------------------------
-- 9. Creating the salon - one transaction (RULES 6.2), in `setup` (6.3)
-- ---------------------------------------------------------------------------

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

  return jsonb_build_object('ok', true, 'salon_id', v_salon, 'join_code', v_code);
end;
$$;

revoke all on function app.provision_application(uuid) from public, anon, authenticated;

comment on function app.provision_application(uuid) is
  'ADR-43. Creates a PAID application''s salon in one transaction, in `setup` (RULES 6.2, 6.3): salon, subscription with the first month, the Razorpay payment, the owner login, integration rows, services, stylists with the salon''s hours, and the audit row. Never activates.';

-- Create the salon for a paid application, in a SUBTRANSACTION: if creating
-- it fails, the payment stays recorded (`paid`, with the reason) - the money
-- is real - and the console can retry. Not in `public`: the admin-plane gate
-- forbids a provisioning function there, one grant from callable.
create or replace function app.signup_try_provision(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_out jsonb;
begin
  begin
    v_out := app.provision_application(p_id);
  exception when others then
    update public.salon_applications
       set last_error = left(sqlerrm, 300), updated_at = now()
     where id = p_id;
    return jsonb_build_object('ok', true, 'status', 'paid', 'provisioned', false);
  end;
  return jsonb_build_object('ok', true, 'status', 'provisioned', 'provisioned', true,
                            'join_code', v_out ->> 'join_code');
end;
$$;

revoke all on function app.signup_try_provision(uuid) from public, anon, authenticated;

-- The console's retry, for an application left `paid` (RULES 6.5: audited).
create or replace function app_admin.retry_signup_provision(p_actor_admin_id uuid, p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_out jsonb;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  v_out := app.provision_application(p_id);
  perform app_admin.audit(
    (v_out ->> 'salon_id')::uuid, p_actor_admin_id, 'salon.self_signup_retried',
    'salon_applications', p_id::text, null, null, v_out);
  return v_out;
end;
$$;

-- ---------------------------------------------------------------------------
-- Grants: service_role only. The join-flow gate asserts anon/authenticated
-- reach exactly two public functions; none of these may become a third.
-- ---------------------------------------------------------------------------

do $$
declare
  f text;
begin
  foreach f in array array[
    'public.plan_catalogue()',
    'public.signup_otp_begin(text, text)',
    'public.signup_otp_record(text, text)',
    'public.signup_otp_attempt(uuid)',
    'public.signup_otp_complete(uuid, text, bytea)',
    'public.signup_load(uuid, bytea)',
    'public.signup_save(uuid, bytea, text, jsonb)',
    'public.signup_checkout(uuid, bytea)',
    'public.signup_order_recorded(uuid, bytea, text, bigint)',
    'public.signup_payment_confirmed(uuid, text, text, bigint)'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end;
$$;

select app_admin.close_privileges();
