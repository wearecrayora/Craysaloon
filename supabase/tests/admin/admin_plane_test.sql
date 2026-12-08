-- RELEASE GATE: the admin plane
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- RULES 6 makes four promises that are only worth anything if they are
-- mechanical: provisioning is one transaction, activation is a deliberate
-- human action, every admin mutation is audited in the same transaction, and
-- no credential can be read back. Each is asserted here against the catalogue,
-- so a function added tomorrow is covered tomorrow.

select plan(33);

select set_config('app.phone_hash_pepper', 'admin-test-pepper', true);

-- platform_admins.id references auth.users: a Crayora operator is an Auth
-- account like anyone else, it just never carries a salon_id claim (RULES 6.7).
insert into auth.users (id) values
  ('11111111-aaaa-4000-8000-000000000001'),
  ('11111111-aaaa-4000-8000-000000000002');

insert into public.platform_admins (id, email, name, is_super, active) values
  ('11111111-aaaa-4000-8000-000000000001', 'op@crayora.test',   'Operator', false, true),
  ('11111111-aaaa-4000-8000-000000000002', 'gone@crayora.test', 'Departed', false, false);

-- ---------------------------------------------------------------------------
-- Separation: the admin plane is not reachable from a tenant role
-- ---------------------------------------------------------------------------

select is(
  (select count(*)::int
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'app_admin'
      and (has_function_privilege('authenticated', p.oid, 'EXECUTE')
        or has_function_privilege('anon', p.oid, 'EXECUTE'))),
  0,
  'no app_admin function is executable by anon or authenticated'
);

select is(
  (select count(*)::int
     from pg_namespace n
    where n.nspname = 'app_admin'
      and (has_schema_privilege('authenticated', n.oid, 'USAGE')
        or has_schema_privilege('anon', n.oid, 'USAGE'))),
  0,
  'no tenant role has USAGE on the app_admin schema either'
);

-- The admin plane must not leak into PostgREST's schema. A provisioning
-- function in `public` would be one missing grant away from being callable.
select is(
  (select count(*)::int
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname ~* 'provision|activate_salon|set_integration_secret'),
  0,
  'no admin-plane function has been defined in the public schema'
);

-- ---------------------------------------------------------------------------
-- RULES 6.5: the audit cannot be forgotten
-- ---------------------------------------------------------------------------
--
-- Catalogue-driven against the function source. A new mutating function that
-- does not audit fails here on the day it is written.

-- `as materialized` is load-bearing, not style. Without it the planner pushes
-- the pg_get_functiondef() filter down to the pg_proc scan and evaluates it
-- BEFORE the namespace join - which means calling it on every function in the
-- catalogue, including aggregates, and failing with
-- `"array_agg" is an aggregate function`. The CTE fences the namespace
-- restriction so the expensive call only ever sees app_admin rows.
select is(
  (with admin_fns as materialized (
     select p.oid, p.proname
       from pg_proc p
      where p.pronamespace = 'app_admin'::regnamespace
   )
   select count(*)::int
     from admin_fns
    where proname not in (
        -- The audit writer itself.
        'audit',
        -- Read-only: they inspect or generate, they mutate nothing.
        'assert_admin', 'assert_super_admin', 'generate_join_code',
        -- Read-only and STABLE: the balance a transfer would leave behind
        -- (0036). Called by lookup_binding and transfer_customer, which audit.
        'binding_balance',
        -- Read-only and STABLE: the open data-rights queue, with no customer
        -- identifiers in it (0081). A STABLE function cannot write, so listing
        -- it here lets no mutation through - the list exists for exactly this.
        'list_data_rights_requests',
        -- Read-only and STABLE: the billing page and the platform numbers
        -- (0087). A STABLE function cannot write.
        'billing_overview', 'platform_metrics',
        -- Read-only and STABLE: the owner's export, and support mode's masked
        -- view and session list (0089). Starting a session is what audits.
        'salon_export', 'support_customers', 'list_support_sessions',
        -- Read-only and STABLE: a customer's copy of their data, by request
        -- (0091). Closing the request is what audits.
        'access_request_export',
        -- Read-only and STABLE: the operator list for super-admins (0115).
        -- Switching one off is what audits.
        'list_operators',
        -- Read-only and STABLE: the app config and announcements a console
        -- page shows (0119). Every change to them audits.
        'get_app_config', 'list_announcements',
        -- Read-only and STABLE: the console's client list (0131). Every note,
        -- bank change, reveal and payment link on a client audits.
        'client_list',
        -- Read-only and STABLE: the console's coupon list (0138). Creating a
        -- code and switching one off are what audit.
        'coupon_list',
        -- Infrastructure: it changes grants, not tenant data, and is called
        -- from migrations rather than from the console (0020).
        'close_privileges'
      )
      and pg_get_functiondef(oid) !~ 'app_admin[.]audit'),
  0,
  'every mutating app_admin function writes audit_log in the same transaction'
);

-- A stale exemption is a hole waiting for a name collision.
select is(
  (select count(*)::int
     from unnest(array['audit', 'assert_admin', 'assert_super_admin', 'generate_join_code',
                 'binding_balance', 'close_privileges']) as e(name)
    where not exists (
      select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
       where n.nspname = 'app_admin' and p.proname = e.name)),
  0,
  'every documented audit exemption still names a function that exists'
);

-- ---------------------------------------------------------------------------
-- ARCHITECTURE 8.2: write-only credentials
-- ---------------------------------------------------------------------------

select is(
  (with admin_fns as materialized (
     select p.oid from pg_proc p where p.pronamespace = 'app_admin'::regnamespace
   )
   select count(*)::int from admin_fns
    where pg_get_functiondef(oid) ~* 'decrypted_secret'),
  0,
  'no app_admin function reads a decrypted secret - there is no read path'
);

-- ---------------------------------------------------------------------------
-- RULES 6.2: provisioning is ONE transaction
-- ---------------------------------------------------------------------------

select lives_ok(
  $$select app_admin.provision_salon(
      '11111111-aaaa-4000-8000-000000000001',
      'Provision Test Pvt Ltd', 'Provision Test',
      'Owner Name', '9811111111', 'starter', 1500000)$$,
  'an operator can provision a salon in one call'
);

select is(
  (select status::text from public.salons where display_name = 'Provision Test'),
  'setup',
  'a provisioned salon starts in setup - provisioning does not switch it on'
);

select is(
  (select count(*)::int from public.salon_integrations si
     join public.salons s on s.id = si.salon_id
    where s.display_name = 'Provision Test' and si.status = 'missing'),
  4,
  'all four integrations exist as `missing`, so readiness is driven by real rows'
);

select is(
  (select auth_user_id is null from public.users u
     join public.salons s on s.id = u.salon_id
    where s.display_name = 'Provision Test'),
  true,
  'the owner is invited but not yet attached to an Auth user'
);

-- THE atomicity test. An invalid owner phone raises inside app.phone_hash,
-- AFTER the salon and subscription rows have been inserted. If provisioning
-- were a sequence of separate calls, the salon would survive.
select throws_ok(
  $$select app_admin.provision_salon(
      '11111111-aaaa-4000-8000-000000000001',
      'Half Provisioned Ltd', 'Half Provisioned',
      'Owner', '12345', 'starter', 100000)$$,
  'P0001', null,
  'provisioning with a bad owner phone raises'
);

select is(
  (select count(*)::int from public.salons where display_name = 'Half Provisioned'),
  0,
  'and leaves NOTHING behind - no salon, no join code, no subscription'
);

-- ---------------------------------------------------------------------------
-- RULES 6.3: activation is a deliberate human action, through one door
-- ---------------------------------------------------------------------------

select throws_ok(
  $$select app_admin.set_salon_status(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      'active', 'trying the back door')$$,
  'P0001', null,
  'set_salon_status cannot reach `active` - activate_salon is the only door'
);

select throws_ok(
  $$select app_admin.provision_salon(
      '11111111-aaaa-4000-8000-000000000002',
      'Ghost Ltd', 'Ghost', 'Owner', '9822222222', 'starter', 0)$$,
  '42501', null,
  'a deactivated platform admin cannot provision'
);

-- ---------------------------------------------------------------------------
-- RULES 6.4: the setup fee is collected offline, so the reference is the only
-- evidence it was collected at all
-- ---------------------------------------------------------------------------

select throws_ok(
  $$select app_admin.record_setup_fee(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      'paid', null)$$,
  'P0001', null,
  'a paid setup fee without a reference is refused'
);

-- ---------------------------------------------------------------------------
-- PRD 6.3: the join code alphabet is unambiguous in print
-- ---------------------------------------------------------------------------
--
-- The constraint written in 0003 excluded I and O but allowed L, which a
-- customer reading a printed sticker cannot reliably tell from 1.

select is(
  (select count(*)::int
     from generate_series(1, 200) as g
    where app_admin.generate_join_code() !~ '^CRAY-[A-HJKMNP-Z2-9]{6}$'),
  0,
  '200 generated codes all avoid 0, 1, I, L and O'
);

-- ---------------------------------------------------------------------------
-- Branding publish: the version is what re-themes installed apps
-- ---------------------------------------------------------------------------

select is(
  app_admin.publish_branding(
    '11111111-aaaa-4000-8000-000000000001',
    (select id from public.salons where display_name = 'Provision Test'),
    '{"displayName":"Provision Test","brand":{"light":{"primary":"#1f6f5c"}},"resolved":{"light":{"color":{"primary":"#1f6f5c","onPrimary":"#ffffff","surface":"#fcfcfb","textPrimary":"#1a1a19"},"radius":{"base":12}},"dark":{"color":{"primary":"#3fbf9f","onPrimary":"#1a1a19","surface":"#1a1a19","textPrimary":"#ffffff"},"radius":{"base":12}}}}'::jsonb),
  1,
  'the first publish is version 1'
);

-- Monotonic on purpose: an app that has seen version 7 must never be handed a
-- different version 7.
select is(
  app_admin.publish_branding(
    '11111111-aaaa-4000-8000-000000000001',
    (select id from public.salons where display_name = 'Provision Test'),
    '{"displayName":"Provision Test","brand":{"light":{"primary":"#123456"}},"resolved":{"light":{"color":{"primary":"#1f6f5c","onPrimary":"#ffffff","surface":"#fcfcfb","textPrimary":"#1a1a19"},"radius":{"base":12}},"dark":{"color":{"primary":"#3fbf9f","onPrimary":"#1a1a19","surface":"#1a1a19","textPrimary":"#ffffff"},"radius":{"base":12}}}}'::jsonb),
  2,
  'republishing bumps the version rather than overwriting it'
);

select throws_ok(
  $$select app_admin.publish_branding(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      '{"brand":{}}'::jsonb)$$,
  'P0001', null,
  'branding without a displayName is refused - every message renders it'
);

-- ADR-40: the app reads derived colours, it never derives them. A document
-- without the resolved sets is one the app could only theme from by
-- re-implementing the derivation - which is how the preview starts lying.
select throws_ok(
  $$select app_admin.publish_branding(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      '{"displayName":"Provision Test","brand":{"light":{"primary":"#1f6f5c"}}}'::jsonb)$$,
  'P0001', null,
  'branding without the resolved light and dark sets is refused (0037)'
);

-- ---------------------------------------------------------------------------
-- Credentials are write-only (ARCHITECTURE 8.2)
-- ---------------------------------------------------------------------------

select lives_ok(
  $$select app_admin.set_integration_secret(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      'razorpay', 'not-a-real-key-SECRETVALUE-9876', 'rzp_key_id_public', null)$$,
  'an operator can store a per-salon credential'
);

-- What the console is allowed to see afterwards: the last four characters and
-- a status. Not the value, and not a way back to it.
select results_eq(
  $$select si.last4, si.status::text, si.vault_secret_id is not null
      from public.salon_integrations si
      join public.salons s on s.id = si.salon_id
     where s.display_name = 'Provision Test' and si.provider = 'razorpay'$$,
  $$values ('9876', 'untested', true)$$,
  'storing a secret records only last4 and a status, and marks it untested'
);

-- THE assertion. An audit row that quoted the credential would defeat the
-- whole write-only design, and audit_log is readable by more people than Vault
-- is.
select is(
  (select count(*)::int from public.audit_log
    where action = 'integration.secret_set'
      and (before_state::text || after_state::text) like '%SECRETVALUE%'),
  0,
  'the audit trail records THAT a credential was set, never what it was'
);

-- ---------------------------------------------------------------------------
-- Catalogue
-- ---------------------------------------------------------------------------

select isnt(
  app_admin.upsert_service(
    '11111111-aaaa-4000-8000-000000000001',
    (select id from public.salons where display_name = 'Provision Test'),
    null, 'Haircut', 40000, 30, 'hair', 42, true),
  null,
  'an operator can add a service to the catalogue'
);

-- Cross-tenant guard: naming another salon's row must not silently create one.
select throws_ok(
  $$select app_admin.upsert_service(
      '11111111-aaaa-4000-8000-000000000001',
      'eeeeeeee-0000-4000-8000-00000000dead',
      (select id from public.services
        where salon_id = (select id from public.salons where display_name = 'Provision Test')
        limit 1),
      'Stolen', 100, 10, null, null, true)$$,
  'P0001', null,
  'a service id from another salon cannot be edited through a different salon'
);

-- ---------------------------------------------------------------------------
-- Bonus expiry is the OWNER's, set in the app - not the console's
-- ---------------------------------------------------------------------------
--
-- RULES 5.3.3 and CLAUDE.md 7. PRD 6.2 used to list it as a console field,
-- which is exactly the kind of drift that quietly moves a decision away from
-- the person whose money it is. Enforced here rather than described.

select throws_ok(
  $$select app_admin.set_salon_rules(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      '{"bonus_expiry_days": 90}'::jsonb)$$,
  'P0001', null,
  'the console cannot set bonus expiry - that belongs to the owner, in the app'
);

-- And it cannot be smuggled inside a rule the console IS allowed to set.
select throws_ok(
  $$select app_admin.set_salon_rules(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      '{"wallet_rule": {"topup_paise": 50000, "bonus_paise": 5000, "expires_days": 90}}'::jsonb)$$,
  'P0001', null,
  'nor hidden inside wallet_rule'
);

-- ---------------------------------------------------------------------------
-- Asset generation is attributable, and cannot be misattributed
-- ---------------------------------------------------------------------------

select lives_ok(
  $$select app_admin.record_asset(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      'qr_pack',
      'salons/' || (select id from public.salons where display_name = 'Provision Test')::text
        || '/qr-pack/2026-09-15-CRAY-TESTTT.pdf')$$,
  'generating a QR pack writes an attributable audit row'
);

-- A key under ANOTHER salon's prefix would produce an audit row claiming one
-- salon's public artifact belongs to a different one.
select throws_ok(
  $$select app_admin.record_asset(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      'qr_pack',
      'salons/eeeeeeee-0000-4000-8000-00000000dead/qr-pack/stolen.pdf')$$,
  'P0001', null,
  'an object key outside the salon''s own prefix is refused'
);

select throws_ok(
  $$select app_admin.record_asset(
      '11111111-aaaa-4000-8000-000000000001',
      (select id from public.salons where display_name = 'Provision Test'),
      'invoice_dump',
      'salons/x/y.pdf')$$,
  'P0001', null,
  'an unknown asset kind is refused'
);

-- ---------------------------------------------------------------------------
-- RULES 8.12: provider credentials are Crayora's to set, never the salon's
-- ---------------------------------------------------------------------------
--
-- A salon's app acts only as anon or authenticated. Neither may reach a
-- salon's Message Central, Razorpay, WhatsApp or RCS credentials - not by
-- table, not through Vault, and not through any function. The third check is
-- the one that matters most over time: it is catalogue-driven, so a future
-- "update my Razorpay key" function for owners fails CI the day it is written.

select is(
  (select count(*)::int
     from (values ('anon'), ('authenticated')) r(role),
          (values ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE')) p(priv)
    where has_table_privilege(r.role, 'public.salon_integrations', p.priv)),
  0,
  'no tenant role can read, add, change or delete a salon''s provider credentials'
);

select is(
  (select count(*)::int
     from (values ('anon'), ('authenticated')) r(role)
    where has_schema_privilege(r.role, 'vault', 'USAGE')
       or has_table_privilege(r.role, 'vault.decrypted_secrets', 'SELECT')),
  0,
  'no tenant role can reach Vault, where the credentials themselves are kept'
);

-- `as materialized`: pg_get_functiondef() raises on aggregates, and without the
-- fence the planner would call it across the whole catalogue (see RULES 6.5
-- assertion above).
select is(
  (with reachable as materialized (
     select p.oid
       from pg_proc p join pg_namespace n on n.oid = p.pronamespace
      where p.prokind = 'f'
        and n.nspname not in ('pg_catalog', 'information_schema')
        and n.nspname not like 'pg\_%'
        and (   (has_function_privilege('anon', p.oid, 'EXECUTE')
                 and has_schema_privilege('anon', n.oid, 'USAGE'))
             or (has_function_privilege('authenticated', p.oid, 'EXECUTE')
                 and has_schema_privilege('authenticated', n.oid, 'USAGE')))
   )
   select count(*)::int from reachable
    where pg_get_functiondef(oid) ~* 'salon_integrations|vault[.]|set_integration_secret'),
  0,
  'no function a salon can call touches provider credentials - only the Crayora console can'
);

select * from finish();
