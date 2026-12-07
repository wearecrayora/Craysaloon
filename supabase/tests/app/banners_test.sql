-- RELEASE GATE: banners and the start code on a booking (0121). Never
-- skipped, never deleted, never narrowed to pass.
--
--   * only a salon's owner or manager adds a banner, and only an image in that
--     salon's own folder of the brand bucket - never another salon's, never
--     any URL at all
--   * customers see only live banners, of their own salon
--   * the start code is shown on the booking, to its own customer only

select plan(13);

insert into auth.users (id) values
  ('c3c3c3c3-aaaa-4000-8000-00000000000f'),
  ('c3c3c3c3-aaaa-4000-8000-0000000000a1'),
  ('c3c3c3c3-aaaa-4000-8000-0000000000b1'),
  ('c3c3c3c3-aaaa-4000-8000-0000000000c1'),
  ('c3c3c3c3-aaaa-4000-8000-0000000000c2');

insert into public.platform_admins (id, email, name, is_super, active)
values ('c3c3c3c3-aaaa-4000-8000-00000000000f', 'banner@crayora.test', 'Op', true, true);

insert into public.salons (id, legal_name, display_name, join_code, status, timezone,
                           activated_by, activated_at)
values
  ('c3c3c3c3-0000-4000-8000-000000000001', 'Banner A Ltd', 'Banner A', 'CRAY-BNRAAA',
   'active', 'Asia/Kolkata', 'c3c3c3c3-aaaa-4000-8000-00000000000f', now()),
  ('c3c3c3c3-0000-4000-8000-000000000002', 'Banner B Ltd', 'Banner B', 'CRAY-BNRBBB',
   'active', 'Asia/Kolkata', 'c3c3c3c3-aaaa-4000-8000-00000000000f', now());

-- 0125: banners are Growth's.
insert into public.subscriptions (salon_id, plan, status, setup_fee_status)
select s.id, 'growth', 'active', 'waived' from public.salons s
 where s.id in ('c3c3c3c3-0000-4000-8000-000000000001', 'c3c3c3c3-0000-4000-8000-000000000002')
on conflict do nothing;

insert into public.users (id, salon_id, role, name, phone, phone_hash, active, auth_user_id) values
  ('c3c3c3c3-5555-4000-8000-0000000000a1', 'c3c3c3c3-0000-4000-8000-000000000001', 'owner',
   'Owner A', '9866600001', app.phone_hash('9866600001'), true, 'c3c3c3c3-aaaa-4000-8000-0000000000a1'),
  ('c3c3c3c3-5555-4000-8000-0000000000b1', 'c3c3c3c3-0000-4000-8000-000000000001', 'staff',
   'Stylist A', '9866600002', app.phone_hash('9866600002'), true, 'c3c3c3c3-aaaa-4000-8000-0000000000b1');

insert into public.customers (id, salon_id, auth_user_id, name, phone_hash) values
  ('c3c3c3c3-1111-4000-8000-0000000000c1', 'c3c3c3c3-0000-4000-8000-000000000001',
   'c3c3c3c3-aaaa-4000-8000-0000000000c1', 'Asha', app.phone_hash('9866600011')),
  ('c3c3c3c3-1111-4000-8000-0000000000c2', 'c3c3c3c3-0000-4000-8000-000000000001',
   'c3c3c3c3-aaaa-4000-8000-0000000000c2', 'Bhanu', app.phone_hash('9866600012'));

insert into public.staff (id, salon_id, name, active)
values ('c3c3c3c3-6666-4000-8000-000000000001', 'c3c3c3c3-0000-4000-8000-000000000001', 'Suresh', true);
insert into public.bookings (id, salon_id, customer_id, staff_id, starts_at, ends_at, status, total_paise)
values ('c3c3c3c3-7777-4000-8000-000000000001', 'c3c3c3c3-0000-4000-8000-000000000001',
        'c3c3c3c3-1111-4000-8000-0000000000c1', 'c3c3c3c3-6666-4000-8000-000000000001',
        now() + interval '3 days', now() + interval '3 days 1 hour', 'confirmed', 50000);

-- Either address of the join Worker (0130), and nothing that only looks like one.
select ok(app.banner_url_ok('c3c3c3c3-0000-4000-8000-000000000001',
  'https://join.craysalon.app/brand/banners/c3c3c3c3-0000-4000-8000-000000000001/' || repeat('e', 64) || '.webp'),
  'a banner on join.craysalon.app is accepted');
select ok(not app.banner_url_ok('c3c3c3c3-0000-4000-8000-000000000001',
  'https://join.craysalon.app.evil.example/brand/banners/c3c3c3c3-0000-4000-8000-000000000001/' || repeat('e', 64) || '.webp'),
  'a host that merely starts with the domain is not');

-- The owner of salon A.
select set_config('request.jwt.claims',
  '{"sub":"c3c3c3c3-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"c3c3c3c3-0000-4000-8000-000000000001"}', true);
set local role authenticated;

select is((public.save_salon_banner(null,
  'https://craysalon-join.crayoratech.workers.dev/brand/banners/c3c3c3c3-0000-4000-8000-000000000001/'
  || repeat('a', 64) || '.jpg', 'Diwali looks', 'book', true, null, null) ->> 'ok'),
  'true', 'the owner adds a banner from their own folder');
select is((public.save_salon_banner(null,
  'https://craysalon-join.crayoratech.workers.dev/brand/banners/c3c3c3c3-0000-4000-8000-000000000002/'
  || repeat('b', 64) || '.jpg', 'Not mine', 'none', true, null, null) ->> 'reason'),
  'image', 'but never an image from another salon''s folder');
select is((public.save_salon_banner(null, 'https://evil.example/x.jpg', 'Any', 'none', true, null, null)
  ->> 'reason'), 'image', 'nor any URL at all');
select is((public.save_salon_banner(null,
  'https://craysalon-join.crayoratech.workers.dev/brand/banners/c3c3c3c3-0000-4000-8000-000000000001/'
  || repeat('c', 64) || '.png', 'Later', 'none', false, null, null) ->> 'ok'),
  'true', 'a banner can be saved switched off');
select is((select count(*)::int from public.salon_banners), 2,
  'the owner sees every banner of the salon, to manage them');
select throws_ok(
  $q$insert into public.salon_banners (salon_id, image_url) values
     ('c3c3c3c3-0000-4000-8000-000000000001', 'https://x')$q$,
  '42501', NULL, 'nothing reaches the table except through save_salon_banner');
reset role;

-- A stylist cannot add one.
select set_config('request.jwt.claims',
  '{"sub":"c3c3c3c3-aaaa-4000-8000-0000000000b1","role":"authenticated","app_role":"staff",'
  '"salon_id":"c3c3c3c3-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select throws_ok(
  $q$select public.save_salon_banner(null, 'https://craysalon-join.crayoratech.workers.dev/brand/banners/c3c3c3c3-0000-4000-8000-000000000001/'
       || repeat('d', 64) || '.jpg', 'x', 'none', true, null, null)$q$,
  '42501', NULL, 'a stylist cannot add a banner');
reset role;

-- Asha, a customer of salon A.
select set_config('request.jwt.claims',
  '{"sub":"c3c3c3c3-aaaa-4000-8000-0000000000c1","role":"authenticated","app_role":"customer",'
  '"salon_id":"c3c3c3c3-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select is((select array_agg(title) from public.salon_banners), array['Diwali looks'],
  'a customer sees only the live banner');
select ok(public.my_start_code('c3c3c3c3-7777-4000-8000-000000000001') ~ '^[0-9]{4}$',
  'the customer sees the start code on a booking days away');
reset role;

-- Bhanu, another customer of the same salon.
select set_config('request.jwt.claims',
  '{"sub":"c3c3c3c3-aaaa-4000-8000-0000000000c2","role":"authenticated","app_role":"customer",'
  '"salon_id":"c3c3c3c3-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select is(public.my_start_code('c3c3c3c3-7777-4000-8000-000000000001'), null,
  'another customer gets no code for a booking that is not theirs');
reset role;

-- The owner, again: staff never read a code.
select set_config('request.jwt.claims',
  '{"sub":"c3c3c3c3-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"c3c3c3c3-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select throws_ok(
  $q$select public.my_start_code('c3c3c3c3-7777-4000-8000-000000000001')$q$,
  '42501', NULL, 'and the salon''s own people cannot read it at all');

select * from finish();
