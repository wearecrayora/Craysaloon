-- RELEASE GATE: an unfinished application does not live for ever (0137)
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- The website keeps an owner's application as an account. For that data
-- Crayora is the Data Fiduciary, and DPDP s.8(7) and s.12 say it goes when its
-- purpose has gone or the owner asks. This walks the doors:
--
--   * the owner deletes their own unfinished application, and with it every
--     place that names them: the row, the Razorpay key in Vault, the bank
--     account, Crayora's emails, the codes in flight;
--   * nobody else can - a wrong or logged-out token deletes nothing;
--   * a PAID application is never erased, by the owner or by the schedule:
--     that is a customer behind an invoice, and leaving is offboarding;
--   * the schedule erases an unpaid one after 90 quiet days, and not before.

select plan(18);

create temp table t (k text primary key, v text);

-- ---------------------------------------------------------------------------
-- An owner fills in an application: account, form, Razorpay key, bank, emails
-- ---------------------------------------------------------------------------

insert into t values ('ch_a', public.signup_otp_record('9830011111', 'tf-ret-a')::text);
select public.signup_otp_attempt((select v::uuid from t where k = 'ch_a'));
insert into t values ('app_a',
  public.signup_otp_complete((select v::uuid from t where k = 'ch_a'), '9830011111',
                             extensions.digest('ret-browser-a', 'sha256')) ->> 'application_id');

select public.signup_profile((select v::uuid from t where k = 'app_a'),
  extensions.digest('ret-browser-a', 'sha256'), 'Ritu Das', 'Cuttack');
select public.signup_save((select v::uuid from t where k = 'app_a'),
  extensions.digest('ret-browser-a', 'sha256'), 'growth',
  '{"owner":{"name":"Ritu Das","email":"ritu@example.in"}}'::jsonb);
select public.signup_gateway_save((select v::uuid from t where k = 'app_a'),
  extensions.digest('ret-browser-a', 'sha256'), 'razorpay', 'rzp_test_' || 'RetKey123456',
  '{"key_secret":"retsekret-key-1","webhook_secret":"retsekret-hook-1"}');
select public.signup_bank_save((select v::uuid from t where k = 'app_a'),
  extensions.digest('ret-browser-a', 'sha256'),
  'Ritu Das', '444455556666', 'SBIN0000001', 'savings', 'SBI', 'Cuttack');
select app.mail_enqueue('owner_reminder', 'ritu@example.in', '{}'::jsonb,
  (select v::uuid from t where k = 'app_a'), 'gate-retention-a-1');
-- A second code asked for the same number, still in flight.
select public.signup_otp_record('9830011111', 'tf-ret-a2');

insert into t values ('vault_a',
  (select gateway_vault_id::text from public.salon_applications where id = (select v::uuid from t where k = 'app_a')));

select ok(
  (select v from t where k = 'vault_a') is not null
  and exists (select 1 from public.salon_bank_accounts where application_id = (select v::uuid from t where k = 'app_a'))
  and exists (select 1 from public.platform_emails where application_id = (select v::uuid from t where k = 'app_a')),
  'setup: the application holds a Razorpay key, a bank account and an email'
);

-- ---------------------------------------------------------------------------
-- Nobody but the owner's browser
-- ---------------------------------------------------------------------------

select is(
  public.signup_delete((select v::uuid from t where k = 'app_a'),
                       extensions.digest('someone-else', 'sha256')) ->> 'reason',
  'not_found',
  'a wrong token deletes nothing'
);

select public.signup_logout((select v::uuid from t where k = 'app_a'),
                            extensions.digest('ret-browser-a', 'sha256'));

select is(
  public.signup_delete((select v::uuid from t where k = 'app_a'),
                       extensions.digest('ret-browser-a', 'sha256')) ->> 'reason',
  'not_found',
  'a logged-out token deletes nothing'
);

select ok(
  exists (select 1 from public.salon_applications where id = (select v::uuid from t where k = 'app_a')),
  'and the application is still there'
);

-- The owner logs in again, from the same browser.
insert into t values ('ch_a3', public.signup_otp_record('9830011111', 'tf-ret-a3')::text);
select public.signup_otp_attempt((select v::uuid from t where k = 'ch_a3'));
select public.signup_otp_complete((select v::uuid from t where k = 'ch_a3'), '9830011111',
                                  extensions.digest('ret-browser-a', 'sha256'));

-- ---------------------------------------------------------------------------
-- The owner deletes it, and everything that names them goes
-- ---------------------------------------------------------------------------

select is(
  (public.signup_delete((select v::uuid from t where k = 'app_a'),
                        extensions.digest('ret-browser-a', 'sha256')) ->> 'ok')::boolean,
  true,
  'the owner deletes their own unfinished application'
);

select ok(
  not exists (select 1 from public.salon_applications where id = (select v::uuid from t where k = 'app_a')),
  'the application row is gone'
);

select ok(
  not exists (select 1 from vault.secrets where id = (select v::uuid from t where k = 'vault_a')),
  'the Razorpay key entered on the website is gone from Vault'
);

select ok(
  not exists (select 1 from public.salon_bank_accounts where holder_name = 'Ritu Das' and account_number = '444455556666'),
  'the bank account is gone - not left behind naming nobody'
);

select ok(
  not exists (select 1 from public.platform_emails where dedupe_key = 'gate-retention-a-1'),
  'Crayora''s emails about it are gone'
);

select ok(
  not exists (select 1 from public.signup_otp_challenges where phone_hash = app.phone_hash('9830011111')),
  'no code for the number is left in flight'
);

-- ---------------------------------------------------------------------------
-- A paid application is never erased
-- ---------------------------------------------------------------------------

insert into t values ('ch_b', public.signup_otp_record('9830022222', 'tf-ret-b')::text);
select public.signup_otp_attempt((select v::uuid from t where k = 'ch_b'));
insert into t values ('app_b',
  public.signup_otp_complete((select v::uuid from t where k = 'ch_b'), '9830022222',
                             extensions.digest('ret-browser-b', 'sha256')) ->> 'application_id');
update public.salon_applications
   set status = 'paid', amount_paise = 899900, razorpay_payment_id = 'pay_gate_retention_b',
       paid_at = now()
 where id = (select v::uuid from t where k = 'app_b');

select is(
  public.signup_delete((select v::uuid from t where k = 'app_b'),
                       extensions.digest('ret-browser-b', 'sha256')) ->> 'reason',
  'paid',
  'a paid application is never erased by its owner - that is offboarding'
);

select is(
  app.application_erase((select v::uuid from t where k = 'app_b')),
  false,
  'and the erase itself refuses it, whoever calls'
);

-- ---------------------------------------------------------------------------
-- The schedule: 90 quiet days, and not one before
-- ---------------------------------------------------------------------------

insert into t values ('ch_c', public.signup_otp_record('9830033333', 'tf-ret-c')::text);
select public.signup_otp_attempt((select v::uuid from t where k = 'ch_c'));
insert into t values ('app_c',
  public.signup_otp_complete((select v::uuid from t where k = 'ch_c'), '9830033333',
                             extensions.digest('ret-browser-c', 'sha256')) ->> 'application_id');

insert into t values ('ch_d', public.signup_otp_record('9830044444', 'tf-ret-d')::text);
select public.signup_otp_attempt((select v::uuid from t where k = 'ch_d'));
insert into t values ('app_d',
  public.signup_otp_complete((select v::uuid from t where k = 'ch_d'), '9830044444',
                             extensions.digest('ret-browser-d', 'sha256')) ->> 'application_id');

update public.salon_applications set last_active_at = now() - interval '91 days'
 where id in ((select v::uuid from t where k = 'app_c'), (select v::uuid from t where k = 'app_b'));
update public.salon_applications set last_active_at = now() - interval '89 days'
 where id = (select v::uuid from t where k = 'app_d');
-- An old code nobody used.
insert into public.signup_otp_challenges (phone_hash, verification_id, created_at, expires_at)
values (app.phone_hash('9830055555'), 'tf-ret-old', now() - interval '3 days', now() - interval '3 days');

select ok(
  (app.purge_abandoned_applications() ->> 'applications')::int >= 1,
  'the daily purge erases something'
);

select ok(
  not exists (select 1 from public.salon_applications where id = (select v::uuid from t where k = 'app_c')),
  'an unpaid application quiet for 91 days is erased'
);

select ok(
  exists (select 1 from public.salon_applications where id = (select v::uuid from t where k = 'app_d')),
  'one quiet for 89 days is kept'
);

select ok(
  exists (select 1 from public.salon_applications where id = (select v::uuid from t where k = 'app_b')),
  'a paid application quiet for 91 days is kept - the schedule never erases a payment'
);

select ok(
  not exists (select 1 from public.signup_otp_challenges where verification_id = 'tf-ret-old'),
  'codes older than a day are cleared'
);

select is(
  (select count(*)::int
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where (n.nspname, p.proname) in (('public', 'signup_delete'), ('app', 'application_erase'),
                                     ('app', 'purge_abandoned_applications'))
      and (has_function_privilege('anon', p.oid, 'EXECUTE')
        or has_function_privilege('authenticated', p.oid, 'EXECUTE'))),
  0,
  'none of it is callable by anon or authenticated - only the Edge Function and the schedule'
);

select * from finish();
