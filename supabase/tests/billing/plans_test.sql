-- RELEASE GATE: the plan decides the features (0125). Never skipped, never
-- deleted, never narrowed to pass.
--
-- The website sells Starter, Growth and Pro, each with a list in
-- public.plans. This proves the database holds every salon to its own list:
--
--   * staff logins stop at 2 (Starter) and 5 (Growth), and never at Pro - by
--     the owner's function AND by the table itself
--   * add-ons, banners and birthday offers are Growth's: a Starter salon
--     cannot create them, a booking cannot carry an add-on, and its customers
--     are not shown them
--   * the retention dashboard, announcements and the salon's own font are Pro's
--   * a per-salon override (Crayora's, audited) still grants a feature
--   * clearing or switching OFF is open on every plan

select plan(27);

-- 0126: a login is created only through the verified path. This runs it as
-- the staff-login Edge Function does (begin as the owner; record and complete
-- as the server).
create function pg_temp.verified_login(p_name text, p_phone text, p_role text)
returns jsonb language plpgsql security definer as $$
declare b jsonb;
begin
  b := public.staff_login_begin(p_name, p_phone, p_role);
  if not coalesce((b ->> 'ok')::boolean, false) then return b; end if;
  perform public.staff_login_record((b ->> 'challenge_id')::uuid, 'tf-session-test');
  return public.staff_login_complete((b ->> 'challenge_id')::uuid, auth.uid());
end $$;

insert into auth.users (id) values
  ('d5d5d5d5-aaaa-4000-8000-00000000000f'),
  ('d5d5d5d5-aaaa-4000-8000-0000000000a1'),
  ('d5d5d5d5-aaaa-4000-8000-0000000000a2'),
  ('d5d5d5d5-aaaa-4000-8000-0000000000a3'),
  ('d5d5d5d5-aaaa-4000-8000-0000000000c1'),
  ('d5d5d5d5-aaaa-4000-8000-0000000000c2');

insert into public.platform_admins (id, email, name, is_super, active)
values ('d5d5d5d5-aaaa-4000-8000-00000000000f', 'plans@crayora.test', 'Op', true, true);

-- S is Starter, G is Growth, P is Pro.
insert into public.salons (id, legal_name, display_name, join_code, status, timezone,
                           activated_by, activated_at)
values
  ('d5d5d5d5-0000-4000-8000-000000000001', 'Plan S Ltd', 'Plan S', 'CRAY-PNSSSS', 'active',
   'Asia/Kolkata', 'd5d5d5d5-aaaa-4000-8000-00000000000f', now()),
  ('d5d5d5d5-0000-4000-8000-000000000002', 'Plan G Ltd', 'Plan G', 'CRAY-PNGGGG', 'active',
   'Asia/Kolkata', 'd5d5d5d5-aaaa-4000-8000-00000000000f', now()),
  ('d5d5d5d5-0000-4000-8000-000000000003', 'Plan P Ltd', 'Plan P', 'CRAY-PNPPPP', 'active',
   'Asia/Kolkata', 'd5d5d5d5-aaaa-4000-8000-00000000000f', now());

insert into public.subscriptions (salon_id, plan, status, setup_fee_status) values
  ('d5d5d5d5-0000-4000-8000-000000000001', 'starter', 'active', 'waived'),
  ('d5d5d5d5-0000-4000-8000-000000000002', 'growth', 'active', 'waived'),
  ('d5d5d5d5-0000-4000-8000-000000000003', 'pro', 'active', 'waived')
on conflict (salon_id) do update set plan = excluded.plan;

insert into public.users (id, salon_id, role, name, phone, phone_hash, active, auth_user_id) values
  ('d5d5d5d5-5555-4000-8000-0000000000a1', 'd5d5d5d5-0000-4000-8000-000000000001', 'owner',
   'Owner S', '9877700001', app.phone_hash('9877700001'), true, 'd5d5d5d5-aaaa-4000-8000-0000000000a1'),
  ('d5d5d5d5-5555-4000-8000-0000000000a2', 'd5d5d5d5-0000-4000-8000-000000000002', 'owner',
   'Owner G', '9877700002', app.phone_hash('9877700002'), true, 'd5d5d5d5-aaaa-4000-8000-0000000000a2'),
  ('d5d5d5d5-5555-4000-8000-0000000000a3', 'd5d5d5d5-0000-4000-8000-000000000003', 'owner',
   'Owner P', '9877700003', app.phone_hash('9877700003'), true, 'd5d5d5d5-aaaa-4000-8000-0000000000a3');

insert into public.customers (id, salon_id, auth_user_id, name, phone_hash) values
  ('d5d5d5d5-1111-4000-8000-0000000000c1', 'd5d5d5d5-0000-4000-8000-000000000001',
   'd5d5d5d5-aaaa-4000-8000-0000000000c1', 'Asha', app.phone_hash('9877700011')),
  ('d5d5d5d5-1111-4000-8000-0000000000c2', 'd5d5d5d5-0000-4000-8000-000000000002',
   'd5d5d5d5-aaaa-4000-8000-0000000000c2', 'Bhanu', app.phone_hash('9877700012'));

-- An add-on that predates any plan rule, on each of S and G (written as the
-- database owner: the row a downgraded salon would be left holding).
alter table public.add_ons disable trigger add_ons_plan;
insert into public.add_ons (id, salon_id, name, price_paise, active) values
  ('d5d5d5d5-8888-4000-8000-000000000001', 'd5d5d5d5-0000-4000-8000-000000000001', 'Old S', 10000, true),
  ('d5d5d5d5-8888-4000-8000-000000000002', 'd5d5d5d5-0000-4000-8000-000000000002', 'Old G', 10000, true);
alter table public.add_ons enable trigger add_ons_plan;

insert into public.retention_cohorts (salon_id, cohort_month, wallet_segment, cohort_size) values
  ('d5d5d5d5-0000-4000-8000-000000000001', date_trunc('month', now())::date, 'wallet', 3),
  ('d5d5d5d5-0000-4000-8000-000000000003', date_trunc('month', now())::date, 'wallet', 3);

-- ---------------------------------------------------------------------------
-- The lists come from the price list
-- ---------------------------------------------------------------------------

select ok(not (array['add_ons', 'birthday', 'banners', 'referrals', 'retention', 'announcements',
                     'custom_font'] && app.plan_features('starter'))
          and 'dashboard' = any(app.plan_features('starter')),
  'Starter carries the dashboard and none of the paid extras');
select ok(app.plan_features('growth') @> array['add_ons', 'birthday', 'banners']
          and not (array['referrals', 'retention', 'announcements', 'custom_font']
                   && app.plan_features('growth')),
  'Growth adds add-ons, birthday offers and banners - and nothing of Pro''s');
select ok(app.plan_features('pro') @> array['add_ons', 'birthday', 'banners', 'referrals',
                                            'retention', 'announcements', 'custom_font'],
  'Pro carries every gated feature');

-- ---------------------------------------------------------------------------
-- Starter's owner
-- ---------------------------------------------------------------------------

select set_config('request.jwt.claims',
  '{"sub":"d5d5d5d5-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"d5d5d5d5-0000-4000-8000-000000000001"}', true);
set local role authenticated;

select is(public.my_features(), array['dashboard'],
  'the app is told a Starter salon has the dashboard and nothing else');

select is((pg_temp.verified_login('One', '9877700101', 'staff') ->> 'ok'), 'true',
  'a Starter salon adds its first staff login');
select is((pg_temp.verified_login('Two', '9877700102', 'manager') ->> 'ok'), 'true',
  'and its second');
select is((pg_temp.verified_login('Three', '9877700103', 'staff') ->> 'reason'), 'plan_limit',
  'but not a third: Starter is two staff logins, and the owner is told why');

select throws_ok(
  $q$insert into public.add_ons (name, price_paise) values ('New S', 5000)$q$,
  '22023', NULL, 'a Starter salon cannot create an add-on');
select throws_ok(
  $q$update public.add_ons set active = false where id = 'd5d5d5d5-8888-4000-8000-000000000001';
     update public.add_ons set active = true where id = 'd5d5d5d5-8888-4000-8000-000000000001'$q$,
  '22023', NULL, 'nor switch one back on');

select is((public.save_salon_banner(null,
  'https://craysalon-join.crayoratech.workers.dev/brand/banners/d5d5d5d5-0000-4000-8000-000000000001/'
  || repeat('a', 64) || '.jpg', 'Diwali', 'book', true, null, null) ->> 'reason'), 'not_in_plan',
  'a Starter salon cannot put up a banner');

select is((public.set_birthday_offer('10% off on your birthday') ->> 'reason'), 'not_in_plan',
  'nor set a birthday offer');
select is((public.set_birthday_offer(null) ->> 'ok'), 'true',
  'clearing one stays open on every plan');

select is(public.owner_dashboard() -> 'cohorts', '[]'::jsonb,
  'the retention table is Pro''s: a Starter dashboard has no cohorts, though the data exists');
reset role;

-- The table itself holds the line, whatever path writes to it.
select throws_ok(
  $q$insert into public.users (id, salon_id, role, name, phone, phone_hash, active)
     values ('d5d5d5d5-5555-4000-8000-0000000000e1', 'd5d5d5d5-0000-4000-8000-000000000001', 'staff', 'Sneaky', '9877700104',
             app.phone_hash('9877700104'), true)$q$,
  '22023', NULL, 'a third staff login is refused by the table, not only by the owner''s screen');
select lives_ok(
  $q$insert into public.users (id, salon_id, role, name, phone, phone_hash, active)
     values ('d5d5d5d5-5555-4000-8000-0000000000e2', 'd5d5d5d5-0000-4000-8000-000000000001', 'staff', 'Spare', '9877700105',
             app.phone_hash('9877700105'), false)$q$,
  'an INACTIVE login does not count against the plan');

select throws_ok(
  $q$insert into public.bookings (id, salon_id, customer_id, starts_at, ends_at, status, total_paise)
     values ('d5d5d5d5-7777-4000-8000-000000000001', 'd5d5d5d5-0000-4000-8000-000000000001',
             'd5d5d5d5-1111-4000-8000-0000000000c1', now() + interval '1 day',
             now() + interval '1 day 1 hour', 'confirmed', 10000);
     insert into public.booking_items (salon_id, booking_id, kind, ref_id, name_snapshot,
                                       price_paise, duration_minutes)
     values ('d5d5d5d5-0000-4000-8000-000000000001', 'd5d5d5d5-7777-4000-8000-000000000001',
             'add_on', 'd5d5d5d5-8888-4000-8000-000000000001', 'Old S', 10000, 10)$q$,
  '22023', NULL, 'a booking at a Starter salon cannot carry an add-on');

select throws_ok(
  $q$select app_admin.publish_announcement('d5d5d5d5-aaaa-4000-8000-00000000000f',
       array['d5d5d5d5-0000-4000-8000-000000000001'::uuid], 'Closed Monday', null, null, null,
       'event', now(), now() + interval '2 days')$q$,
  '22023', NULL, 'announcements are Pro''s: Crayora cannot publish one for a Starter salon');

select throws_ok(
  $q$select app_admin.publish_branding('d5d5d5d5-aaaa-4000-8000-00000000000f',
       'd5d5d5d5-0000-4000-8000-000000000001',
       '{"displayName":"Plan S","brand":{"light":{"primary":"#1f6f5c"}},"typography":{"heading":{"family":"Fraunces","weight":600},"body":{"family":"Inter","weight":400}},"resolved":{"light":{"color":{"primary":"#1f6f5c","onPrimary":"#ffffff","surface":"#fcfcfb","textPrimary":"#1a1a19"},"radius":{"base":12}},"dark":{"color":{"primary":"#3fbf9f","onPrimary":"#1a1a19","surface":"#1a1a19","textPrimary":"#ffffff"},"radius":{"base":12}}}}'::jsonb)$q$,
  '22023', NULL, 'a font of the salon''s own is Pro''s');
select is(app_admin.publish_branding('d5d5d5d5-aaaa-4000-8000-00000000000f',
       'd5d5d5d5-0000-4000-8000-000000000001',
       '{"displayName":"Plan S","brand":{"light":{"primary":"#1f6f5c"}},"typography":{"heading":{"family":"Inter","weight":600},"body":{"family":"Inter","weight":400}},"resolved":{"light":{"color":{"primary":"#1f6f5c","onPrimary":"#ffffff","surface":"#fcfcfb","textPrimary":"#1a1a19"},"radius":{"base":12}},"dark":{"color":{"primary":"#3fbf9f","onPrimary":"#1a1a19","surface":"#1a1a19","textPrimary":"#ffffff"},"radius":{"base":12}}}}'::jsonb),
  1, 'while colours, logo and corners are every plan''s');

-- A Starter salon's customer is not offered its leftover add-on.
select set_config('request.jwt.claims',
  '{"sub":"d5d5d5d5-aaaa-4000-8000-0000000000c1","role":"authenticated","app_role":"customer",'
  '"salon_id":"d5d5d5d5-0000-4000-8000-000000000001",'
  '"customer_id":"d5d5d5d5-1111-4000-8000-0000000000c1"}', true);
set local role authenticated;
select is((select count(*)::int from public.add_ons), 0,
  'a Starter salon''s customer is shown no add-ons');
reset role;

-- ---------------------------------------------------------------------------
-- Growth
-- ---------------------------------------------------------------------------

select set_config('request.jwt.claims',
  '{"sub":"d5d5d5d5-aaaa-4000-8000-0000000000a2","role":"authenticated","app_role":"owner",'
  '"salon_id":"d5d5d5d5-0000-4000-8000-000000000002"}', true);
set local role authenticated;
select lives_ok($q$insert into public.add_ons (name, price_paise) values ('Head massage', 15000)$q$,
  'a Growth salon creates add-ons');
select is((public.set_birthday_offer('A free hair spa on your birthday') ->> 'ok'), 'true',
  'and sets a birthday offer');
select is((select count(*)::int from (
    select pg_temp.verified_login('G' || g, '98777002' || lpad(g::text, 2, '0'), 'staff') ->> 'ok' as ok
      from generate_series(1, 6) g) x where ok = 'true'), 5,
  'Growth is five staff logins: the sixth is refused');
reset role;

select set_config('request.jwt.claims',
  '{"sub":"d5d5d5d5-aaaa-4000-8000-0000000000c2","role":"authenticated","app_role":"customer",'
  '"salon_id":"d5d5d5d5-0000-4000-8000-000000000002",'
  '"customer_id":"d5d5d5d5-1111-4000-8000-0000000000c2"}', true);
set local role authenticated;
select is((select count(*)::int from public.add_ons), 2,
  'a Growth salon''s customer is offered its add-ons');
reset role;

-- ---------------------------------------------------------------------------
-- Pro, and Crayora's override
-- ---------------------------------------------------------------------------

select set_config('request.jwt.claims',
  '{"sub":"d5d5d5d5-aaaa-4000-8000-0000000000a3","role":"authenticated","app_role":"owner",'
  '"salon_id":"d5d5d5d5-0000-4000-8000-000000000003"}', true);
set local role authenticated;
select is((select count(*)::int from (
    select pg_temp.verified_login('P' || g, '98777003' || lpad(g::text, 2, '0'), 'staff') ->> 'ok' as ok
      from generate_series(1, 7) g) x where ok = 'true'), 7,
  'Pro has no staff-login limit');
select is(jsonb_array_length(public.owner_dashboard() -> 'cohorts'), 1,
  'and a Pro dashboard shows the retention table');
reset role;

select app_admin.set_feature_flag('d5d5d5d5-aaaa-4000-8000-00000000000f',
  'd5d5d5d5-0000-4000-8000-000000000001', 'add_ons', true, 'trial of add-ons');
select set_config('request.jwt.claims',
  '{"sub":"d5d5d5d5-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"d5d5d5d5-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select lives_ok($q$insert into public.add_ons (name, price_paise) values ('Granted', 5000)$q$,
  'Crayora''s per-salon override grants a feature the plan lacks');
reset role;

select * from finish();
