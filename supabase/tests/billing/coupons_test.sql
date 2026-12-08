-- RELEASE GATE: yearly billing and coupon codes (0138, ADR-45)
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- The website's checkout now takes a billing cycle and a code typed by the
-- owner. Each is a way to pay less, so each door is asserted:
--
--   * the yearly price is 10% off twelve months, computed on the server;
--   * a code is priced on the server, and an order must match that price;
--   * a code's limits hold: dates, plans, cycle, one owner's number, the
--     number of uses (a one-time code is used ONCE), once per number;
--   * nothing is ever free outright: the floor is Re 1, a real payment, so a
--     salon is still created only by a payment Razorpay confirmed (RULES 6.1);
--   * a trial is its days, a bonus is added days, and a reversal takes back
--     exactly the time the payment added;
--   * only a super-admin creates or switches off a code, and it is audited;
--   * none of it reachable by anon or authenticated.

select plan(64);

insert into auth.users (id) values
  ('33333333-aaaa-4000-8000-000000000001'),
  ('33333333-aaaa-4000-8000-000000000002');
insert into public.platform_admins (id, email, name, is_super, active) values
  ('33333333-aaaa-4000-8000-000000000001', 'coupon-super@crayora.test', 'Coupon Super', true, true),
  ('33333333-aaaa-4000-8000-000000000002', 'coupon-op@crayora.test', 'Coupon Operator', false, true);

create temp table t (k text primary key, v text);

create function pg_temp.v(p_k text) returns text language sql as $$ select v from t where k = p_k $$;
create function pg_temp.u(p_k text) returns uuid language sql as $$ select v::uuid from t where k = p_k $$;
create function pg_temp.tok(p_k text) returns bytea language sql as $$ select extensions.digest('coupon-' || p_k, 'sha256') $$;

-- A complete application, as the form leaves it.
create function pg_temp.app(p_k text, p_phone text, p_plan text) returns uuid language sql as $$
  insert into public.salon_applications (token_hash, phone_hash, owner_phone, plan, plan_chosen_at, data)
  values (pg_temp.tok(p_k), app.phone_hash(p_phone), p_phone, p_plan, now(),
    jsonb_build_object(
      'owner',   jsonb_build_object('name', 'Owner ' || p_k, 'email', p_k || '@example.in'),
      'salon',   jsonb_build_object('display_name', 'Coupon Salon ' || p_k, 'legal_name', 'Coupon Salon ' || p_k || ' LLP',
                                    'phone', p_phone, 'gst_number', '',
                                    'address', jsonb_build_object('line1', '1 Test Road', 'city', 'Cuttack',
                                                                  'state', 'Odisha', 'pincode', '753001')),
      'hours',   '[{"day": 1, "open": true, "starts": "10:00", "ends": "20:00"}]'::jsonb,
      'services','[{"name": "Haircut", "category": "Hair", "price_rupees": "300", "duration_minutes": "30"}]'::jsonb,
      'stylists','["Ravi"]'::jsonb,
      'privacy', jsonb_build_object('name', 'Owner ' || p_k, 'email', p_k || '@example.in'),
      'languages','["en"]'::jsonb,
      'brand',   '{"colour": "#4B44F5"}'::jsonb,
      'consent', '{"terms": true, "dpa": true}'::jsonb))
  returning id
$$;

create function pg_temp.co(p jsonb) returns uuid language sql as $$
  select (app_admin.coupon_create('33333333-aaaa-4000-8000-000000000001', p) ->> 'id')::uuid
$$;

-- ---------------------------------------------------------------------------
-- The price list
-- ---------------------------------------------------------------------------

select is(
  (select string_agg((x ->> 'code') || '=' || (x ->> 'yearly_price_paise'), ',')
     from jsonb_array_elements(public.plan_catalogue()) x),
  'starter=5398900,growth=9718900,pro=10798900',
  'a year is twelve months at 10% off, to the rupee: 53,989 / 97,189 / 1,07,989'
);

select is(
  (select bool_and(c.relrowsecurity and c.relforcerowsecurity)
     from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relname in ('coupons', 'coupon_redemptions')),
  true,
  'the coupon tables have RLS enabled AND forced'
);

select is(
  has_table_privilege('anon', 'public.coupons', 'SELECT')
    or has_table_privilege('authenticated', 'public.coupons', 'SELECT')
    or has_table_privilege('authenticated', 'public.coupon_redemptions', 'SELECT')
    or has_table_privilege('authenticated', 'public.coupons', 'INSERT'),
  false,
  'no tenant role can read or write a coupon'
);

select is(
  (select count(*)::int
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where (n.nspname, p.proname) in (('app', 'signup_quote'), ('app', 'cycle_price_paise'),
                                     ('app', 'renewal_paise'), ('app_admin', 'coupon_list'),
                                     ('app_admin', 'coupon_create'), ('app_admin', 'coupon_set_active'),
                                     ('app_admin', 'set_billing_cycle'))
      and (has_function_privilege('anon', p.oid, 'EXECUTE')
        or has_function_privilege('authenticated', p.oid, 'EXECUTE'))),
  0,
  'no pricing or coupon function is callable by anon or authenticated'
);

-- ---------------------------------------------------------------------------
-- Creating codes: a super-admin, audited
-- ---------------------------------------------------------------------------

select throws_ok(
  $q$select app_admin.coupon_create('33333333-aaaa-4000-8000-000000000002',
       '{"code":"OPCODE","kind":"percent","value":"10"}')$q$,
  null, null,
  'an operator who is not a super-admin cannot create a coupon'
);

insert into t values ('half', pg_temp.co('{"code":"half-once","kind":"percent","value":"50","max_redemptions":"1"}')::text);

select is((select code from public.coupons where id = pg_temp.u('half')), 'HALF-ONCE',
  'a super-admin creates a code, kept in capitals');

select is(
  (select count(*)::int from public.audit_log
    where action = 'coupon.created' and entity_id = pg_temp.v('half')
      and actor_user_id = '33333333-aaaa-4000-8000-000000000001'),
  1,
  'creating a code is audited'
);

select throws_ok(
  $q$select pg_temp.co('{"code":"HALF-ONCE","kind":"percent","value":"20"}')$q$,
  '23505', null,
  'a code cannot be created twice'
);

select throws_ok(
  $q$select pg_temp.co('{"code":"NOTHING","kind":"percent","value":""}')$q$,
  '22023', null,
  'a code that gives nothing is refused'
);

select throws_ok(
  $q$select pg_temp.co('{"code":"TOOMUCH","kind":"percent","value":"150"}')$q$,
  '22023', null,
  'a percentage over 100 is refused'
);

insert into t values
  ('trial',  pg_temp.co('{"code":"TRIAL14","kind":"trial","value":"14"}')::text),
  ('free',   pg_temp.co('{"code":"FREE100","kind":"percent","value":"100"}')::text),
  ('bonus',  pg_temp.co('{"code":"YEARBONUS","kind":"bonus_days","value":"30","cycles":["yearly"]}')::text),
  ('mine',   pg_temp.co('{"code":"ONLY-B","kind":"amount","value":"1000","phone":"+91 98200 22222"}')::text),
  ('old',    pg_temp.co(jsonb_build_object('code', 'OLDCODE', 'kind', 'percent', 'value', '10',
                                           'valid_until', (now() - interval '1 day')::text))::text),
  ('later',  pg_temp.co(jsonb_build_object('code', 'LATER', 'kind', 'percent', 'value', '10',
                                           'valid_from', (now() + interval '1 day')::text))::text),
  ('starter',pg_temp.co('{"code":"STARTER10","kind":"percent","value":"10","plans":["starter"]}')::text),
  ('solo',   pg_temp.co('{"code":"SOLO","kind":"percent","value":"20","max_redemptions":"1"}')::text);

select is((select phone_last4 from public.coupons where id = pg_temp.u('mine')), '2222',
  'a code for one owner keeps only the last four digits to show, and the hash');

-- ---------------------------------------------------------------------------
-- The quote: monthly, yearly, and each limit of a code
-- ---------------------------------------------------------------------------

insert into t values ('a', pg_temp.app('a', '9820011111', 'pro')::text);
insert into t values ('b', pg_temp.app('b', '9820022222', 'starter')::text);
insert into t values ('c', pg_temp.app('c', '9820033333', 'growth')::text);

select is((public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a')) ->> 'amount_paise')::bigint, 999900::bigint,
  'with no choice, the first payment is one month at the monthly price');

select is((public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'yearly') ->> 'amount_paise')::bigint, 10798900::bigint,
  'yearly, it is the year''s price');

select is((public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'yearly') ->> 'full_price_paise')::bigint, 11998800::bigint,
  'and the page is told what twelve months would cost, to show the saving');

select is(public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'weekly') ->> 'reason', 'bad_cycle',
  'there is no other cycle');

select is(public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'yearly', 'NOPE-123') ->> 'coupon_error', 'not_found',
  'an unknown code is refused');

select is(public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'yearly', 'OLDCODE') ->> 'coupon_error', 'expired',
  'a code past its end date is refused');

select is(public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'yearly', 'LATER') ->> 'coupon_error', 'not_started',
  'a code before its start date is refused');

select is(public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'yearly', 'STARTER10') ->> 'coupon_error', 'wrong_plan',
  'a code for other plans is refused');

select is(public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'monthly', 'YEARBONUS') ->> 'coupon_error', 'wrong_cycle',
  'a yearly-only code is refused on a monthly plan');

select is(public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'yearly', 'ONLY-B') ->> 'coupon_error', 'not_for_you',
  'a code made for one owner''s number is refused to every other number');

insert into t values ('qa', public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a'), 'yearly', ' half-once ')::text);

select is(((select v::jsonb from t where k = 'qa') ->> 'amount_paise')::bigint, 5399400::bigint,
  'a 50% code on a year: half the year''s price, rounded to the rupee');

select is((select v::jsonb from t where k = 'qa') -> 'coupon' ? 'id', false,
  'the page is told what the code gives, never the coupon''s id');

-- ---------------------------------------------------------------------------
-- The order: at the quoted price, and the code held
-- ---------------------------------------------------------------------------

select throws_ok(
  $q$select public.signup_order_recorded(pg_temp.u('a'), pg_temp.tok('a'), 'order_cp_a', 10798900, 'yearly', 'HALF-ONCE')$q$,
  '22023', null,
  'an order at any price but the quoted one is refused'
);

select throws_ok(
  $q$select public.signup_order_recorded(pg_temp.u('a'), pg_temp.tok('a'), 'order_cp_a', 5399400, 'monthly', 'HALF-ONCE')$q$,
  '22023', null,
  'nor the yearly discount on a monthly order'
);

select is(
  public.signup_order_recorded(pg_temp.u('a'), pg_temp.tok('a'), 'order_cp_a', 5399400, 'yearly', 'HALF-ONCE') ->> 'ok',
  'true',
  'an order at the quoted price is recorded'
);

select is(
  (select status from public.coupon_redemptions where application_id = pg_temp.u('a')),
  'reserved',
  'and the code is held for it'
);

select is(public.signup_checkout(pg_temp.u('b'), pg_temp.tok('b'), 'monthly', 'HALF-ONCE') ->> 'coupon_error', 'used_up',
  'a one-time code held by one order cannot be used by another');

select is(public.signup_checkout(pg_temp.u('a'), pg_temp.tok('a')) ->> 'existing_order_id', 'order_cp_a',
  '"I''ve paid, check again" finds the order as it was made');

-- ---------------------------------------------------------------------------
-- Paid: a yearly salon, the code used
-- ---------------------------------------------------------------------------

select is(
  public.signup_payment_confirmed(pg_temp.u('a'), 'order_cp_a', 'pay_cp_a', 10798900) ->> 'reason',
  'amount_mismatch',
  'a payment of any other amount does not count'
);

insert into t values ('pa', public.signup_payment_confirmed(pg_temp.u('a'), 'order_cp_a', 'pay_cp_a', 5399400)::text);
insert into t values ('sa', (select provisioned_salon_id::text from public.salon_applications where id = pg_temp.u('a')));

select is((select v::jsonb ->> 'status' from t where k = 'pa'), 'provisioned',
  'the discounted payment creates the salon');

select is((select status from public.salons where id = pg_temp.u('sa'))::text, 'setup',
  'in setup - a code never switches a salon on');

select is((select status from public.coupon_redemptions where application_id = pg_temp.u('a')), 'redeemed',
  'the code is used');

select is((select billing_cycle from public.subscriptions where salon_id = pg_temp.u('sa')), 'yearly',
  'the salon bills yearly');

select is((select renews_at::date from public.subscriptions where salon_id = pg_temp.u('sa')),
  (now() + interval '12 months')::date,
  'paid for twelve months');

select is((select months || ':' || amount_paise from public.subscription_payments where salon_id = pg_temp.u('sa')),
  '12:5399400',
  'the payment is recorded as twelve months, at what was paid');

-- The invoice is written by a deferred trigger, at commit; flush it here.
set constraints all immediate;
set constraints all deferred;

select ok(
  (select description from public.crayora_invoices where salon_id = pg_temp.u('sa'))
    like '%12 months (yearly)%coupon HALF-ONCE',
  'the invoice says a year, and names the code'
);

select is(
  (select after_state ->> 'coupon' from public.audit_log
    where salon_id = pg_temp.u('sa') and action = 'salon.self_signup_provisioned'),
  'HALF-ONCE',
  'the salon''s creation is audited with its code'
);

select is(
  (select params ->> 'cycle' from public.platform_emails
    where application_id = pg_temp.u('a') and kind = 'admin_review' limit 1),
  'yearly',
  'Crayora''s review email says it was bought yearly'
);

select is(app.renewal_paise(pg_temp.u('sa')), 10798900::bigint,
  'it renews at the yearly price - a code is for the first payment only');

select is(public.signup_checkout(pg_temp.u('b'), pg_temp.tok('b'), 'monthly', 'HALF-ONCE') ->> 'coupon_error', 'used_up',
  'once paid, a one-time code is used for good');

-- ---------------------------------------------------------------------------
-- A hold lapses; a change of mind lets the code go
-- ---------------------------------------------------------------------------

insert into t values ('qc', public.signup_checkout(pg_temp.u('c'), pg_temp.tok('c'), 'monthly', 'SOLO')::text);

select is(
  public.signup_order_recorded(pg_temp.u('c'), pg_temp.tok('c'), 'order_cp_c',
    ((select v::jsonb from t where k = 'qc') ->> 'amount_paise')::bigint, 'monthly', 'SOLO') ->> 'ok',
  'true',
  'another owner orders with a one-time code'
);

select is(public.signup_checkout(pg_temp.u('b'), pg_temp.tok('b'), 'monthly', 'SOLO') ->> 'coupon_error', 'used_up',
  'while that order is open, the code is held');

update public.coupon_redemptions set reserved_at = now() - interval '2 hours'
 where application_id = pg_temp.u('c');

select is(public.signup_checkout(pg_temp.u('b'), pg_temp.tok('b'), 'monthly', 'SOLO') ->> 'ok', 'true',
  'an hour later, an unpaid hold no longer blocks anyone');

select is(
  public.signup_order_recorded(pg_temp.u('c'), pg_temp.tok('c'), 'order_cp_c2', 899900, 'monthly', null) ->> 'ok',
  'true',
  'the owner orders again without the code'
);

select is((select status from public.coupon_redemptions where application_id = pg_temp.u('c')), 'released',
  'and the code they held is let go');

-- ---------------------------------------------------------------------------
-- The Re 1 floor, a trial, one owner's code
-- ---------------------------------------------------------------------------

select is((public.signup_checkout(pg_temp.u('b'), pg_temp.tok('b'), 'monthly', 'ONLY-B') ->> 'amount_paise')::bigint,
  399900::bigint,
  'a code made for this owner''s number works for them: Rs 1,000 off');

select is((public.signup_checkout(pg_temp.u('b'), pg_temp.tok('b'), 'yearly', 'FREE100') ->> 'amount_paise')::bigint,
  100::bigint,
  'a 100% code still costs Re 1 - nothing creates a salon without a payment');

insert into t values ('qb', public.signup_checkout(pg_temp.u('b'), pg_temp.tok('b'), 'monthly', 'TRIAL14')::text);

select is(((select v::jsonb from t where k = 'qb') ->> 'amount_paise') || ':' || ((select v::jsonb from t where k = 'qb') ->> 'trial_days'),
  '100:14',
  'a trial code: Re 1, for fourteen days');

-- At the quoted amount, not a literal: the negative control that removes the
-- floor must see the assertions above go red, not this script abort.
create function pg_temp.try_order(p_k text, p_order text, p_amount bigint, p_cycle text, p_code text)
returns jsonb language plpgsql as $$
begin
  return public.signup_order_recorded(pg_temp.u(p_k), pg_temp.tok(p_k), p_order, p_amount, p_cycle, p_code);
exception when others then
  return jsonb_build_object('ok', false, 'error', sqlstate);
end
$$;

select is(pg_temp.try_order('b', 'order_cp_b',
    ((select v::jsonb from t where k = 'qb') ->> 'amount_paise')::bigint, 'monthly', 'TRIAL14') ->> 'ok',
  'true', 'the Re 1 order is recorded');

insert into t values ('pb', public.signup_payment_confirmed(pg_temp.u('b'), 'order_cp_b', 'pay_cp_b',
  ((select v::jsonb from t where k = 'qb') ->> 'amount_paise')::bigint)::text);
insert into t values ('sb', (select provisioned_salon_id::text from public.salon_applications where id = pg_temp.u('b')));

select is((select renews_at::date from public.subscriptions where salon_id = pg_temp.u('sb')),
  (now() + interval '14 days')::date,
  'the trial salon is paid for its fourteen days, not a month');

select is((select months || ':' || amount_paise from public.subscription_payments where salon_id = pg_temp.u('sb')),
  '0:100',
  'recorded as Re 1 for no whole month');

-- The invoice is written by a deferred trigger, at commit; flush it here.
set constraints all immediate;
set constraints all deferred;

select ok((select description from public.crayora_invoices where salon_id = pg_temp.u('sb')) like '%14-day trial%',
  'the invoice says it was a trial');

-- The same number, a new application: a code is used once per number.
-- (Only once B's salon exists does its number free up for a new application.)
insert into t values ('d', case when pg_temp.u('sb') is not null
                                then pg_temp.app('d', '9820022222', 'starter')::text end);

select is(public.signup_checkout(pg_temp.u('d'), pg_temp.tok('d'), 'monthly', 'TRIAL14') ->> 'coupon_error', 'already_used',
  'a number that used a code cannot use it again');

select throws_ok(
  $q$insert into public.coupon_redemptions
       (coupon_id, application_id, phone_hash, status, plan, billing_cycle, list_price_paise, discount_paise, amount_paise)
     values (pg_temp.u('trial'), pg_temp.u('d'), app.phone_hash('9820022222'), 'reserved', 'starter', 'monthly', 499900, 499800, 100)$q$,
  '23505', null,
  'and the table itself refuses a second use by one number'
);

-- ---------------------------------------------------------------------------
-- Switching a code off; guessing
-- ---------------------------------------------------------------------------

select is(app_admin.coupon_set_active('33333333-aaaa-4000-8000-000000000001', pg_temp.u('solo'), false, 'campaign over') ->> 'ok',
  'true', 'a super-admin switches a code off');

select is(public.signup_checkout(pg_temp.u('d'), pg_temp.tok('d'), 'monthly', 'SOLO') ->> 'coupon_error', 'not_found',
  'a switched-off code no longer works');

select is(
  (select count(*)::int from public.audit_log where action = 'coupon.switched_off' and entity_id = pg_temp.v('solo')),
  1,
  'switching it off is audited'
);

select throws_ok(
  $q$select app_admin.coupon_set_active('33333333-aaaa-4000-8000-000000000002', pg_temp.u('free'), false, null)$q$,
  null, null,
  'an operator who is not a super-admin cannot switch codes'
);

do $$
begin
  for g in 1..10 loop
    perform public.signup_checkout(pg_temp.u('c'), pg_temp.tok('c'), 'monthly', 'GUESS-' || g);
  end loop;
end
$$;

select is(public.signup_checkout(pg_temp.u('c'), pg_temp.tok('c'), 'monthly', 'TRIAL14') ->> 'coupon_error', 'too_many',
  'ten wrong codes in an hour, and the application may try no more');

-- ---------------------------------------------------------------------------
-- The console: cycle, reversal, the list
-- ---------------------------------------------------------------------------

select is(
  (app_admin.set_billing_cycle('33333333-aaaa-4000-8000-000000000002', pg_temp.u('sa'), 'monthly', 'owner asked')
     ->> 'renewal_paise')::bigint,
  999900::bigint,
  'a salon moves to monthly from its next renewal'
);

select is(
  (select count(*)::int from public.audit_log where action = 'subscription.cycle_set' and salon_id = pg_temp.u('sa')),
  1,
  'and the move is audited'
);

do $$
begin
  if exists (select 1 from public.subscription_payments where salon_id = pg_temp.u('sb')) then
    perform app_admin.reverse_subscription_payment('33333333-aaaa-4000-8000-000000000001',
      (select id from public.subscription_payments where salon_id = pg_temp.u('sb')), 'trial given in error');
  end if;
end
$$;

select ok(
  (select abs(extract(epoch from renews_at - now())) < 120 from public.subscriptions where salon_id = pg_temp.u('sb')),
  'reversing the trial''s payment takes back exactly its fourteen days'
);

select is(
  (select (c ->> 'redeemed') || ':' || (c ->> 'discount_given_paise')
     from jsonb_array_elements(app_admin.coupon_list('33333333-aaaa-4000-8000-000000000002')) c
    where c ->> 'code' = 'HALF-ONCE'),
  '1:5399500',
  'the console lists each code''s uses and the discount given'
);

select * from finish();
