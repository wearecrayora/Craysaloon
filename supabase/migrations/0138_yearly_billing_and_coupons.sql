-- 0138: yearly billing at 10% off, and Crayora's coupon codes (8 Dec 2026, ADR-45)
--
-- Two things, both decided at the website's checkout and nowhere else:
--
-- 1. YEARLY. Every plan can be bought for a year, paid up front, at 10% off
--    twelve months (plans.yearly_discount_bp = 1000). The price is computed
--    here from public.plans - never sent by the browser - and rounded to the
--    rupee: Starter 53,989, Growth 97,189, Pro 1,07,989. A yearly salon renews
--    yearly at the same discount (subscriptions.billing_cycle).
--
-- 2. COUPONS. A super-admin creates a code in the console. One coupon is one
--    offer, of one kind:
--      percent     - a percentage off the first payment
--      amount      - rupees off the first payment
--      trial       - N free days instead of the first period, for Re 1
--      bonus_days  - the full price, and N extra days on the first period
--    with any of these limits: plans, monthly/yearly, a start and an end,
--    a total number of uses (1 = a one-time code), and one owner's mobile
--    number. A number can use a coupon once, ever.
--
-- RULES 6.1 holds: a salon is still created only after Razorpay confirmed a
-- payment, server to server. That is why nothing is ever free outright: every
-- order is at least Re 1 (Razorpay's minimum). A trial code and a 100%-off
-- code both cost Re 1 - a real payment, from a real payment method, that
-- creates the salon in `setup`. Activation stays a human act (6.3).
--
-- A coupon is RESERVED when an order is made for it, and REDEEMED when that
-- order is paid. A reservation holds a one-time code for an hour; after that
-- it no longer counts against the limit. A payment that arrives later is still
-- honoured - the money is real, and was taken at the quoted price.

-- ---------------------------------------------------------------------------
-- 1. Yearly prices
-- ---------------------------------------------------------------------------

alter table public.plans
  add column yearly_discount_bp integer not null default 1000
    check (yearly_discount_bp between 0 and 5000);

comment on column public.plans.yearly_discount_bp is
  'Discount on twelve months when bought for a year, in basis points (1000 = 10%%). 0138.';

-- The price of one billing period: a month, or a year at the discount,
-- rounded to the rupee.
create or replace function app.cycle_price_paise(p_monthly bigint, p_cycle text, p_discount_bp integer)
returns bigint
language sql
immutable
set search_path = ''
as $$
  select case p_cycle
           when 'yearly' then
             (round(p_monthly * 12 * (10000 - coalesce(p_discount_bp, 0)) / 10000.0 / 100.0) * 100)::bigint
           else p_monthly
         end
$$;

revoke all on function app.cycle_price_paise(bigint, text, integer) from public, anon, authenticated;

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
           'yearly_price_paise', app.cycle_price_paise(p.monthly_price_paise, 'yearly', p.yearly_discount_bp),
           'yearly_discount_bp', p.yearly_discount_bp,
           'staff_logins', p.staff_logins,
           'features', to_jsonb(p.features),
           'recommended', p.recommended) order by p.sort), '[]'::jsonb)
    from public.plans p
$$;

-- ---------------------------------------------------------------------------
-- 2. The salon's billing cycle
-- ---------------------------------------------------------------------------

alter table public.subscriptions
  add column billing_cycle text not null default 'monthly'
    check (billing_cycle in ('monthly', 'yearly'));

comment on column public.subscriptions.billing_cycle is
  'Monthly or yearly (0138). monthly_price_paise stays the monthly list price; a yearly salon renews at app.renewal_paise().';

-- What the salon's next renewal costs.
create or replace function app.renewal_paise(p_salon uuid)
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select app.cycle_price_paise(s.monthly_price_paise, s.billing_cycle, coalesce(p.yearly_discount_bp, 1000))
    from public.subscriptions s
    left join public.plans p on p.code = s.plan
   where s.salon_id = p_salon
$$;

revoke all on function app.renewal_paise(uuid) from public, anon, authenticated;

-- A trial's Re 1 covers no whole month: it is recorded with months = 0. A
-- reversal of one is months 0 too.
alter table public.subscription_payments drop constraint subscription_payments_amount_and_months;
alter table public.subscription_payments add constraint subscription_payments_amount_and_months check (
  (reverses_id is null and amount_paise > 0 and months between 0 and 24)
  or (reverses_id is not null and amount_paise < 0 and months between -24 and 0
      and length(btrim(coalesce(reason, ''))) > 0));

-- ---------------------------------------------------------------------------
-- 3. Coupons
-- ---------------------------------------------------------------------------

create table public.coupons (
  id               uuid primary key default extensions.gen_random_uuid(),
  code             text not null unique check (code ~ '^[A-Z0-9][A-Z0-9-]{2,31}$'),
  kind             text not null check (kind in ('percent', 'amount', 'trial', 'bonus_days')),
  percent_bp       integer check (percent_bp between 1 and 10000),
  amount_off_paise bigint check (amount_off_paise between 100 and 100000000),
  trial_days       integer check (trial_days between 1 and 90),
  bonus_days       integer check (bonus_days between 1 and 365),
  -- null = every plan / both cycles
  plans            text[] check (plans is null or (cardinality(plans) > 0 and plans <@ array['starter', 'growth', 'pro'])),
  cycles           text[] check (cycles is null or (cardinality(cycles) > 0 and cycles <@ array['monthly', 'yearly'])),
  valid_from       timestamptz,
  valid_until      timestamptz,
  -- null = unlimited; 1 = a one-time code
  max_redemptions  integer check (max_redemptions is null or max_redemptions >= 1),
  -- Only this owner's number may use it (the hash, and the last four to show).
  phone_hash       bytea,
  phone_last4      text check (phone_last4 is null or phone_last4 ~ '^[0-9]{4}$'),
  note             text check (note is null or length(note) <= 300),
  active           boolean not null default true,
  created_by       uuid not null references public.platform_admins(id),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  -- One value, and the one its kind needs.
  check (num_nonnulls(percent_bp, amount_off_paise, trial_days, bonus_days) = 1),
  check ((kind = 'percent') = (percent_bp is not null)),
  check ((kind = 'amount') = (amount_off_paise is not null)),
  check ((kind = 'trial') = (trial_days is not null)),
  check ((kind = 'bonus_days') = (bonus_days is not null)),
  check (valid_until is null or valid_from is null or valid_until > valid_from),
  check ((phone_hash is null) = (phone_last4 is null))
);

alter table public.coupons enable row level security;
alter table public.coupons force row level security;
revoke all on public.coupons from public, anon, authenticated;

comment on table public.coupons is
  'Crayora''s coupon codes (0138, ADR-45). Created and switched off by a super-admin in the console, audited. Applied only at the website checkout, priced by app.signup_quote. Never deleted: a used code is history.';

create table public.coupon_redemptions (
  id               bigint generated always as identity primary key,
  coupon_id        uuid not null references public.coupons(id),
  -- An unpaid application can be erased (0137); its reservation goes with it.
  -- A paid one never is, so a redeemed row is never lost.
  application_id   uuid not null references public.salon_applications(id) on delete cascade,
  phone_hash       bytea not null,
  status           text not null check (status in ('reserved', 'redeemed', 'released')),
  plan             text not null,
  billing_cycle    text not null check (billing_cycle in ('monthly', 'yearly')),
  list_price_paise bigint not null check (list_price_paise > 0),
  discount_paise   bigint not null check (discount_paise >= 0),
  amount_paise     bigint not null check (amount_paise >= 100),
  reserved_at      timestamptz not null default now(),
  redeemed_at      timestamptz,
  released_at      timestamptz
);

-- A number uses a coupon once; an application holds one coupon at a time.
create unique index coupon_redemptions_once_per_phone
  on public.coupon_redemptions (coupon_id, phone_hash) where status <> 'released';
create unique index coupon_redemptions_one_per_application
  on public.coupon_redemptions (application_id) where status <> 'released';
create index coupon_redemptions_coupon_idx on public.coupon_redemptions (coupon_id, status);

alter table public.coupon_redemptions enable row level security;
alter table public.coupon_redemptions force row level security;
revoke all on public.coupon_redemptions from public, anon, authenticated;

comment on table public.coupon_redemptions is
  'Each use of a coupon (0138): reserved when an order is made, redeemed when it is paid, released when the owner changes their mind. Server-only.';

-- ---------------------------------------------------------------------------
-- 4. The application carries its billing choice
-- ---------------------------------------------------------------------------

alter table public.salon_applications
  add column billing_cycle    text not null default 'monthly' check (billing_cycle in ('monthly', 'yearly')),
  add column coupon_id        uuid references public.coupons(id),
  add column coupon_code      text,
  add column list_price_paise bigint,
  add column discount_paise   bigint,
  add column trial_days       integer,
  add column bonus_days       integer,
  add column coupon_failures  integer not null default 0,
  add column coupon_failed_at timestamptz;

-- ---------------------------------------------------------------------------
-- 5. The quote: what this application pays, from the price list and a code
-- ---------------------------------------------------------------------------

create or replace function app.signup_quote(p_app_id uuid, p_cycle text, p_code text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  a        public.salon_applications%rowtype;
  pl       public.plans%rowtype;
  c        public.coupons%rowtype;
  v_cycle  text := coalesce(nullif(btrim(coalesce(p_cycle, '')), ''), 'monthly');
  v_code   text := nullif(upper(btrim(coalesce(p_code, ''))), '');
  v_list   bigint;
  v_months integer;
  v_disc   bigint := 0;
  v_amount bigint;
  v_used   integer;
  v_base   jsonb;
begin
  select * into a from public.salon_applications where id = p_app_id;
  if a.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_cycle not in ('monthly', 'yearly') then
    return jsonb_build_object('ok', false, 'reason', 'bad_cycle');
  end if;
  select * into pl from public.plans where code = a.plan;
  if pl.code is null then
    return jsonb_build_object('ok', false, 'reason', 'no_plan');
  end if;

  v_list := app.cycle_price_paise(pl.monthly_price_paise, v_cycle, pl.yearly_discount_bp);
  v_months := case v_cycle when 'yearly' then 12 else 1 end;
  v_base := jsonb_build_object(
    'ok', true, 'plan', pl.code, 'plan_name', pl.name, 'cycle', v_cycle, 'months', v_months,
    'monthly_price_paise', pl.monthly_price_paise,
    'yearly_discount_bp', pl.yearly_discount_bp,
    -- Twelve months at the monthly price: what "10% off" is 10% of.
    'full_price_paise', pl.monthly_price_paise * v_months,
    'list_price_paise', v_list);

  if v_code is null then
    return v_base || jsonb_build_object('discount_paise', 0, 'amount_paise', v_list,
                                        'coupon', null, 'trial_days', null, 'bonus_days', null);
  end if;

  select * into c from public.coupons where code = v_code;
  if c.id is null or not c.active then
    return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'not_found', 'code', v_code);
  end if;
  if c.valid_from is not null and now() < c.valid_from then
    return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'not_started', 'code', v_code);
  end if;
  if c.valid_until is not null and now() >= c.valid_until then
    return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'expired', 'code', v_code);
  end if;
  if c.plans is not null and not (pl.code = any(c.plans)) then
    return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'wrong_plan', 'code', v_code,
                              'plans', to_jsonb(c.plans));
  end if;
  if c.cycles is not null and not (v_cycle = any(c.cycles)) then
    return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'wrong_cycle', 'code', v_code,
                              'cycles', to_jsonb(c.cycles));
  end if;
  if c.phone_hash is not null and c.phone_hash is distinct from a.phone_hash then
    return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'not_for_you', 'code', v_code);
  end if;
  if exists (select 1 from public.coupon_redemptions r
              where r.coupon_id = c.id and r.phone_hash = a.phone_hash
                and r.status = 'redeemed' and r.application_id <> a.id) then
    return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'already_used', 'code', v_code);
  end if;
  if c.max_redemptions is not null then
    select count(*) into v_used
      from public.coupon_redemptions r
     where r.coupon_id = c.id
       and r.application_id <> a.id
       and (r.status = 'redeemed'
            or (r.status = 'reserved' and r.reserved_at > now() - interval '1 hour'));
    if v_used >= c.max_redemptions then
      return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'used_up', 'code', v_code);
    end if;
  end if;

  v_disc := case c.kind
              when 'percent' then (round(v_list * c.percent_bp / 10000.0 / 100.0) * 100)::bigint
              when 'amount'  then c.amount_off_paise
              when 'trial'   then v_list
              else 0
            end;
  -- Never below Re 1: a salon is created only by a payment Razorpay confirmed.
  v_amount := greatest(v_list - v_disc, 100);
  v_disc := v_list - v_amount;

  return v_base || jsonb_build_object(
    'discount_paise', v_disc,
    'amount_paise', v_amount,
    'trial_days', c.trial_days,
    'bonus_days', c.bonus_days,
    'coupon', jsonb_build_object('id', c.id, 'code', c.code, 'kind', c.kind,
                                 'percent_bp', c.percent_bp, 'amount_off_paise', c.amount_off_paise,
                                 'trial_days', c.trial_days, 'bonus_days', c.bonus_days));
end;
$$;

revoke all on function app.signup_quote(uuid, text, text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 6. Checkout: the quote, for the page (and the confirm step's order id)
-- ---------------------------------------------------------------------------

drop function public.signup_checkout(uuid, bytea);

create function public.signup_checkout(
  p_id         uuid,
  p_token_hash bytea,
  p_cycle      text default null,
  p_coupon     text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app     public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_missing text[];
  v_cycle   text;
  v_code    text;
  q         jsonb;
  v_who     jsonb;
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

  v_who := jsonb_build_object(
    'owner_name', v_app.data #>> '{owner,name}',
    'owner_email', v_app.data #>> '{owner,email}',
    'owner_phone', v_app.owner_phone,
    'salon_name', v_app.data #>> '{salon,display_name}');

  -- No choice given: the order already made, as it was made. "I've paid,
  -- check again" must find it even if its coupon has since run out.
  if p_cycle is null and v_app.status = 'payment_pending' then
    return jsonb_build_object(
      'ok', true, 'plan', v_app.plan,
      'plan_name', (select name from public.plans where code = v_app.plan),
      'cycle', v_app.billing_cycle,
      'list_price_paise', v_app.list_price_paise,
      'discount_paise', v_app.discount_paise,
      'amount_paise', v_app.amount_paise,
      'trial_days', v_app.trial_days, 'bonus_days', v_app.bonus_days,
      'coupon', case when v_app.coupon_code is not null then jsonb_build_object('code', v_app.coupon_code) end,
      'existing_order_id', v_app.razorpay_order_id) || v_who;
  end if;

  v_cycle := coalesce(p_cycle, v_app.billing_cycle);
  v_code := case when p_cycle is null then v_app.coupon_code
                 else nullif(upper(btrim(coalesce(p_coupon, ''))), '') end;

  -- Guessing codes: ten wrong ones an hour per application.
  if v_code is not null and v_app.coupon_failures >= 10
     and v_app.coupon_failed_at > now() - interval '1 hour' then
    return jsonb_build_object('ok', false, 'reason', 'coupon', 'coupon_error', 'too_many', 'code', v_code);
  end if;

  q := app.signup_quote(v_app.id, v_cycle, v_code);
  if not coalesce((q ->> 'ok')::boolean, false) then
    if q ->> 'coupon_error' = 'not_found' then
      update public.salon_applications
         set coupon_failures = case when coupon_failed_at > now() - interval '1 hour'
                                    then coupon_failures + 1 else 1 end,
             coupon_failed_at = now()
       where id = v_app.id;
    end if;
    return q;
  end if;

  return (q - 'coupon') || jsonb_build_object(
    -- The coupon as the page shows it - never the row's id.
    'coupon', case when q -> 'coupon' <> 'null'::jsonb then (q -> 'coupon') - 'id' end,
    'existing_order_id',
      case when v_app.status = 'payment_pending'
            and v_app.amount_paise = (q ->> 'amount_paise')::bigint
            and v_app.billing_cycle = v_cycle
            and v_app.coupon_code is not distinct from v_code
           then v_app.razorpay_order_id end) || v_who;
end;
$$;

revoke all on function public.signup_checkout(uuid, bytea, text, text) from public, anon, authenticated;
grant execute on function public.signup_checkout(uuid, bytea, text, text) to service_role;

-- ---------------------------------------------------------------------------
-- 7. An order is made: priced again, recorded, the coupon reserved
-- ---------------------------------------------------------------------------

drop function public.signup_order_recorded(uuid, bytea, text, bigint);

create function public.signup_order_recorded(
  p_id           uuid,
  p_token_hash   bytea,
  p_order_id     text,
  p_amount_paise bigint,
  p_cycle        text default null,
  p_coupon       text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app   public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_cycle text := coalesce(p_cycle, 'monthly');
  v_code  text := nullif(upper(btrim(coalesce(p_coupon, ''))), '');
  q       jsonb;
begin
  if v_app.id is null or v_app.status not in ('draft', 'payment_pending') then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;

  q := app.signup_quote(v_app.id, v_cycle, v_code);
  if not coalesce((q ->> 'ok')::boolean, false) then
    return q;
  end if;
  -- The order must be for exactly what this server quoted.
  if p_amount_paise is distinct from (q ->> 'amount_paise')::bigint then
    raise exception 'signup_order_recorded: amount is not the quoted price' using errcode = '22023';
  end if;

  update public.salon_applications
     set status = 'payment_pending', razorpay_order_id = p_order_id,
         amount_paise = p_amount_paise,
         billing_cycle = v_cycle,
         coupon_code = v_code,
         coupon_id = (q #>> '{coupon,id}')::uuid,
         list_price_paise = (q ->> 'list_price_paise')::bigint,
         discount_paise = (q ->> 'discount_paise')::bigint,
         trial_days = (q ->> 'trial_days')::integer,
         bonus_days = (q ->> 'bonus_days')::integer,
         checkout_at = coalesce(checkout_at, now()), last_active_at = now(),
         updated_at = now()
   where id = v_app.id;

  -- One coupon per application: whatever it held before is let go.
  update public.coupon_redemptions
     set status = 'released', released_at = now()
   where application_id = v_app.id and status = 'reserved';

  if v_code is not null then
    insert into public.coupon_redemptions
      (coupon_id, application_id, phone_hash, status, plan, billing_cycle,
       list_price_paise, discount_paise, amount_paise)
    values
      ((q #>> '{coupon,id}')::uuid, v_app.id, v_app.phone_hash, 'reserved', v_app.plan, v_cycle,
       (q ->> 'list_price_paise')::bigint, (q ->> 'discount_paise')::bigint, p_amount_paise);
  end if;

  return jsonb_build_object('ok', true);
end;
$$;

revoke all on function public.signup_order_recorded(uuid, bytea, text, bigint, text, text) from public, anon, authenticated;
grant execute on function public.signup_order_recorded(uuid, bytea, text, bigint, text, text) to service_role;

-- ---------------------------------------------------------------------------
-- 8. Paid: the coupon is redeemed
-- ---------------------------------------------------------------------------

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

  -- 0138: the coupon this order was priced with is used. Honoured even if its
  -- hour-long hold had lapsed: the money was taken at the quoted price.
  if v_app.coupon_id is not null then
    update public.coupon_redemptions
       set status = 'redeemed', redeemed_at = now(), released_at = null
     where application_id = v_app.id and coupon_id = v_app.coupon_id
       and status <> 'redeemed';
  end if;

  return app.signup_try_provision(v_app.id);
end;
$$;

-- ---------------------------------------------------------------------------
-- 9. The salon is created with the period that was bought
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
  v_months   integer;
  v_end      timestamptz;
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

  -- 0138: what was bought. A trial is its days (Re 1, months 0); otherwise a
  -- month or a year. Bonus days from a coupon come on top.
  v_months := case when v_app.trial_days is not null then 0
                   when v_app.billing_cycle = 'yearly' then 12
                   else 1 end;
  v_end := case when v_app.trial_days is not null then now() + make_interval(days => v_app.trial_days)
                else now() + make_interval(months => v_months) end
           + make_interval(days => coalesce(v_app.bonus_days, 0));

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
    monthly_price_paise, billing_cycle, billing_starts_on, renews_at
  )
  values (
    v_salon, v_plan.code, 'active'::public.subscription_status, 0,
    'waived'::public.setup_fee_status, 'No setup fee - self-signup (0123)',
    v_plan.monthly_price_paise, v_app.billing_cycle, current_date, v_end
  );

  -- The first period, as Razorpay confirmed it.
  insert into public.subscription_payments
    (salon_id, amount_paise, months, period_start, period_end, reference, paid_on,
     recorded_by, source)
  values
    (v_salon, v_app.amount_paise, v_months, now(), v_end,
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
                        'billing_cycle', v_app.billing_cycle,
                        'amount_paise', v_app.amount_paise,
                        'coupon', v_app.coupon_code,
                        'trial_days', v_app.trial_days, 'bonus_days', v_app.bonus_days,
                        'paid_until', v_end,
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

-- The emails say what was bought.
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
  v_buy   jsonb;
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

  -- 0138: monthly or yearly, and the coupon if there was one.
  v_buy := jsonb_build_object(
    'cycle', a.billing_cycle,
    'list_price_paise', a.list_price_paise,
    'discount_paise', a.discount_paise,
    'coupon_code', a.coupon_code,
    'coupon', (select jsonb_build_object('kind', c.kind, 'percent_bp', c.percent_bp,
                                         'amount_off_paise', c.amount_off_paise,
                                         'trial_days', c.trial_days, 'bonus_days', c.bonus_days)
                 from public.coupons c where c.id = a.coupon_id),
    'trial_days', a.trial_days, 'bonus_days', a.bonus_days,
    'paid_until', (select renews_at from public.subscriptions where salon_id = p_salon_id));

  perform app.mail_admins('admin_review',
    jsonb_build_object('owner_name', coalesce(a.owner_name, a.data #>> '{owner,name}'),
                       'owner_phone', a.owner_phone, 'owner_email', v_email,
                       'city', coalesce(a.city, a.data #>> '{salon,address,city}'),
                       'salon_name', a.data #>> '{salon,display_name}',
                       'plan', a.plan, 'amount_paise', a.amount_paise,
                       'join_code', v_code, 'salon_id', p_salon_id,
                       'keys', case when a.gateway_key_id is not null then a.gateway_mode else 'none' end)
      || v_buy,
    a.id, 'review:' || a.id::text);

  perform app.mail_enqueue('owner_received', v_email,
    jsonb_build_object('owner_name', coalesce(a.owner_name, a.data #>> '{owner,name}'),
                       'salon_name', a.data #>> '{salon,display_name}',
                       'plan', a.plan, 'amount_paise', a.amount_paise, 'join_code', v_code,
                       'keys_added', a.gateway_key_id is not null)
      || v_buy,
    a.id, 'received:' || a.id::text);
end;
$$;

revoke all on function app.signup_after_provision(uuid, uuid) from public, anon, authenticated;

-- The account page shows what was chosen.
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
    -- 0138: the billing choice of the order made (or paid).
    'billing_cycle', v_app.billing_cycle,
    'coupon_code', v_app.coupon_code,
    'trial_days', v_app.trial_days,
    'bonus_days', v_app.bonus_days,
    'paid_until', (select renews_at from public.subscriptions where salon_id = v_salon.id),
    'paid_at', v_app.paid_at,
    'review_note', v_app.review_note,
    'review_note_at', v_app.review_note_at,
    'webhook_token', coalesce(v_salon.webhook_token, v_app.webhook_token),
    'gateway', v_gw,
    'emails_off', v_app.emails_off_at is not null,
    -- 0131: the bank account, by its last four only.
    'bank', app.bank_public(app.bank_for_application(v_app.id)));
end;
$$;

-- ---------------------------------------------------------------------------
-- 10. The invoice says what the payment covered
-- ---------------------------------------------------------------------------

create or replace function app.issue_crayora_invoice(p_payment_id bigint)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  p          public.subscription_payments%rowtype;
  s          public.salons%rowtype;
  a          public.salon_applications%rowtype;
  v_fy       text;
  v_seq      integer;
  v_gstin    text := app.platform_setting('crayora_gstin');
  v_rate     integer := coalesce(app.platform_setting('crayora_gst_rate_bp')::integer, 1800);
  v_home     text := coalesce(app.platform_setting('crayora_state_code'), left(v_gstin, 2));
  v_state    text;
  v_buyer_st text;
  v_taxable  bigint;
  v_tax      bigint;
  v_cgst     bigint := 0;
  v_sgst     bigint := 0;
  v_igst     bigint := 0;
  v_id       uuid;
  v_plan     text;
  v_cycle    text;
  v_what     text;
  v_coupon   text;
begin
  select id into v_id from public.crayora_invoices where subscription_payment_id = p_payment_id;
  if v_id is not null then
    return v_id;
  end if;
  select * into p from public.subscription_payments where id = p_payment_id;
  if p.id is null or p.amount_paise <= 0 or p.reverses_id is not null then
    return null;
  end if;
  select * into s from public.salons where id = p.salon_id;
  select * into a from public.salon_applications where provisioned_salon_id = s.id;
  select coalesce(pl.name, sub.plan), sub.billing_cycle into v_plan, v_cycle
    from public.subscriptions sub left join public.plans pl on pl.code = sub.plan
   where sub.salon_id = s.id;

  v_state := coalesce(a.data #>> '{salon,address,state}', '');
  -- The buyer's state code: from their GSTIN when they have one.
  v_buyer_st := case when s.gst_number ~ '^[0-9]{2}' then left(s.gst_number, 2) end;

  -- 0138: a trial is its days; a year bought as a year says so; the coupon of
  -- the website's first payment is named.
  v_what := case
              when p.months = 0 then
                extract(day from (p.period_end - p.period_start))::int || '-day trial'
              else p.months || ' month' || case when p.months > 1 then 's' else '' end
                   || case when p.months = 12 and v_cycle = 'yearly' then ' (yearly)' else '' end
            end;
  v_coupon := case when a.coupon_code is not null
                    and p.reference = 'razorpay:' || a.razorpay_payment_id
                   then ', coupon ' || a.coupon_code end;

  v_fy := app.financial_year(p.created_at);
  insert into public.crayora_invoice_series (fy, last_seq) values (v_fy, 1)
  on conflict (fy) do update set last_seq = public.crayora_invoice_series.last_seq + 1
  returning last_seq into v_seq;

  if v_gstin is not null then
    -- GST-inclusive: taxable = total * 10000 / (10000 + rate), rounded.
    v_taxable := round(p.amount_paise * 10000.0 / (10000 + v_rate));
    v_tax := p.amount_paise - v_taxable;
    if v_home is not null and (v_buyer_st = v_home
         or (v_buyer_st is null and lower(v_state) = lower(coalesce(app.platform_setting('crayora_state'), '')))) then
      v_cgst := v_tax / 2;
      v_sgst := v_tax - v_cgst;
    else
      v_igst := v_tax;
    end if;
  else
    v_taxable := p.amount_paise;
  end if;

  insert into public.crayora_invoices
    (salon_id, subscription_payment_id, kind, number, fy, seq, supplier, bill_to, description, sac,
     total_paise, taxable_paise, cgst_paise, sgst_paise, igst_paise, gst_rate_bp, issued_at)
  values
    (s.id, p.id, case when v_gstin is not null then 'tax_invoice' else 'invoice' end,
     'CRY/' || v_fy || '/' || lpad(v_seq::text, 5, '0'), v_fy, v_seq,
     jsonb_build_object('name', coalesce(app.platform_setting('crayora_legal_name'), 'Crayora Technologies'),
                        'address', app.platform_setting('crayora_address'),
                        'state', app.platform_setting('crayora_state'),
                        'state_code', v_home,
                        'gstin', v_gstin, 'pan', app.platform_setting('crayora_pan'),
                        'email', app.platform_setting('crayora_email'),
                        'phone', app.platform_setting('crayora_phone')),
     jsonb_build_object('name', s.legal_name, 'trade_name', s.display_name, 'address', s.address,
                        'state', nullif(v_state, ''), 'state_code', v_buyer_st,
                        'gstin', s.gst_number, 'pan', s.pan_number, 'email', s.email, 'phone', s.phone),
     'Cray Salon ' || coalesce(v_plan, 'subscription') || ' plan - ' || v_what || ', '
       || to_char(p.period_start at time zone 'Asia/Kolkata', 'FMDD Mon YYYY') || ' to '
       || to_char(p.period_end at time zone 'Asia/Kolkata', 'FMDD Mon YYYY')
       || coalesce(v_coupon, ''),
     app.platform_setting('crayora_sac'),
     p.amount_paise, v_taxable, v_cgst, v_sgst, v_igst,
     case when v_gstin is not null then v_rate end, p.created_at)
  returning id into v_id;
  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- 11. Renewals, the owner's app, the console: at the salon's own cycle
-- ---------------------------------------------------------------------------

create or replace function app.billing_due_reminders()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  r     record;
  v_n   integer := 0;
  v_win text;
  v_p   jsonb;
begin
  for r in
    select s.salon_id, s.renews_at, s.billing_cycle, app.renewal_paise(s.salon_id) as amount_paise
      from public.subscriptions s
      join public.salons sa on sa.id = s.salon_id
     where s.renews_at is not null
       and sa.status = 'active'
       and s.renews_at > now()
       and s.renews_at <= now() + interval '7 days'
  loop
    v_win := case when r.renews_at <= now() + interval '1 day' then '1' else '7' end;
    v_p := jsonb_build_object(
      'renews_at', r.renews_at, 'amount_paise', r.amount_paise, 'cycle', r.billing_cycle,
      'window', v_win,
      'pay_url', (select l.short_url from public.subscription_payment_links l
                   where l.salon_id = r.salon_id and l.status = 'created'
                     and (l.expire_by is null or l.expire_by > now())
                   order by l.created_at desc limit 1));
    perform app.mail_owner('owner_renewal_due', v_p, r.salon_id,
                           'due' || v_win || ':' || r.salon_id::text || ':' || r.renews_at::text);
    if v_win = '7' then
      perform app.mail_admins_salon('admin_renewal_due', v_p, r.salon_id,
                                    'due7:' || r.salon_id::text || ':' || r.renews_at::text);
    end if;
    v_n := v_n + 1;
  end loop;
  return v_n;
end;
$$;

create or replace function public.my_salon_billing()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_role  text := app.current_app_role();
  v_out   jsonb;
begin
  if v_salon is null or v_role not in ('owner', 'manager', 'staff') then
    raise exception 'my_salon_billing: salon staff only' using errcode = '42501';
  end if;

  v_out := app.billing_dates(v_salon)
           || jsonb_build_object('read_only', not app.salon_writable(v_salon));

  -- What the salon pays is the owner's business, not the stylist's.
  if v_role in ('owner', 'manager') then
    v_out := v_out || (
      select jsonb_build_object('plan', s.plan, 'monthly_price_paise', s.monthly_price_paise,
                                'billing_cycle', s.billing_cycle,
                                'renewal_paise', app.renewal_paise(v_salon))
        from public.subscriptions s where s.salon_id = v_salon);
    v_out := v_out || coalesce((
      select jsonb_build_object('pay_url', l.short_url, 'pay_amount_paise', l.amount_paise,
                                'pay_expires_at', l.expire_by)
        from public.subscription_payment_links l
       where l.salon_id = v_salon
         and l.status = 'created'
         and l.short_url is not null
         and (l.expire_by is null or l.expire_by > now())
       order by l.created_at desc
       limit 1), '{}'::jsonb);
  end if;

  return coalesce(v_out, jsonb_build_object('state', 'unbilled', 'read_only', false));
end;
$$;

create or replace function app_admin.client_list(p_actor_admin_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', s.id, 'display_name', s.display_name, 'legal_name', s.legal_name,
             'join_code', s.join_code, 'status', s.status, 'city',
             coalesce((select coalesce(a.city, a.data #>> '{salon,address,city}')
                         from public.salon_applications a where a.provisioned_salon_id = s.id),
                      s.address),
             'owner_name', o.name, 'owner_phone', o.phone,
             'owner_email', app.salon_owner_email(s.id),
             'plan', sub.plan, 'monthly_price_paise', sub.monthly_price_paise,
             -- 0138
             'billing_cycle', sub.billing_cycle,
             'renewal_paise', app.renewal_paise(s.id),
             'billing', app.billing_state(s.id), 'renews_at', sub.renews_at,
             'paid_total_paise', coalesce((select sum(p.amount_paise) from public.subscription_payments p
                                            where p.salon_id = s.id), 0),
             'last_paid_on', (select max(p.paid_on) from public.subscription_payments p
                               where p.salon_id = s.id and p.amount_paise > 0),
             'open_link', (select l.short_url from public.subscription_payment_links l
                            where l.salon_id = s.id and l.status = 'created'
                              and (l.expire_by is null or l.expire_by > now())
                            order by l.created_at desc limit 1),
             'bank_status', (select b.status from public.salon_bank_accounts b where b.salon_id = s.id),
             'customers', (select count(*) from public.customers c
                            where c.salon_id = s.id and c.deleted_at is null),
             'logins', (select count(*) from public.users u where u.salon_id = s.id and u.active),
             'next_follow_up', (select min(n.follow_up_on) from public.client_notes n
                                 where n.salon_id = s.id and n.done_at is null),
             'last_contact_at', (select max(n.created_at) from public.client_notes n where n.salon_id = s.id),
             'created_at', s.created_at)
           order by s.created_at desc)
      from public.salons s
      left join public.subscriptions sub on sub.salon_id = s.id
      left join lateral (select u.name, u.phone from public.users u
                          where u.salon_id = s.id and u.role = 'owner'
                          order by u.active desc, u.created_at limit 1) o on true),
    '[]'::jsonb);
end;
$$;

create or replace function app_admin.platform_metrics(p_actor_admin_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_out jsonb;
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  with billed as (
    -- 0138: a yearly salon counts a twelfth of its year towards MRR.
    select s.salon_id, s.renews_at, app.billing_state(s.salon_id) as state,
           case when s.billing_cycle = 'yearly'
                then round(app.renewal_paise(s.salon_id) / 12.0)::bigint
                else s.monthly_price_paise end as monthly_paise
      from public.subscriptions s
      join public.salons sa on sa.id = s.salon_id
     where sa.status <> 'setup'
  ),
  first_bind as (
    select sa.id, sa.activated_at,
           (select min(b.occurred_at) from public.binding_events b
             where b.to_salon_id = sa.id and b.kind = 'bind') as first_at
      from public.salons sa
     where sa.activated_at is not null
  ),
  sends as (
    select d.channel::text as channel, count(*) as n
      from public.notification_deliveries d
     where d.created_at > now() - interval '30 days'
     group by d.channel
  )
  select jsonb_build_object(
    'salons', (select jsonb_object_agg(status, n) from
                (select sa.status::text as status, count(*) as n
                   from public.salons sa group by sa.status) x),
    'billing', (select jsonb_object_agg(state, n) from
                 (select state, count(*) as n from billed group by state) x),
    -- Only salons paid up today count towards recurring revenue.
    'mrr_paise', (select coalesce(sum(monthly_paise), 0) from billed where state = 'active'),
    'activations_30d', (select count(*) from public.salons sa
                         where sa.activated_at > now() - interval '30 days'),
    -- Churn: a salon whose grace ended - it became suspended - in the last 30 days.
    'churned_30d', (select count(*) from billed
                     where state in ('suspended', 'purge_due')
                       and renews_at + interval '7 days' > now() - interval '30 days'),
    'subscription_revenue_30d_paise', (select coalesce(sum(p.amount_paise), 0)
                                         from public.subscription_payments p
                                        where p.paid_on > current_date - 30),
    'setup_fees_paise', (select coalesce(sum(s.setup_fee_paise), 0) from public.subscriptions s
                          where s.setup_fee_status = 'paid'),
    'sends_30d', coalesce((select jsonb_object_agg(channel, n) from sends), '{}'::jsonb),
    'median_hours_to_first_bind', (
        select round((percentile_cont(0.5) within group (
                 order by extract(epoch from first_at - activated_at) / 3600.0))::numeric, 1)
          from first_bind where first_at is not null),
    'salons_never_bound', (select count(*) from first_bind where first_at is null)
  ) into v_out;

  return v_out;
end;
$$;

create or replace function app_admin.billing_overview(p_actor_admin_id uuid, p_salon_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  return (
    select jsonb_build_object(
      'subscription', jsonb_build_object(
          'plan', s.plan,
          'monthly_price_paise', s.monthly_price_paise,
          'billing_cycle', s.billing_cycle,
          'renewal_paise', app.renewal_paise(p_salon_id),
          'billing_starts_on', s.billing_starts_on,
          'setup_fee_status', s.setup_fee_status,
          'setup_fee_paise', s.setup_fee_paise,
          'setup_fee_reference', s.setup_fee_reference,
          'setup_fee_paid_on', s.setup_fee_paid_on),
      'dates', app.billing_dates(p_salon_id),
      'writable', app.salon_writable(p_salon_id),
      'payments', coalesce((
          select jsonb_agg(jsonb_build_object(
                   'id', p.id, 'amount_paise', p.amount_paise, 'months', p.months,
                   'period_start', p.period_start, 'period_end', p.period_end,
                   'reference', p.reference, 'paid_on', p.paid_on,
                   'recorded_by', a.name, 'reverses_id', p.reverses_id, 'reason', p.reason,
                   'reversed', exists (select 1 from public.subscription_payments r
                                        where r.reverses_id = p.id)) order by p.created_at desc)
            from public.subscription_payments p
            left join public.platform_admins a on a.id = p.recorded_by
           where p.salon_id = p_salon_id), '[]'::jsonb),
      'notices', coalesce((
          select jsonb_agg(jsonb_build_object('kind', n.kind, 'due_at', n.due_at,
                                              'cycle_renews_at', n.cycle_renews_at)
                           order by n.due_at desc)
            from public.billing_notices n where n.salon_id = p_salon_id), '[]'::jsonb),
      'features', (
          select jsonb_object_agg(f, jsonb_build_object(
                   'plan', f = any(app.plan_features(s.plan)),
                   'override', (select ff.enabled from public.feature_flags ff
                                 where ff.salon_id = p_salon_id and ff.flag = f),
                   'effective', app.salon_has_feature(p_salon_id, f)))
            from unnest(app.gated_features()) as f))
      from public.subscriptions s
     where s.salon_id = p_salon_id);
end;
$$;

-- A salon moves between monthly and yearly from its next renewal. Audited.
create or replace function app_admin.set_billing_cycle(
  p_actor_admin_id uuid,
  p_salon_id       uuid,
  p_cycle          text,
  p_reason         text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_before text;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if p_cycle not in ('monthly', 'yearly') then
    raise exception 'app_admin: the billing cycle is monthly or yearly';
  end if;

  select billing_cycle into v_before from public.subscriptions where salon_id = p_salon_id for update;
  if not found then
    raise exception 'app_admin: no subscription for salon %', p_salon_id;
  end if;

  update public.subscriptions set billing_cycle = p_cycle, updated_at = now()
   where salon_id = p_salon_id;

  perform app_admin.audit(
    p_salon_id, p_actor_admin_id, 'subscription.cycle_set', 'subscriptions', p_salon_id::text,
    nullif(btrim(coalesce(p_reason, '')), ''),
    jsonb_build_object('billing_cycle', v_before),
    jsonb_build_object('billing_cycle', p_cycle, 'renewal_paise', app.renewal_paise(p_salon_id)));

  return jsonb_build_object('billing_cycle', p_cycle, 'renewal_paise', app.renewal_paise(p_salon_id));
end;
$$;

-- A reversal takes back the period the payment added - a trial's days and a
-- coupon's bonus days included, not only whole months.
create or replace function app_admin.reverse_subscription_payment(
  p_actor_admin_id uuid,
  p_payment_id     bigint,
  p_reason         text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pay    record;
  v_renews timestamptz;
  v_id     bigint;
  v_span   interval;
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'app_admin: a reversal needs a reason - it is the audit entry';
  end if;

  select * into v_pay from public.subscription_payments where id = p_payment_id;
  if v_pay.id is null then
    raise exception 'app_admin: no such payment';
  end if;
  if v_pay.reverses_id is not null then
    raise exception 'app_admin: a reversal cannot itself be reversed - record the payment again';
  end if;
  if exists (select 1 from public.subscription_payments r where r.reverses_id = v_pay.id) then
    raise exception 'app_admin: that payment has already been reversed';
  end if;

  -- Whole months as months (calendar months differ in length), anything past
  -- them - bonus days, or the whole of a trial - as the time it was.
  v_span := case when v_pay.months > 0
                 then make_interval(months => v_pay.months)
                      + (v_pay.period_end - (v_pay.period_start + make_interval(months => v_pay.months)))
                 else v_pay.period_end - v_pay.period_start end;

  select renews_at into v_renews
    from public.subscriptions where salon_id = v_pay.salon_id for update;

  insert into public.subscription_payments
    (salon_id, amount_paise, months, period_start, period_end, reference, paid_on, recorded_by,
     reverses_id, reason)
  values
    (v_pay.salon_id, -v_pay.amount_paise, -v_pay.months, v_pay.period_start, v_pay.period_end,
     'reversal of ' || v_pay.reference, current_date, p_actor_admin_id, v_pay.id, btrim(p_reason))
  returning id into v_id;

  -- The time the mistaken payment added comes off the paid-until date.
  update public.subscriptions
     set renews_at = renews_at - v_span, updated_at = now()
   where salon_id = v_pay.salon_id;

  perform app.run_billing_lifecycle();

  perform app_admin.audit(
    v_pay.salon_id, p_actor_admin_id, 'subscription.payment_reversed', 'subscription_payments',
    v_id::text, btrim(p_reason), jsonb_build_object('renews_at', v_renews, 'payment_id', v_pay.id),
    jsonb_build_object('renews_at', v_renews - v_span));

  return app.billing_dates(v_pay.salon_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- 12. The console's coupons
-- ---------------------------------------------------------------------------

create or replace function app_admin.coupon_list(p_actor_admin_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', c.id, 'code', c.code, 'kind', c.kind,
             'percent_bp', c.percent_bp, 'amount_off_paise', c.amount_off_paise,
             'trial_days', c.trial_days, 'bonus_days', c.bonus_days,
             'plans', to_jsonb(c.plans), 'cycles', to_jsonb(c.cycles),
             'valid_from', c.valid_from, 'valid_until', c.valid_until,
             'max_redemptions', c.max_redemptions, 'phone_last4', c.phone_last4,
             'note', c.note, 'active', c.active,
             'created_at', c.created_at, 'created_by', a.name,
             'redeemed', (select count(*) from public.coupon_redemptions r
                           where r.coupon_id = c.id and r.status = 'redeemed'),
             'held', (select count(*) from public.coupon_redemptions r
                       where r.coupon_id = c.id and r.status = 'reserved'
                         and r.reserved_at > now() - interval '1 hour'),
             'discount_given_paise', (select coalesce(sum(r.discount_paise), 0)
                                        from public.coupon_redemptions r
                                       where r.coupon_id = c.id and r.status = 'redeemed'),
             'used_by', coalesce((
                select jsonb_agg(jsonb_build_object(
                         'salon', coalesce(s.display_name, ap.data #>> '{salon,display_name}'),
                         'salon_id', ap.provisioned_salon_id,
                         'at', r.redeemed_at, 'amount_paise', r.amount_paise)
                       order by r.redeemed_at desc)
                  from public.coupon_redemptions r
                  join public.salon_applications ap on ap.id = r.application_id
                  left join public.salons s on s.id = ap.provisioned_salon_id
                 where r.coupon_id = c.id and r.status = 'redeemed'), '[]'::jsonb))
           order by c.active desc, c.created_at desc)
      from public.coupons c
      left join public.platform_admins a on a.id = c.created_by),
    '[]'::jsonb);
end;
$$;

create or replace function app_admin.coupon_create(p_actor_admin_id uuid, p jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_code   text := upper(btrim(coalesce(p ->> 'code', '')));
  v_kind   text := p ->> 'kind';
  v_value  numeric := nullif(btrim(coalesce(p ->> 'value', '')), '')::numeric;
  v_phone  text := nullif(regexp_replace(coalesce(p ->> 'phone', ''), '[^0-9]', '', 'g'), '');
  v_plans  text[];
  v_cycles text[];
  v_id     uuid;
begin
  perform app_admin.assert_super_admin(p_actor_admin_id);

  if v_code !~ '^[A-Z0-9][A-Z0-9-]{2,31}$' then
    raise exception 'app_admin: a code is 3 to 32 letters, digits or dashes' using errcode = '22023';
  end if;
  if exists (select 1 from public.coupons where code = v_code) then
    raise exception 'app_admin: the code % already exists', v_code using errcode = '23505';
  end if;
  if v_kind not in ('percent', 'amount', 'trial', 'bonus_days') then
    raise exception 'app_admin: choose what the coupon gives' using errcode = '22023';
  end if;
  if v_value is null or v_value <= 0 or (v_value <> trunc(v_value) and v_kind <> 'percent') then
    raise exception 'app_admin: enter how much the coupon gives' using errcode = '22023';
  end if;
  if v_kind = 'percent' and v_value > 100 then
    raise exception 'app_admin: a percentage is at most 100' using errcode = '22023';
  end if;
  if v_kind = 'amount' and v_value > 1000000 then
    raise exception 'app_admin: an amount off is at most Rs 10,00,000' using errcode = '22023';
  end if;
  if v_kind = 'trial' and v_value > 90 then
    raise exception 'app_admin: a trial is at most 90 days' using errcode = '22023';
  end if;
  if v_kind = 'bonus_days' and v_value > 365 then
    raise exception 'app_admin: bonus days are at most 365' using errcode = '22023';
  end if;
  if nullif(p ->> 'valid_until', '') is not null and nullif(p ->> 'valid_from', '') is not null
     and (p ->> 'valid_until')::timestamptz <= (p ->> 'valid_from')::timestamptz then
    raise exception 'app_admin: the end date must be after the start date' using errcode = '22023';
  end if;
  if nullif(p ->> 'max_redemptions', '') is not null and (p ->> 'max_redemptions')::integer < 1 then
    raise exception 'app_admin: the number of uses is at least 1' using errcode = '22023';
  end if;
  if v_phone is not null then
    v_phone := right(v_phone, 10);
    if v_phone !~ '^[6-9][0-9]{9}$' then
      raise exception 'app_admin: the mobile number must be a 10-digit Indian number' using errcode = '22023';
    end if;
  end if;

  select array_agg(x) filter (where x in ('starter', 'growth', 'pro'))
    into v_plans from jsonb_array_elements_text(coalesce(p -> 'plans', '[]'::jsonb)) x;
  select array_agg(x) filter (where x in ('monthly', 'yearly'))
    into v_cycles from jsonb_array_elements_text(coalesce(p -> 'cycles', '[]'::jsonb)) x;

  insert into public.coupons
    (code, kind, percent_bp, amount_off_paise, trial_days, bonus_days, plans, cycles,
     valid_from, valid_until, max_redemptions, phone_hash, phone_last4, note, created_by)
  values
    (v_code, v_kind,
     case when v_kind = 'percent' then round(v_value * 100)::integer end,
     case when v_kind = 'amount' then (v_value * 100)::bigint end,
     case when v_kind = 'trial' then v_value::integer end,
     case when v_kind = 'bonus_days' then v_value::integer end,
     -- All three plans, or both cycles, is the same as no limit.
     case when cardinality(v_plans) between 1 and 2 then v_plans end,
     case when cardinality(v_cycles) = 1 then v_cycles end,
     nullif(p ->> 'valid_from', '')::timestamptz,
     nullif(p ->> 'valid_until', '')::timestamptz,
     nullif(p ->> 'max_redemptions', '')::integer,
     case when v_phone is not null then app.phone_hash(v_phone) end,
     right(v_phone, 4),
     nullif(left(btrim(coalesce(p ->> 'note', '')), 300), ''),
     p_actor_admin_id)
  returning id into v_id;

  perform app_admin.audit(
    null, p_actor_admin_id, 'coupon.created', 'coupons', v_id::text, null, null,
    (select to_jsonb(c) - 'phone_hash' from public.coupons c where c.id = v_id));

  return jsonb_build_object('ok', true, 'id', v_id, 'code', v_code);
end;
$$;

create or replace function app_admin.coupon_set_active(
  p_actor_admin_id uuid,
  p_coupon_id      uuid,
  p_active         boolean,
  p_reason         text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_before boolean;
begin
  perform app_admin.assert_super_admin(p_actor_admin_id);

  select active into v_before from public.coupons where id = p_coupon_id for update;
  if not found then
    raise exception 'app_admin: no such coupon';
  end if;

  update public.coupons set active = p_active, updated_at = now() where id = p_coupon_id;

  perform app_admin.audit(
    null, p_actor_admin_id, case when p_active then 'coupon.switched_on' else 'coupon.switched_off' end,
    'coupons', p_coupon_id::text, nullif(btrim(coalesce(p_reason, '')), ''),
    jsonb_build_object('active', v_before), jsonb_build_object('active', p_active));

  return jsonb_build_object('ok', true, 'active', p_active);
end;
$$;

select app_admin.close_privileges();
