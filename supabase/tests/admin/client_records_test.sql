-- RELEASE GATE: client records - Crayora's ERP and the owner's CRM (0131-0134)
--
-- Never skipped, never deleted, never narrowed to pass.
--
--   * a renewal payment link credits EXACTLY what was paid, once, and never
--     changes the salon's status (RULES 6.3)
--   * Crayora's Razorpay events are filed once, and replayed only if they failed
--   * a salon's bank account is masked everywhere; the full number is a super
--     admin's audited act; the website cannot change it once the salon is live
--   * Crayora's invoice is one series, with GST split by place of supply
--   * the owner's CRM is owner-and-manager only, and consent decides who may be
--     messaged - the catalogue says what is promotional, never the caller
--   * an owner's own message words keep the white-label rules
--   * erasure takes the notes and the email address with the identity
--   * a customer with an email gets their receipt by email

select plan(52);

insert into auth.users (id) values
  ('c1c1c1c1-aaaa-4000-8000-00000000000a'),   -- super admin
  ('c1c1c1c1-aaaa-4000-8000-00000000000b'),   -- ordinary operator
  ('c1c1c1c1-aaaa-4000-8000-0000000000a1'),   -- owner
  ('c1c1c1c1-aaaa-4000-8000-0000000000a2'),   -- manager
  ('c1c1c1c1-aaaa-4000-8000-0000000000a3'),   -- stylist
  ('c1c1c1c1-aaaa-4000-8000-0000000000c1'),   -- customer Asha
  ('c1c1c1c1-aaaa-4000-8000-0000000000c2');   -- customer Bhanu

insert into public.platform_admins (id, email, name, is_super, active) values
  ('c1c1c1c1-aaaa-4000-8000-00000000000a', 'erp-super@crayora.test', 'ERP Super', true, true),
  ('c1c1c1c1-aaaa-4000-8000-00000000000b', 'erp-op@crayora.test', 'ERP Op', false, true);

insert into public.salons (id, legal_name, display_name, join_code, status, timezone,
                           activated_by, activated_at, wallet_rule)
values
  ('c1c1c1c1-0000-4000-8000-000000000001', 'Client Salon Ltd', 'Client Salon', 'CRAY-CXRQ22',
   'active', 'Asia/Kolkata', 'c1c1c1c1-aaaa-4000-8000-00000000000a', now(),
   '{"topup_paise": 50000, "bonus_paise": 5000, "min_topup_paise": 10000}'::jsonb),
  ('c1c1c1c1-0000-4000-8000-000000000002', 'Other Client Ltd', 'Other Client', 'CRAY-CXRQ33',
   'active', 'Asia/Kolkata', 'c1c1c1c1-aaaa-4000-8000-00000000000a', now(), default);

insert into public.subscriptions (salon_id, plan, status, setup_fee_status, renews_at, monthly_price_paise)
values ('c1c1c1c1-0000-4000-8000-000000000001', 'growth', 'active', 'waived',
        '2027-01-10 00:00:00+05:30', 899900),
       ('c1c1c1c1-0000-4000-8000-000000000002', 'growth', 'active', 'waived',
        '2027-01-10 00:00:00+05:30', 899900)
on conflict (salon_id) do update set plan = excluded.plan, renews_at = excluded.renews_at,
                                     monthly_price_paise = excluded.monthly_price_paise;

insert into public.users (id, salon_id, role, name, phone, phone_hash, active, auth_user_id, email)
values
  ('c1c1c1c1-2222-4000-8000-0000000000a1', 'c1c1c1c1-0000-4000-8000-000000000001', 'owner',
   'Owner', '+919744400021', app.phone_hash('9744400021'), true, 'c1c1c1c1-aaaa-4000-8000-0000000000a1',
   'owner@client.test'),
  ('c1c1c1c1-2222-4000-8000-0000000000a2', 'c1c1c1c1-0000-4000-8000-000000000001', 'manager',
   'Manager', '+919744400022', app.phone_hash('9744400022'), true, 'c1c1c1c1-aaaa-4000-8000-0000000000a2', null),
  ('c1c1c1c1-2222-4000-8000-0000000000a3', 'c1c1c1c1-0000-4000-8000-000000000001', 'staff',
   'Stylist', '+919744400023', app.phone_hash('9744400023'), true, 'c1c1c1c1-aaaa-4000-8000-0000000000a3', null);

insert into public.customers (id, salon_id, auth_user_id, name, phone, phone_hash)
values
  ('c1c1c1c1-1111-4000-8000-00000000000a', 'c1c1c1c1-0000-4000-8000-000000000001',
   'c1c1c1c1-aaaa-4000-8000-0000000000c1', 'Asha Rao', '9744400011', app.phone_hash('9744400011')),
  ('c1c1c1c1-1111-4000-8000-00000000000b', 'c1c1c1c1-0000-4000-8000-000000000001',
   'c1c1c1c1-aaaa-4000-8000-0000000000c2', 'Bhanu', '9744400012', app.phone_hash('9744400012'));

-- Asha: offers yes. Bhanu: service messages only.
insert into public.consents (salon_id, customer_id, purpose, granted, source) values
  ('c1c1c1c1-0000-4000-8000-000000000001', 'c1c1c1c1-1111-4000-8000-00000000000a', 'promotional', true, 'app'),
  ('c1c1c1c1-0000-4000-8000-000000000001', 'c1c1c1c1-1111-4000-8000-00000000000a', 'service_communication', true, 'app'),
  ('c1c1c1c1-0000-4000-8000-000000000001', 'c1c1c1c1-1111-4000-8000-00000000000b', 'service_communication', true, 'app');

create temp table t (k text primary key, v text);
grant all on t to public;

create or replace function pg_temp.as_user(p_auth text, p_role text)
returns void language sql as $$
  select set_config('request.jwt.claims',
    format('{"sub":"%s","role":"authenticated","app_role":"%s","salon_id":"c1c1c1c1-0000-4000-8000-000000000001"}',
           p_auth, p_role), true);
$$;

-- ---------------------------------------------------------------------------
-- Renewal by payment link: exactly what was paid, once
-- ---------------------------------------------------------------------------

insert into t values ('link',
  app_admin.payment_link_prepare('c1c1c1c1-aaaa-4000-8000-00000000000b',
    'c1c1c1c1-0000-4000-8000-000000000001', 899900, 1, 'January renewal') ->> 'link_row_id');

select lives_ok(
  $q$select app_admin.payment_link_created('c1c1c1c1-aaaa-4000-8000-00000000000b',
       (select v::uuid from t where k = 'link'), 'plink_GateTest01', 'https://rzp.io/i/gate',
       now() + interval '7 days', null)$q$,
  'an operator records the link Razorpay made');

select is(
  (select count(*)::int from public.platform_emails
    where kind = 'owner_payment_link' and to_email = 'owner@client.test'
      and salon_id = 'c1c1c1c1-0000-4000-8000-000000000001'),
  1,
  'and the owner is emailed the link');

select is(public.crayora_link_paid('plink_GateTest01', 'pay_GateShort1', 100) ->> 'reason',
  'amount_short',
  'a payment SHORT of the link''s amount extends nothing');

select is(
  (select renews_at from public.subscriptions where salon_id = 'c1c1c1c1-0000-4000-8000-000000000001'),
  '2027-01-10 00:00:00+05:30'::timestamptz,
  'and the renewal date did not move');

select is((public.crayora_link_paid('plink_GateTest01', 'pay_GateFull1', 899900) ->> 'ok')::boolean, true,
  'the full amount is accepted');

select is(
  (select renews_at from public.subscriptions where salon_id = 'c1c1c1c1-0000-4000-8000-000000000001'),
  '2027-02-10 00:00:00+05:30'::timestamptz,
  'and the period runs on a month from where the last one ended - not from today');

select is(
  (select status::text from public.salons where id = 'c1c1c1c1-0000-4000-8000-000000000001'),
  'active',
  'a payment never changes the salon''s status (RULES 6.3)');

select is((public.crayora_link_paid('plink_GateTest01', 'pay_GateFull1', 899900) ->> 'already')::boolean, true,
  'Razorpay retrying the same webhook is a no-op');

select is(public.crayora_link_paid('plink_GateTest01', 'pay_GateOther', 899900) ->> 'reason',
  'duplicate_payment',
  'a SECOND payment on a paid link is refused, not credited');

select is(
  (select count(*)::int from public.subscription_payments
    where salon_id = 'c1c1c1c1-0000-4000-8000-000000000001' and source = 'razorpay'),
  1,
  'exactly one payment was recorded');

select is(public.crayora_link_paid('plink_NoSuchLink', 'pay_GateFull2', 899900) ->> 'reason',
  'unknown_link',
  'a link that is not ours credits nothing');

-- ---------------------------------------------------------------------------
-- Crayora's invoice: one series, GST by place of supply
-- ---------------------------------------------------------------------------

set constraints all immediate;
set constraints all deferred;

select matches(
  (select i.number from public.crayora_invoices i
     join public.subscription_payments p on p.id = i.subscription_payment_id
    where p.reference = 'razorpay:pay_GateFull1'),
  '^CRY/[0-9]{4}/[0-9]{5}$',
  'the payment got Crayora''s invoice, numbered in Crayora''s series');

select is(
  (select count(*)::int from public.platform_emails
    where kind = 'owner_invoice' and to_email = 'owner@client.test'),
  1,
  'and the owner is emailed it');

select is(
  (select count(*)::int from public.platform_emails where kind = 'admin_payment_received'
      and salon_id = 'c1c1c1c1-0000-4000-8000-000000000001' and to_email = 'erp-op@crayora.test'),
  1,
  'and Crayora is told a renewal came in - once, to each operator');

select app_admin.set_platform_setting('c1c1c1c1-aaaa-4000-8000-00000000000a', 'crayora_gstin', '21AAAAA0000A1Z5');
select app_admin.set_platform_setting('c1c1c1c1-aaaa-4000-8000-00000000000a', 'crayora_state_code', '21');

select throws_ok(
  $q$select app_admin.set_platform_setting('c1c1c1c1-aaaa-4000-8000-00000000000b', 'crayora_gstin', '21AAAAA0000A1Z5')$q$,
  null, null,
  'only a super admin sets what Crayora''s invoices say');

-- A buyer in Odisha (21): CGST + SGST.
update public.salons set gst_number = '21ABCDE1234F1Z5' where id = 'c1c1c1c1-0000-4000-8000-000000000001';
insert into public.subscription_payments
  (salon_id, amount_paise, months, period_start, period_end, reference, paid_on, recorded_by, source)
values ('c1c1c1c1-0000-4000-8000-000000000001', 118000, 1, now(), now() + interval '1 month',
        'gate-intra', current_date, 'c1c1c1c1-aaaa-4000-8000-00000000000a', 'offline');
-- A buyer in Maharashtra (27): IGST.
update public.salons set gst_number = '27ABCDE1234F1Z5' where id = 'c1c1c1c1-0000-4000-8000-000000000002';
insert into public.subscription_payments
  (salon_id, amount_paise, months, period_start, period_end, reference, paid_on, recorded_by, source)
values ('c1c1c1c1-0000-4000-8000-000000000002', 118000, 1, now(), now() + interval '1 month',
        'gate-inter', current_date, 'c1c1c1c1-aaaa-4000-8000-00000000000a', 'offline');
set constraints all immediate;
set constraints all deferred;

select is(
  (select array[i.taxable_paise, i.cgst_paise, i.sgst_paise, i.igst_paise] from public.crayora_invoices i
     join public.subscription_payments p on p.id = i.subscription_payment_id where p.reference = 'gate-intra'),
  array[100000, 9000, 9000, 0]::bigint[],
  'within the state: ₹1,180 is ₹1,000 + 9% CGST + 9% SGST');

select is(
  (select array[i.taxable_paise, i.cgst_paise, i.sgst_paise, i.igst_paise] from public.crayora_invoices i
     join public.subscription_payments p on p.id = i.subscription_payment_id where p.reference = 'gate-inter'),
  array[100000, 0, 0, 18000]::bigint[],
  'across states: 18% IGST');

select is(
  (select count(distinct number)::int from public.crayora_invoices
    where salon_id in ('c1c1c1c1-0000-4000-8000-000000000001', 'c1c1c1c1-0000-4000-8000-000000000002')),
  (select count(*)::int from public.crayora_invoices
    where salon_id in ('c1c1c1c1-0000-4000-8000-000000000001', 'c1c1c1c1-0000-4000-8000-000000000002')),
  'two salons never share an invoice number');

select throws_ok(
  $q$update public.crayora_invoices set total_paise = 1
      where salon_id = 'c1c1c1c1-0000-4000-8000-000000000001'$q$,
  null, null,
  'an issued invoice is never edited');

-- ---------------------------------------------------------------------------
-- Razorpay events: filed once
-- ---------------------------------------------------------------------------

insert into t values ('evt',
  public.crayora_rzp_record('evt_gate_1',
    '{"event":"payment.failed","payload":{"payment_link":{"entity":{"id":"plink_GateTest01"}},
      "payment":{"entity":{"id":"pay_GateFail","amount":899900,"status":"failed"}}}}'::jsonb)::text);

select is(((select v::jsonb from t where k = 'evt') ->> 'fresh')::boolean, true,
  'a new event is handled');
select is((select v::jsonb from t where k = 'evt') ->> 'salon_id', 'c1c1c1c1-0000-4000-8000-000000000001',
  'and filed under the client whose link it was');

select public.crayora_rzp_outcome(((select v::jsonb from t where k = 'evt') ->> 'id')::bigint, 'error:timeout');
select is((public.crayora_rzp_record('evt_gate_1', '{"event":"payment.failed"}'::jsonb) ->> 'fresh')::boolean,
  true,
  'one that FAILED to be handled is handled again when Razorpay retries');

select public.crayora_rzp_outcome(((select v::jsonb from t where k = 'evt') ->> 'id')::bigint, 'notified');
select is((public.crayora_rzp_record('evt_gate_1', '{"event":"payment.failed"}'::jsonb) ->> 'fresh')::boolean,
  false,
  'one that was handled is not handled twice');

-- ---------------------------------------------------------------------------
-- The salon's bank account
-- ---------------------------------------------------------------------------

insert into t values ('bank',
  app_admin.set_bank_account('c1c1c1c1-aaaa-4000-8000-00000000000b', 'c1c1c1c1-0000-4000-8000-000000000001',
    'Client Salon Ltd', '123456789012', 'hdfc0001234', 'current', 'HDFC Bank', 'Bhubaneswar',
    'from the cancelled cheque')::text);

select is(
  (select v::jsonb from t where k = 'bank') -> 'bank' ->> 'last4', '9012',
  'the console is given the last four digits');
select is(
  strpos((select v from t where k = 'bank'), '123456789012'), 0,
  'and never the whole number');

select throws_ok(
  $q$select app_admin.reveal_bank_account('c1c1c1c1-aaaa-4000-8000-00000000000b',
       'c1c1c1c1-0000-4000-8000-000000000001', 'checking')$q$,
  null, null,
  'an ordinary operator cannot see the full number');

select is(
  app_admin.reveal_bank_account('c1c1c1c1-aaaa-4000-8000-00000000000a',
    'c1c1c1c1-0000-4000-8000-000000000001', 'owner asked on the phone'),
  '123456789012',
  'a super admin can, with a reason');

select is(
  (select count(*)::int from public.audit_log
    where action = 'bank.number_revealed' and salon_id = 'c1c1c1c1-0000-4000-8000-000000000001'),
  1,
  'and that it was seen is in the audit log');

select app_admin.verify_bank_manually('c1c1c1c1-aaaa-4000-8000-00000000000b',
  'c1c1c1c1-0000-4000-8000-000000000001', 'cancelled cheque matches');
select app_admin.set_bank_account('c1c1c1c1-aaaa-4000-8000-00000000000b', 'c1c1c1c1-0000-4000-8000-000000000001',
  'Client Salon Ltd', '999988887777', 'HDFC0001234', 'current', 'HDFC Bank', 'Bhubaneswar', 'new account');
select is(
  (select status from public.salon_bank_accounts where salon_id = 'c1c1c1c1-0000-4000-8000-000000000001'),
  'unverified',
  'changing the number undoes the verification');

-- The website: an applicant's own account, locked once the salon is live.
insert into t values ('ch',
  public.signup_otp_record('9820044444', 'tf-session-erp-gate')::text);
select public.signup_otp_attempt((select v::uuid from t where k = 'ch'));
insert into t values ('app',
  public.signup_otp_complete((select v::uuid from t where k = 'ch'), '9820044444',
                             extensions.digest('erp-browser', 'sha256')) ->> 'application_id');

select is(
  (public.signup_bank_save((select v::uuid from t where k = 'app'), extensions.digest('erp-browser', 'sha256'),
     'Applicant', '111122223333', 'SBIN0000001', 'savings', 'SBI', 'Cuttack') ->> 'ok')::boolean,
  true,
  'an applicant saves their bank account');

select is(
  public.signup_bank_save((select v::uuid from t where k = 'app'), extensions.digest('erp-browser', 'sha256'),
     'Applicant', '12', 'SBIN0000001', 'savings', 'SBI', 'Cuttack') ->> 'reason',
  'bad_account',
  'a number that is not an account number is refused');

update public.salon_applications set provisioned_salon_id = 'c1c1c1c1-0000-4000-8000-000000000002'
 where id = (select v::uuid from t where k = 'app');

select is(
  public.signup_bank_save((select v::uuid from t where k = 'app'), extensions.digest('erp-browser', 'sha256'),
     'Someone Else', '444455556666', 'SBIN0000001', 'savings', 'SBI', 'Cuttack') ->> 'reason',
  'locked',
  'once the salon is live, the website cannot change where its money goes');

-- ---------------------------------------------------------------------------
-- The owner's CRM
-- ---------------------------------------------------------------------------

-- 0136: a second, still-open link, for the panel's "renewal due" reminder.
insert into t values ('link2',
  app_admin.payment_link_prepare('c1c1c1c1-aaaa-4000-8000-00000000000b',
    'c1c1c1c1-0000-4000-8000-000000000001', 899900, 1, 'February renewal') ->> 'link_row_id');
select app_admin.payment_link_created('c1c1c1c1-aaaa-4000-8000-00000000000b',
  (select v::uuid from t where k = 'link2'), 'plink_GateTest02', 'https://rzp.io/i/open',
  now() + interval '7 days', null);

set local role authenticated;
select pg_temp.as_user('c1c1c1c1-aaaa-4000-8000-0000000000a3', 'staff');
select ok(not (public.my_salon_billing() ? 'pay_url'),
  'a stylist does not see what the salon pays, nor its payment link (0136)');
select throws_ok(
  $q$select public.add_customer_note('c1c1c1c1-1111-4000-8000-00000000000a', 'likes it short', null)$q$,
  '42501', null,
  'a stylist cannot write notes on customers');

select pg_temp.as_user('c1c1c1c1-aaaa-4000-8000-0000000000a2', 'manager');
select is(
  (public.add_customer_note('c1c1c1c1-1111-4000-8000-00000000000a', 'likes it short', current_date + 3) ->> 'ok')::boolean,
  true,
  'a manager can');

select is(
  public.log_customer_message('c1c1c1c1-1111-4000-8000-00000000000b', 'birthday_offer', true) ->> 'reason',
  'no_consent',
  'an offer to a customer who did not agree to offers is refused');

select is(
  public.log_customer_message('c1c1c1c1-1111-4000-8000-00000000000b', 'birthday_offer', false) ->> 'reason',
  'no_consent',
  'and calling it "not promotional" does not get it through - the catalogue decides');

select is(
  (public.log_customer_message('c1c1c1c1-1111-4000-8000-00000000000b', 'wa_thank_you', false) ->> 'ok')::boolean,
  true,
  'a thank-you to a customer who agreed to service messages is fine');

select is(
  (public.customer_message('c1c1c1c1-1111-4000-8000-00000000000a', 'wa_wallet_balance', 'en') ->> 'allowed')::boolean,
  true,
  'the panel is told which messages a customer may get');

-- ---------------------------------------------------------------------------
-- The owner's own words
-- ---------------------------------------------------------------------------

select throws_ok(
  $q$select public.set_message_template('birthday_offer', 'en', '{{salon}} wishes you')$q$,
  '42501', null,
  'a manager cannot reword the salon''s messages');

select pg_temp.as_user('c1c1c1c1-aaaa-4000-8000-0000000000a1', 'owner');
select is(public.my_salon_billing() ->> 'pay_url', 'https://rzp.io/i/open',
  'the owner''s panel gets the open renewal link, so its reminder can be paid in one tap (0136)');
select is(public.set_message_template('birthday_offer', 'en',
  '🎂 {{name}}, see you at {{salon}}! Details at www.example.com') ->> 'reason',
  'no_links', 'no links - a push that opens a URL is how a stolen login phishes customers');
select is(public.set_message_template('birthday_offer', 'en', '🎂 Happy birthday {{name}}!') ->> 'reason',
  'needs_salon', 'every message names the salon');
select is(public.set_message_template('birthday_offer', 'en', '🎂 {{salon}} wishes you, {{balance}}') ->> 'reason',
  'unknown_placeholder', 'only the values that message is given');
select is(public.set_message_template('birthday_offer', 'en', '🎂 {{salon}} on Cray Salon wishes you') ->> 'reason',
  'no_product_name', 'never the product''s name - the app is the salon''s');
select is(public.set_message_template('birthday_offer', 'en', '🎂 {{salon}} wishes you [[ {{gift}}') ->> 'reason',
  'bad_optional_part', 'an optional part must be closed');
select is((public.set_message_template('birthday_offer', 'en',
  '🎂 Happy birthday {{name}}, from all of us at {{salon}}![[ Your gift: {{gift}}]]') ->> 'ok')::boolean,
  true, 'the owner''s own words are saved');

reset role;

select is(
  app.render_template('c1c1c1c1-0000-4000-8000-000000000001', 'birthday_offer', 'en', 'push',
    '{"customer_id":"c1c1c1c1-1111-4000-8000-00000000000a","gift":"a free head massage"}'::jsonb),
  '🎂 Happy birthday Asha, from all of us at Client Salon! Your gift: a free head massage',
  'and used for that salon''s customers');

select is(
  app.render_template('c1c1c1c1-0000-4000-8000-000000000002', 'birthday_offer', 'en', 'push',
    '{"gift":"a free head massage"}'::jsonb),
  '🎂 Happy birthday, there! 🎉 Other Client has a free head massage waiting for you this month 🎁',
  'another salon still gets the default');

-- ---------------------------------------------------------------------------
-- Documents by email, and erasure
-- ---------------------------------------------------------------------------

set local role authenticated;
select pg_temp.as_user('c1c1c1c1-aaaa-4000-8000-0000000000a1', 'owner');
select is(public.set_customer_email('c1c1c1c1-1111-4000-8000-00000000000a', 'not-an-email') ->> 'reason',
  'bad_email', 'a malformed address is refused');
select public.set_customer_email('c1c1c1c1-1111-4000-8000-00000000000a', 'Asha@Example.test');
reset role;

insert into public.payments (id, salon_id, customer_id, method, amount_paise, status, captured_at)
values ('c1c1c1c1-7777-4000-8000-000000000001', 'c1c1c1c1-0000-4000-8000-000000000001',
        'c1c1c1c1-1111-4000-8000-00000000000a', 'upi', 50000, 'captured', now());
select app.wallet_credit_from_payment('c1c1c1c1-7777-4000-8000-000000000001');
set constraints all immediate;
set constraints all deferred;

select is(
  (select count(*)::int from public.platform_emails
    where kind = 'customer_receipt' and to_email = 'asha@example.test'),
  1,
  'a top-up is followed by its RECEIPT, by email, to the address the customer gave');

update public.customers set anonymised_at = now() where id = 'c1c1c1c1-1111-4000-8000-00000000000a';

select is(
  (select count(*)::int from public.customer_notes where customer_id = 'c1c1c1c1-1111-4000-8000-00000000000a')
  + (select count(*)::int from public.customers
      where id = 'c1c1c1c1-1111-4000-8000-00000000000a' and email is not null)
  + (select count(*)::int from public.platform_emails where to_email = 'asha@example.test'),
  0,
  'erasure takes the notes, the address, and every email waiting to go to it');

select * from finish();
