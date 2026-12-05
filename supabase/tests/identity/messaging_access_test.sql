-- RELEASE GATE: messaging access (ADR-42, 0122 - replaces the 0032/0033 gate)
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- Until 5 Dec 2026 this gate walked a salon through trial -> grace -> BLOCKED,
-- the lifecycle that pushed every salon onto a Message Central account of its
-- own. ADR-42 retired that policy: one Crayora 2Factor account sends every
-- salon's OTPs, by design. The property this gate now protects is the reverse
-- one, and it matters as much: NO salon is ever cut off - no joins, no OTPs,
-- no writes - for want of an OTP account. A regression that brought the block
-- back would lock real customers out of their wallets' salon.
--
-- What it still protects, unchanged: a block of any kind never hides a
-- customer's own money, and never stops consent being withdrawn.

select plan(13);

insert into auth.users (id) values ('77777777-aaaa-4000-8000-000000000001');
insert into public.platform_admins (id, email, name, is_super, active)
values ('77777777-aaaa-4000-8000-000000000001', 'grace@crayora.test', 'Grace Op', false, true);

insert into public.salons (id, legal_name, display_name, join_code, status,
                           activated_by, activated_at)
values ('77777777-0000-4000-8000-00000000000a', 'Lifecycle Ltd', 'Lifecycle Salon',
        'CRAY-WWWXXX', 'active', '77777777-aaaa-4000-8000-000000000001', now());

-- The exact salon the old gate ended up BLOCKING: a trial and a grace period,
-- both long over, and no OTP account of its own.
insert into public.subscriptions (salon_id, plan, status, setup_fee_paise, setup_fee_status,
                                  messaging_trial_ends_at, messaging_grace_ends_at)
values ('77777777-0000-4000-8000-00000000000a', 'starter', 'active', 0, 'unpaid',
        now() - interval '60 days', now() - interval '30 days');

insert into public.salon_integrations (salon_id, provider, status)
values ('77777777-0000-4000-8000-00000000000a', 'message_central', 'missing');

-- A salon still in setup: its code must stay dark whatever else changes.
insert into public.salons (id, legal_name, display_name, join_code, status)
values ('77777777-0000-4000-8000-00000000000b', 'Not Yet Ltd', 'Not Yet Salon',
        'CRAY-WWWXXY', 'setup');

-- ---------------------------------------------------------------------------
-- One sender, nobody blocked
-- ---------------------------------------------------------------------------

select is(
  app.salon_messaging_state('77777777-0000-4000-8000-00000000000a'),
  'crayora',
  'every salon''s OTPs come from Crayora''s 2Factor account, by design'
);

select is(
  app.salon_blocked('77777777-0000-4000-8000-00000000000a'),
  false,
  'trial and grace long over, no own account: NOT blocked'
);

select is(
  public.resolve_join_code('CRAY-WWWXXX') ->> 'display_name',
  'Lifecycle Salon',
  'its code still resolves - new customers can join'
);

select lives_ok(
  $$select public.start_join('CRAY-WWWXXX', '9833300001')$$,
  'start_join accepts a new customer'
);

select is(
  public.otp_begin('9833300001', 'access-caller') ->> 'messaging_state',
  'crayora',
  'and that customer is sent an OTP, from Crayora''s account'
);

select lives_ok(
  $$select public.otp_record_challenge(
      '9833300001', '77777777-0000-4000-8000-00000000000a', 'tf-session-1', 'platform')$$,
  'the send is recorded under the platform sender'
);

select is(
  app.salon_writable('77777777-0000-4000-8000-00000000000a'),
  true,
  'and the salon can operate'
);

-- ---------------------------------------------------------------------------
-- The machinery that blocked is gone, not merely unused
-- ---------------------------------------------------------------------------

select is(
  to_regprocedure('app_admin.set_messaging_trial(uuid, uuid, integer, text)'),
  null,
  'there is no messaging trial to grant'
);

select is(
  to_regprocedure('app_admin.set_messaging_grace(uuid, uuid, integer, text)'),
  null,
  'and no grace period whose end blocks a salon'
);

-- ---------------------------------------------------------------------------
-- What still holds
-- ---------------------------------------------------------------------------

select is(
  public.otp_begin('9833300099', 'access-caller-2') ->> 'reason',
  'no_salon_context',
  'a number with no salon context is still sent nothing'
);

select is(
  public.resolve_join_code('CRAY-WWWXXY'),
  null,
  'a salon in setup still has a dark code - activation is a human act'
);

-- Reads: a customer already logged in can always see their wallet - money the
-- salon owes them (PRD 16A). No SELECT policy may gate on salon status.
select is(
  (select count(*)::int
     from pg_policy p join pg_class c on c.oid = p.polrelid
     join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and p.polcmd = 'r'
      and (pg_get_expr(p.polqual, p.polrelid) ~ 'salon_writable|salon_blocked')),
  0,
  'no read policy is gated on salon state - customers can always see their own money'
);

-- Consent withdrawal: DPDP requires it to work at all times.
select is(
  (select pg_get_expr(p.polwithcheck, p.polrelid) ~ 'salon_writable|salon_blocked'
     from pg_policy p join pg_class c on c.oid = p.polrelid
    where c.relname = 'consents' and p.polname = 'consents_customer_insert'),
  false,
  'a customer can always withdraw consent (DPDP)'
);

select * from finish();
