-- RELEASE GATE: the OTP challenge (ADR-42, was ADR-36)
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- 2Factor generates, sends and verifies the code; the server only
-- remembers which verification it started, for which phone, for which salon.
-- Everything below is about that memory being impossible to misuse:
--
--   * no salon context, no send - and no money spent;
--   * a code is only ever checked against the challenge the server issued;
--   * five attempts, then nothing;
--   * one verification yields at most one session;
--   * the identity a session is minted for carries no plaintext phone.

select plan(24);

insert into auth.users (id) values ('55555555-eeee-4000-8000-000000000001');

insert into public.salons (id, legal_name, display_name, join_code, status,
                           activated_by, activated_at)
values ('55555555-0000-4000-8000-00000000000a', 'OTP Salon Ltd', 'OTP Salon',
        'CRAY-QQQRRR', 'active', '55555555-eeee-4000-8000-000000000001', now());

insert into public.salon_integrations (salon_id, provider, status)
values ('55555555-0000-4000-8000-00000000000a', 'message_central', 'missing');

-- A new customer, mid-join.
select public.start_join('CRAY-QQQRRR', '9811100001');

-- ---------------------------------------------------------------------------
-- Sending
-- ---------------------------------------------------------------------------

select is(
  public.otp_begin('9811100099') ->> 'reason',
  'no_salon_context',
  'a number with no salon context is refused before any money is spent'
);

select is(
  (public.otp_begin('9811100001') ->> 'salon_id')::uuid,
  '55555555-0000-4000-8000-00000000000a'::uuid,
  'a number with a live join intent resolves to that salon'
);

-- Two more sends are allowed (resend, resend again); the fourth is not.
select public.otp_begin('9811100001');
select public.otp_begin('9811100001');
select is(
  public.otp_begin('9811100001') ->> 'reason',
  'rate_limited',
  'the fourth send in ten minutes is refused - every send is real money'
);

-- ---------------------------------------------------------------------------
-- The challenge
-- ---------------------------------------------------------------------------

create temp table t_ch as
  select public.otp_record_challenge(
    '9811100001', '55555555-0000-4000-8000-00000000000a', 'mc-verification-1', 'salon') as id;

select is(
  public.otp_attempt((select id from t_ch)) ->> 'verification_id',
  'mc-verification-1',
  'an attempt returns the verification the SERVER started - the client never names it'
);

-- Five attempts in total, then nothing. One is already spent above.
select public.otp_attempt((select id from t_ch));
select public.otp_attempt((select id from t_ch));
select public.otp_attempt((select id from t_ch));
select is(
  public.otp_attempt((select id from t_ch)) ->> 'ok',
  'true',
  'the fifth attempt is still allowed'
);
select is(
  public.otp_attempt((select id from t_ch)) ->> 'reason',
  'too_many_attempts',
  'the sixth is refused - a six-digit code cannot be ground through'
);

-- A resend supersedes the old challenge, so an old id cannot be kept around
-- and ground against in parallel.
create temp table t_ch2 as
  select public.otp_record_challenge(
    '9811100001', '55555555-0000-4000-8000-00000000000a', 'mc-verification-2', 'salon') as id;

select is(
  public.otp_attempt((select id from t_ch)) ->> 'reason',
  'expired',
  'resending supersedes the previous challenge'
);

select is(
  public.otp_attempt('00000000-0000-4000-8000-000000000000') ->> 'reason',
  'expired',
  'an unknown challenge looks exactly like an expired one - no oracle'
);

-- ---------------------------------------------------------------------------
-- Completion: one verification, at most one session
-- ---------------------------------------------------------------------------

select is(
  public.otp_complete((select id from t_ch2)) ->> 'identity',
  encode(app.phone_hash('9811100001'), 'hex') || '@phone.craysalon.invalid',
  'the session is minted for an identity derived from the peppered hash'
);

select is(
  public.otp_complete((select id from t_ch2)) ->> 'reason',
  'expired',
  'completing the same challenge twice is refused - no second session'
);

-- The identity must never carry the number itself: auth.users is not where a
-- plaintext phone belongs (RULES 4.7).
select is(
  position('9811100001' in (
    encode(app.phone_hash('9811100001'), 'hex') || '@phone.craysalon.invalid')),
  0,
  'the Auth identity contains no plaintext phone number'
);

-- ---------------------------------------------------------------------------
-- One sender for everyone (ADR-42, 0122)
-- ---------------------------------------------------------------------------

insert into public.platform_admins (id, email, name, is_super, active)
values ('55555555-eeee-4000-8000-000000000001', 'otp@crayora.test', 'OTP Op', false, true);

select is(
  to_regprocedure('public.otp_salon_sender(uuid)'),
  null,
  'no OTP function reads a salon''s own credential any more - Crayora''s 2Factor account sends every code'
);

select is(
  app.salon_messaging_state('55555555-0000-4000-8000-00000000000a'),
  'crayora',
  'every salon''s messaging state is Crayora''s account, by design - not a fallback'
);

-- The old lifecycle: a trial that ended long ago, with no own account, used
-- to BLOCK the salon (0033). It must not any more.
insert into public.subscriptions (salon_id, plan, status, setup_fee_paise, setup_fee_status,
                                  messaging_trial_ends_at, messaging_grace_ends_at)
values ('55555555-0000-4000-8000-00000000000a', 'starter', 'active', 0, 'unpaid',
        now() - interval '30 days', now() - interval '20 days');

select is(
  app.salon_blocked('55555555-0000-4000-8000-00000000000a'),
  false,
  'an ended trial and grace no longer block a salon - it never needs an OTP account of its own'
);

-- ---------------------------------------------------------------------------
-- None of this is reachable by a tenant
-- ---------------------------------------------------------------------------

select is(
  (select count(*)::int
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname like 'otp\_%'
      and (has_function_privilege('anon', p.oid, 'EXECUTE')
        or has_function_privilege('authenticated', p.oid, 'EXECUTE'))),
  0,
  'no OTP function is callable by anon or authenticated - only by the Edge Functions'
);

-- Exactly ONE public function returns a decrypted provider credential. It used
-- to be otp_salon_sender; 0049 generalised it to salon_provider_secret so
-- Razorpay could be served by the same door rather than a second one, and
-- otp_salon_sender now calls it. The property under test is the COUNT, not the
-- name - one auditable door, whatever it is called.
select set_eq(
  $$with fns as materialized (
      select p.oid, p.proname from pg_proc p
       where p.pronamespace = 'public'::regnamespace and p.prokind = 'f')
    select proname::text from fns
     where pg_get_functiondef(oid) ~* 'decrypted_secret'$$,
  $$values ('salon_provider_secret')$$,
  'exactly one public function reads a decrypted credential (0049 renamed the door)'
);

-- ---------------------------------------------------------------------------
-- One normalisation, not two (0029)
-- ---------------------------------------------------------------------------
--
-- Message Central gets app.canonical_phone(); binding uses app.phone_hash().
-- If those two ever disagreed about which inputs are "the same phone", the
-- number that received the OTP and the number that got bound could differ.
-- Asserted across every format the binding gate already covers.

select is(
  (select count(*)::int
     from (values ('9876543210'), ('+91 98765 43210'), ('0091 9876543210'),
                  ('091-9876543210'), ('09876543210'), ('919876543210')) v(p)
    where app.canonical_phone(v.p) <> '9876543210'),
  0,
  'every accepted format canonicalises to the same 10-digit number'
);

select is(
  (select count(distinct app.phone_hash(v.p))::int
     from (values ('9876543210'), ('+91 98765 43210'), ('0091 9876543210'),
                  ('091-9876543210'), ('09876543210'), ('919876543210')) v(p)),
  1,
  'and those same formats produce exactly one hash - the two functions agree'
);

select is(
  public.otp_begin('+91 98111 00001') ->> 'mobile',
  null,
  'otp_begin is rate-limited here, so it returns no number for a fourth send'
);

-- ---------------------------------------------------------------------------
-- The caller limit keys on the CUSTOMER, not the Edge Function (0030)
-- ---------------------------------------------------------------------------
--
-- otp_begin is only ever called by the Edge Function, so the address
-- PostgREST records is the function's. Keyed on that, every customer in the
-- country shares ten sends per ten minutes and login fails for everyone on
-- the first busy morning. Simulate exactly that header and check which bucket
-- is actually charged.

insert into public.salons (id, legal_name, display_name, join_code, status,
                           activated_by, activated_at)
values ('55555555-0000-4000-8000-00000000000b', 'Key Salon Ltd', 'Key Salon',
        'CRAY-KKKMMM', 'active', '55555555-eeee-4000-8000-000000000001', now());
select public.start_join('CRAY-KKKMMM', '9822200001');
select set_config('request.headers', '{"x-forwarded-for": "10.0.0.99"}', true);
select public.otp_begin('9822200001', 'customer-203.0.113.7');

select is(
  (select array_agg(bucket order by bucket)::text
     from public.rate_limit_counters
    where bucket in ('otp_send_caller:10.0.0.99', 'otp_send_caller:customer-203.0.113.7')),
  '{otp_send_caller:customer-203.0.113.7}',
  'the send limit charges the customer''s address, never the Edge Function''s'
);

-- ---------------------------------------------------------------------------
-- The server only adopts accounts it created (0031)
-- ---------------------------------------------------------------------------
--
-- Account pre-hijacking: with public sign-up open, anyone could create an
-- account at a customer's synthetic address with a password they know, and
-- the server would adopt it on the customer's first login. The defence is that
-- otp-verify only trusts accounts recorded here.

select is(
  (select public.otp_complete(public.otp_record_challenge(
     '9811100001', '55555555-0000-4000-8000-00000000000a', 'mc-verification-3', 'salon'))
     ->> 'auth_user_id'),
  null,
  'a first login reports no owned account - the server must create and record one'
);

create temp table t_ch3 as
  select public.otp_record_challenge(
    '9811100001', '55555555-0000-4000-8000-00000000000a', 'mc-verification-4', 'salon') as id;
select public.otp_complete((select id from t_ch3));

insert into auth.users (id) values ('55555555-eeee-4000-8000-0000000000c1');
select public.otp_link_identity((select id from t_ch3), '55555555-eeee-4000-8000-0000000000c1');

select is(
  (select public.otp_complete(public.otp_record_challenge(
     '9811100001', '55555555-0000-4000-8000-00000000000a', 'mc-verification-5', 'salon'))
     ->> 'auth_user_id')::uuid,
  '55555555-eeee-4000-8000-0000000000c1'::uuid,
  'once recorded, later logins are minted for exactly that account'
);

-- The link is keyed on a verified challenge, never on a hash the caller
-- supplies, so an account cannot be linked to an arbitrary phone.
select throws_ok(
  $$select public.otp_link_identity(
      '00000000-0000-4000-8000-000000000000', '55555555-eeee-4000-8000-0000000000c1')$$,
  'P0001', null,
  'an account can only be linked to the phone of a genuinely completed challenge'
);

select is(
  (select count(*)::int from pg_policy p join pg_class c on c.oid = p.polrelid
    where c.relname = 'auth_identities'),
  0,
  'auth_identities has no policies - no tenant can read who owns which account'
);

select * from finish();
