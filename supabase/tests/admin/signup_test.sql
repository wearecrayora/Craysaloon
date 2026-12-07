-- RELEASE GATE: salon self-signup (0123, ADR-43)
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- A public page creates salons now, so this walks one owner through it and
-- asserts each door that must stay shut:
--
--   * no application for a number that was not verified;
--   * no payment for an incomplete application, and never at a browser's price;
--   * no salon without a payment Razorpay confirmed, for this order and amount;
--   * the salon is created in SETUP - payment never switches it on (RULES 6.3);
--   * one phone, one salon;
--   * none of it reachable by anon or authenticated.
--
-- 0124 (ADR-44) adds the account around it, and these doors:
--
--   * the salon's Razorpay keys may come from the applicant ONLY until the
--     salon is live - then only Crayora changes them (RULES 8.12);
--   * nothing returns a key secret;
--   * a returning owner gets their own application back, and nobody else's;
--   * an operator's number opens no application - it is sent to the console;
--   * at most one reminder per step, never after "stop", and a token that is
--     logged out or expired opens nothing.

select plan(65);

-- An operator to receive Crayora's emails, and to log in by phone.
insert into auth.users (id) values ('22222222-aaaa-4000-8000-000000000001');
insert into public.platform_admins (id, email, name, is_super, active)
values ('22222222-aaaa-4000-8000-000000000001', 'gate-op@crayora.test', 'Gate Operator', false, true);

-- ---------------------------------------------------------------------------
-- The price list
-- ---------------------------------------------------------------------------

select is(
  (select string_agg(code || '=' || monthly_price_paise, ',' order by sort) from public.plans),
  'starter=499900,growth=899900,pro=999900',
  'three plans: Starter 4,999, Growth 8,999, Pro 9,999 a month - no setup fee'
);

select is(
  (select count(*)::int
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and (p.proname like 'signup\_%' or p.proname like 'mail\_%' or p.proname = 'plan_catalogue')
      and (has_function_privilege('anon', p.oid, 'EXECUTE')
        or has_function_privilege('authenticated', p.oid, 'EXECUTE'))),
  0,
  'no signup function is callable by anon or authenticated - only by the Edge Function'
);

select is(
  (select bool_and(c.relrowsecurity and c.relforcerowsecurity)
     from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname in ('plans', 'salon_applications', 'signup_otp_challenges')),
  true,
  'the signup tables have RLS enabled AND forced'
);

select is(
  has_table_privilege('anon', 'public.salon_applications', 'SELECT')
    or has_table_privilege('authenticated', 'public.salon_applications', 'SELECT'),
  false,
  'no tenant role can read an application'
);

-- ---------------------------------------------------------------------------
-- Verifying the phone
-- ---------------------------------------------------------------------------

select is(
  public.signup_otp_begin('12345', 'gate-caller') ->> 'reason',
  'invalid_phone',
  'a malformed number is refused before any SMS'
);

select is(
  public.signup_otp_begin('+91 98200 11111', 'gate-caller') ->> 'mobile',
  '9820011111',
  'a valid number may be sent a code, as 10 digits'
);

create temp table t (k text primary key, v text);
insert into t values ('ch1',
  public.signup_otp_record('9820011111', 'tf-session-gate-1')::text);

select is(
  public.signup_otp_attempt((select v::uuid from t where k = 'ch1')) ->> 'verification_id',
  'tf-session-gate-1',
  'an attempt is counted and returns 2Factor''s session id to check against'
);

select is(
  public.signup_otp_complete((select v::uuid from t where k = 'ch1'), '9820099999',
                             extensions.digest('browser-a', 'sha256')) ->> 'reason',
  'expired',
  'a code verified for one number cannot open an application for another'
);

insert into t values ('app',
  public.signup_otp_complete((select v::uuid from t where k = 'ch1'), '9820011111',
                             extensions.digest('browser-a', 'sha256')) ->> 'application_id');

select isnt((select v from t where k = 'app'), null, 'the verified number opens an application');

select is(
  (select owner_name is null from public.salon_applications where id = (select v::uuid from t where k = 'app')),
  true,
  'logging in with only a number makes an account that still needs a name and city'
);

select is(
  public.signup_profile((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'Asha Rao', 'Bhubaneswar') ->> 'ok',
  'true',
  'the name and city are recorded after the OTP'
);

select is(
  (select count(*)::int from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app')
      and kind = 'admin_new_lead' and to_email = 'gate-op@crayora.test'),
  1,
  'Crayora is emailed about the new account, once'
);

select is(app.signup_stage((select v::uuid from t where k = 'app')), 'account',
  'an account that has not chosen a plan is at stage "account"');

select is(
  public.signup_load((select v::uuid from t where k = 'app'),
                     extensions.digest('someone-else', 'sha256')) ->> 'reason',
  'not_found',
  'without the browser''s token, the application cannot be read'
);

-- ---------------------------------------------------------------------------
-- The form, and checkout
-- ---------------------------------------------------------------------------

select ok(
  jsonb_array_length(public.signup_save((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'pro',
    '{"owner":{"name":"Asha"}}'::jsonb) -> 'missing') > 5,
  'an incomplete form saves, and says what is missing'
);

select is(app.signup_stage((select v::uuid from t where k = 'app')), 'plan',
  'saving with a plan marks the plan chosen - an abandoned cart from here on');

select is(
  public.signup_checkout((select v::uuid from t where k = 'app'),
                         extensions.digest('browser-a', 'sha256')) ->> 'reason',
  'incomplete',
  'an incomplete application cannot reach payment - checked on the server'
);

select is(
  public.signup_save((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'pro',
    '{
      "owner":   {"name": "Asha Rao", "email": "asha@example.in"},
      "salon":   {"display_name": "Glow Studio", "legal_name": "Glow Studio LLP",
                  "phone": "9820011111", "gst_number": "",
                  "address": {"line1": "12 MG Road", "city": "Bhubaneswar",
                              "state": "Odisha", "pincode": "751001"}},
      "hours":   [{"day": 1, "open": true, "starts": "10:00", "ends": "20:00"},
                  {"day": 2, "open": true, "starts": "10:00", "ends": "20:00"},
                  {"day": 0, "open": false, "starts": "10:00", "ends": "14:00"}],
      "services":[{"name": "Haircut", "category": "Hair", "price_rupees": "300", "duration_minutes": "30"},
                  {"name": "Facial", "category": "Skin", "price_rupees": "900", "duration_minutes": "60",
                   "repeat_days": "30"}],
      "stylists":["Ravi", "Meena"],
      "privacy": {"name": "Asha Rao", "email": "asha@example.in"},
      "languages": ["en", "hi"],
      "brand":   {"colour": "#4B44F5"},
      "consent": {"terms": true, "dpa": true}
    }'::jsonb) -> 'missing',
  '[]'::jsonb,
  'a complete form has nothing missing'
);

-- ---------------------------------------------------------------------------
-- The salon's own Razorpay keys, before it exists (RULES 8.12, amended)
-- ---------------------------------------------------------------------------

select is(
  public.signup_gateway_save((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'payu', 'payu_key',
    '{"key_secret":"gatesekret-key-1","webhook_secret":"gatesekret-hook-1"}') ->> 'reason',
  'unsupported',
  'PayU and PhonePe are not taken yet'
);

select is(
  public.signup_gateway_save((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'razorpay', 'not-a-key',
    '{"key_secret":"gatesekret-key-1","webhook_secret":"gatesekret-hook-1"}') ->> 'reason',
  'invalid',
  'a key id that is not Razorpay''s shape is refused'
);

select is(
  public.signup_gateway_save((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'razorpay', 'rzp_test_' || 'GateKey12345',
    '{"key_secret":"gatesekret-key-1","webhook_secret":"gatesekret-hook-1"}') ->> 'mode',
  'test',
  'Razorpay keys are accepted before the salon exists, and their mode is read from the key id'
);

select is(
  public.signup_load((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'))::text like '%gatesekret%',
  false,
  'the dashboard''s read never carries a secret back'
);

select is(
  public.signup_load((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256')) #>> '{gateway,added}',
  'true',
  'only that keys are in, the public key id and the last four'
);

select is(
  (public.signup_checkout((select v::uuid from t where k = 'app'),
                          extensions.digest('browser-a', 'sha256')) ->> 'amount_paise')::bigint,
  999900::bigint,
  'the amount comes from the price list, not the browser'
);

select throws_ok(
  $q$select public.signup_order_recorded((select v::uuid from t where k = 'app'),
       extensions.digest('browser-a', 'sha256'), 'order_gate_1', 100)$q$,
  '22023', null,
  'an order for any other amount is refused'
);

select is(
  public.signup_order_recorded((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'order_gate_1', 999900) ->> 'ok',
  'true',
  'an order for the plan''s price is recorded'
);

-- ---------------------------------------------------------------------------
-- No salon without a confirmed payment
-- ---------------------------------------------------------------------------

select throws_ok(
  $q$select app.provision_application((select v::uuid from t where k = 'app'))$q$,
  'P0001', null,
  'an unpaid application cannot be provisioned'
);

select is(
  to_regprocedure('public.signup_provision(uuid)'),
  null,
  'and no provisioning function sits in public, one grant from callable'
);

select is(
  public.signup_payment_confirmed((select v::uuid from t where k = 'app'),
    'order_someone_else', 'pay_gate_1', 999900) ->> 'reason',
  'order_mismatch',
  'a payment for a different order does not count'
);

select is(
  public.signup_payment_confirmed((select v::uuid from t where k = 'app'),
    'order_gate_1', 'pay_gate_1', 100) ->> 'reason',
  'amount_mismatch',
  'nor a payment of a different amount'
);

insert into t values ('confirmed',
  public.signup_payment_confirmed((select v::uuid from t where k = 'app'),
    'order_gate_1', 'pay_gate_1', 999900)::text);

select is(
  (select v::jsonb ->> 'status' from t where k = 'confirmed'),
  'provisioned',
  'the confirmed payment is recorded and the salon created, in one call'
);

select is(
  public.signup_save((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'starter', '{}'::jsonb) ->> 'reason',
  'locked',
  'once paid, the form is what was bought - it cannot be edited or downgraded'
);

-- ---------------------------------------------------------------------------
-- The salon
-- ---------------------------------------------------------------------------

insert into t values ('code', (select v::jsonb ->> 'join_code' from t where k = 'confirmed'));
insert into t values ('salon',
  (select provisioned_salon_id::text from public.salon_applications
    where id = (select v::uuid from t where k = 'app')));

select matches((select v from t where k = 'code'), '^CRAY-[A-HJ-NP-Z2-9]{6}$',
  'the salon is created, with a join code');

select is(
  (select status::text from public.salons where id = (select v::uuid from t where k = 'salon')),
  'setup',
  'in SETUP - paying never switches a salon on (RULES 6.3)'
);

select is(
  public.resolve_join_code((select v from t where k = 'code')),
  null,
  'so its code is dark until Crayora activates it'
);

select is(
  (select role::text || ':' || phone from public.users
    where salon_id = (select v::uuid from t where k = 'salon')),
  'owner:9820011111',
  'the verified number is the owner''s login'
);

select is(
  (select count(*)::int from public.services
    where salon_id = (select v::uuid from t where k = 'salon')),
  2,
  'the services from the form are on the menu'
);

select is(
  (select count(*)::int from public.staff_schedules
    where salon_id = (select v::uuid from t where k = 'salon')),
  4,
  'each stylist works the open days, so the salon is bookable when switched on'
);

select is(
  (select source || ':' || coalesce(recorded_by::text, 'nobody') || ':' || reference
     from public.subscription_payments
    where salon_id = (select v::uuid from t where k = 'salon')),
  'razorpay:nobody:razorpay:pay_gate_1',
  'the first month is on the books as a Razorpay payment'
);

select is(
  app.first_payment_made((select v::uuid from t where k = 'salon')),
  true,
  'which is the commitment activation needs'
);

select is(
  (select actor_kind from public.audit_log
    where salon_id = (select v::uuid from t where k = 'salon')
      and action = 'salon.self_signup_provisioned'),
  'self_signup',
  'audited in the same transaction (RULES 6.5)'
);

select is(
  (select public_key_id || ':' || (vault_secret_id is not null)::text || ':' || status::text
     from public.salon_integrations
    where salon_id = (select v::uuid from t where k = 'salon') and provider = 'razorpay'),
  'rzp_test_' || 'GateKey12345:true:untested',
  'the applicant''s keys move to the salon, untested until Crayora tests them'
);

select is(
  (select gateway_vault_id from public.salon_applications where id = (select v::uuid from t where k = 'app')),
  null,
  'and leave the application, so one secret has one owner'
);

select is(
  (select s.webhook_token = a.webhook_token
     from public.salons s join public.salon_applications a on a.provisioned_salon_id = s.id
    where a.id = (select v::uuid from t where k = 'app')),
  true,
  'the webhook path shown before payment is the salon''s'
);

select is(
  (select count(*)::int from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app')
      and kind = 'admin_review' and to_email = 'gate-op@crayora.test'),
  1,
  'Crayora is emailed to review the paid salon'
);

select is(
  (select to_email from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app') and kind = 'owner_received'),
  'asha@example.in',
  'and the owner that it was received'
);

select is(
  public.signup_gateway_save((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'razorpay', 'rzp_live_' || 'GateKey12345',
    '{"key_secret":"gatesekret-key-2","webhook_secret":"gatesekret-hook-2"}') ->> 'mode',
  'live',
  'while the salon is in setup, the applicant can still correct its keys'
);

update public.salons
   set status = 'active', activated_by = '22222222-aaaa-4000-8000-000000000001', activated_at = now()
 where id = (select v::uuid from t where k = 'salon');

select is(
  (select to_email from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app') and kind = 'owner_live'),
  'asha@example.in',
  'the owner is emailed the moment Crayora switches the salon on'
);

select is(
  public.signup_gateway_save((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256'), 'razorpay', 'rzp_live_' || 'Attacker1234',
    '{"key_secret":"gatesekret-key-3","webhook_secret":"gatesekret-hook-3"}') ->> 'reason',
  'locked',
  'once live, the website cannot change the salon''s keys - only Crayora can (RULES 8.12)'
);

select is(
  public.signup_payment_confirmed((select v::uuid from t where k = 'app'),
    'order_gate_1', 'pay_gate_2', 999900) ->> 'reason',
  'duplicate_payment',
  'a second payment for a paid application is refused, for a person to refund'
);

-- ---------------------------------------------------------------------------
-- One phone, one salon
-- ---------------------------------------------------------------------------

insert into t values ('ch2',
  public.signup_otp_record('9820011111', 'tf-session-gate-2')::text);

select is(
  public.signup_otp_complete((select v::uuid from t where k = 'ch2'), '9820011111',
                             extensions.digest('browser-b', 'sha256'))
    ->> 'application_id',
  (select v from t where k = 'app'),
  'the owner logging in again gets THEIR application back - never a second salon'
);

select is(
  public.signup_load((select v::uuid from t where k = 'app'),
    extensions.digest('browser-a', 'sha256')) ->> 'reason',
  'not_found',
  'and the browser that logged in before is shut out'
);

insert into public.users (id, salon_id, role, name, phone, phone_hash, active)
values (extensions.gen_random_uuid(), (select v::uuid from t where k = 'salon'), 'staff', 'Ravi', '9820022222',
        app.phone_hash('9820022222'), true);
insert into t values ('ch3',
  public.signup_otp_record('9820022222', 'tf-session-gate-3')::text);

select is(
  public.signup_otp_complete((select v::uuid from t where k = 'ch3'), '9820022222',
                             extensions.digest('browser-c', 'sha256'), 'Ravi', 'Puri') ->> 'reason',
  'already_owner',
  'a number that is already a login elsewhere cannot start a salon'
);

-- ---------------------------------------------------------------------------
-- Crayora's own number: sent to the console, given nothing here
-- ---------------------------------------------------------------------------

select throws_ok(
  $q$select app_admin.set_operator_phone('22222222-aaaa-4000-8000-000000000001', '9820022222')$q$,
  '22023', null,
  'an operator cannot take a number that is a salon login'
);

select app_admin.set_operator_phone('22222222-aaaa-4000-8000-000000000001', '9820033333');
insert into t values ('ch4',
  public.signup_otp_record('9820033333', 'tf-session-gate-4')::text);

select is(
  public.signup_otp_complete((select v::uuid from t where k = 'ch4'), '9820033333',
                             extensions.digest('browser-d', 'sha256'), 'Op', 'Delhi') ->> 'admin',
  'true',
  'an operator''s number is recognised after the OTP'
);

select is(
  (select count(*)::int from public.salon_applications where phone_hash = app.phone_hash('9820033333')),
  0,
  'and opens no application: the console keeps its own login'
);

-- ---------------------------------------------------------------------------
-- An abandoned application: reminders, at most one per step, and "stop"
-- ---------------------------------------------------------------------------

insert into t values ('ch5',
  public.signup_otp_record('9820044444', 'tf-session-gate-5')::text);
insert into t values ('app2',
  public.signup_otp_complete((select v::uuid from t where k = 'ch5'), '9820044444',
    extensions.digest('browser-e', 'sha256'), 'Meena Das', 'Cuttack') ->> 'application_id');

select is(
  public.signup_save((select v::uuid from t where k = 'app2'),
    extensions.digest('browser-e', 'sha256'), 'growth',
    '{"owner":{"name":"Meena Das","email":"meena@example.in"}}'::jsonb) ->> 'ok',
  'true',
  'a second owner chooses a plan and gives an email'
);

update public.salon_applications set last_active_at = now() - interval '2 hours'
 where id = (select v::uuid from t where k = 'app2');
select app.signup_enqueue_reminders();

select is(
  (select count(*)::int from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app2') and kind = 'owner_reminder'),
  1,
  'two hours later, the first reminder is queued'
);

select app.signup_enqueue_reminders();

select is(
  (select count(*)::int from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app2') and kind = 'owner_reminder'),
  1,
  'and the next tick does not send another'
);

-- Each call is its own statement: a subquery in the same one would read the
-- snapshot from before the call.
select public.signup_unsubscribe(unsubscribe_token)
  from public.salon_applications where id = (select v::uuid from t where k = 'app2');

select is(
  (select emails_off_at is not null from public.salon_applications
    where id = (select v::uuid from t where k = 'app2'))::text
    || ':' || (select status from public.platform_emails
                where application_id = (select v::uuid from t where k = 'app2')
                  and kind = 'owner_reminder'),
  'true:skipped',
  'one click stops the reminders, including one already queued'
);

select public.mail_claim(100);

select is(
  (select status from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app') and kind = 'owner_live'),
  'sending',
  'the mailer leases what is due'
);

select public.mail_done(
  (select id from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app') and kind = 'owner_live'), true);

select is(
  (select status from public.platform_emails
    where application_id = (select v::uuid from t where k = 'app') and kind = 'owner_live'),
  'sent',
  'and marks it sent when the mail server took it'
);

-- ---------------------------------------------------------------------------
-- Tokens end
-- ---------------------------------------------------------------------------

select public.signup_logout((select v::uuid from t where k = 'app2'),
                            extensions.digest('browser-e', 'sha256'));

select is(
  public.signup_load((select v::uuid from t where k = 'app2'),
    extensions.digest('browser-e', 'sha256')) ->> 'reason',
  'not_found',
  'after logging out, the token opens nothing'
);

update public.salon_applications set token_expires_at = now() - interval '1 second'
 where id = (select v::uuid from t where k = 'app');

select is(
  public.signup_load((select v::uuid from t where k = 'app'),
    extensions.digest('browser-b', 'sha256')) ->> 'reason',
  'not_found',
  'and an expired token opens nothing either'
);

select throws_ok(
  $q$insert into public.subscription_payments
       (salon_id, amount_paise, months, period_start, period_end, reference, paid_on, source)
     values ((select v::uuid from t where k = 'salon'), 100, 1, now(), now() + interval '1 month',
             'cash', current_date, 'offline')$q$,
  '23514', null,
  'an offline payment still needs the operator who recorded it'
);

select * from finish();
