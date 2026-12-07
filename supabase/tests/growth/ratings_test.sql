-- RELEASE GATE: ratings without gating, the referral cap, add-ons that fit (0128).
--
-- Never skipped, never deleted, never narrowed to pass.
--
--   * a customer rates their OWN visit, once; nobody else rates it for them
--   * EVERY rater is offered the public review link - the 2-star one too (no
--     review gating); a low rating ALSO reaches the owner privately
--   * the ask is sent once per visit, by constraint
--   * erasure takes the comment with the name
--   * past the referrer's monthly cap the friend is still welcomed, and the
--     referrer's share of that claim is 0
--   * an add-on is linked only to its own salon's services, by the owner or a
--     manager - never by a customer

select plan(19);

insert into auth.users (id) values
  ('c2c2c2c2-aaaa-4000-8000-00000000000a'),
  ('c2c2c2c2-aaaa-4000-8000-00000000000b'),
  ('c2c2c2c2-aaaa-4000-8000-00000000000e'),
  ('c2c2c2c2-aaaa-4000-8000-0000000000a1'),
  ('c2c2c2c2-aaaa-4000-8000-00000000000f');

insert into public.platform_admins (id, email, name, is_super, active)
values ('c2c2c2c2-aaaa-4000-8000-00000000000f', 'ratings@crayora.test', 'RT Op', true, true);

insert into public.salons (id, legal_name, display_name, join_code, status, timezone,
                           review_url, reward_rule, activated_by, activated_at)
values
  ('c2c2c2c2-0000-4000-8000-000000000001', 'RT Salon Ltd', 'RT Salon', 'CRAY-RTSAXN', 'active',
   'Asia/Kolkata', 'https://g.page/r/rt-salon/review',
   '{"referrer_paise": 10000, "referred_paise": 5000, "referrer_monthly_cap": 2}',
   'c2c2c2c2-aaaa-4000-8000-00000000000f', now()),
  ('c2c2c2c2-0000-4000-8000-000000000002', 'RT Other Ltd', 'RT Other', 'CRAY-RTXTHR', 'active',
   'Asia/Kolkata', null, '{}', 'c2c2c2c2-aaaa-4000-8000-00000000000f', now());

insert into public.subscriptions (salon_id, plan, status, setup_fee_status) values
  ('c2c2c2c2-0000-4000-8000-000000000001', 'pro', 'active', 'waived'),
  ('c2c2c2c2-0000-4000-8000-000000000002', 'pro', 'active', 'waived')
on conflict (salon_id) do update set plan = excluded.plan;

insert into public.users (id, salon_id, role, name, phone, phone_hash, active, auth_user_id)
values ('c2c2c2c2-2222-4000-8000-0000000000a1', 'c2c2c2c2-0000-4000-8000-000000000001', 'owner',
        'Owner', '+919733300021', app.phone_hash('9733300021'), true, 'c2c2c2c2-aaaa-4000-8000-0000000000a1');
insert into public.notification_tokens (salon_id, user_id, token, platform)
values ('c2c2c2c2-0000-4000-8000-000000000001', 'c2c2c2c2-2222-4000-8000-0000000000a1', 'tok-owner', 'android');

insert into public.customers (id, salon_id, auth_user_id, name, phone, phone_hash, is_minor)
values
  ('c2c2c2c2-1111-4000-8000-00000000000a', 'c2c2c2c2-0000-4000-8000-000000000001',
   'c2c2c2c2-aaaa-4000-8000-00000000000a', 'Asha', '9733300001', app.phone_hash('9733300001'), false),
  ('c2c2c2c2-1111-4000-8000-00000000000b', 'c2c2c2c2-0000-4000-8000-000000000001',
   'c2c2c2c2-aaaa-4000-8000-00000000000b', 'Bina', '9733300002', app.phone_hash('9733300002'), false),
  ('c2c2c2c2-1111-4000-8000-0000000000f1', 'c2c2c2c2-0000-4000-8000-000000000001', null,
   'Friend One', '9733300011', app.phone_hash('9733300011'), false),
  ('c2c2c2c2-1111-4000-8000-0000000000f2', 'c2c2c2c2-0000-4000-8000-000000000001', null,
   'Friend Two', '9733300012', app.phone_hash('9733300012'), false),
  ('c2c2c2c2-1111-4000-8000-00000000000e', 'c2c2c2c2-0000-4000-8000-000000000001',
   'c2c2c2c2-aaaa-4000-8000-00000000000e', 'Esha', '9733300005', app.phone_hash('9733300005'), false);

-- Asha's two visits: one done two hours ago, one yesterday afternoon.
insert into public.bookings (id, salon_id, customer_id, starts_at, ends_at, status) values
  ('c2c2c2c2-5555-4000-8000-000000000001', 'c2c2c2c2-0000-4000-8000-000000000001',
   'c2c2c2c2-1111-4000-8000-00000000000a', now() - interval '3 hours', now() - interval '2 hours', 'completed'),
  ('c2c2c2c2-5555-4000-8000-000000000002', 'c2c2c2c2-0000-4000-8000-000000000001',
   'c2c2c2c2-1111-4000-8000-00000000000a', now() - interval '21 hours', now() - interval '20 hours', 'completed');
insert into public.visits (id, salon_id, booking_id, customer_id, final_amount_paise, payment_status, completed_at)
values
  ('c2c2c2c2-6666-4000-8000-000000000001', 'c2c2c2c2-0000-4000-8000-000000000001',
   'c2c2c2c2-5555-4000-8000-000000000001', 'c2c2c2c2-1111-4000-8000-00000000000a', 50000, 'unpaid',
   now() - interval '2 hours'),
  ('c2c2c2c2-6666-4000-8000-000000000002', 'c2c2c2c2-0000-4000-8000-000000000001',
   'c2c2c2c2-5555-4000-8000-000000000002', 'c2c2c2c2-1111-4000-8000-00000000000a', 30000, 'unpaid',
   now() - interval '20 hours');

-- ---------------------------------------------------------------------------
-- Rating, as the customer
-- ---------------------------------------------------------------------------

select set_config('request.jwt.claims',
  '{"sub":"c2c2c2c2-aaaa-4000-8000-00000000000a","role":"authenticated","app_role":"customer",'
  '"salon_id":"c2c2c2c2-0000-4000-8000-000000000001","customer_id":"c2c2c2c2-1111-4000-8000-00000000000a"}',
  true);
set local role authenticated;
select is((public.my_rating_prompt() ->> 'visit_id'), 'c2c2c2c2-6666-4000-8000-000000000001',
  'the home asks about the latest visit not yet rated');
select is((public.rate_visit('c2c2c2c2-6666-4000-8000-000000000001', 5, 'Lovely cut') ->> 'review_url'),
  'https://g.page/r/rt-salon/review',
  'a 5-star rater is offered the public review link');
select is((public.rate_visit('c2c2c2c2-6666-4000-8000-000000000002', 2, 'Waited 40 minutes') ->> 'review_url'),
  'https://g.page/r/rt-salon/review',
  'and so is a 2-star rater - the link is never only for the happy (no review gating)');
select is((public.rate_visit('c2c2c2c2-6666-4000-8000-000000000001', 1, null) ->> 'reason'), 'already_rated',
  'a visit is rated once');
select is(public.my_rating_prompt(), null::jsonb,
  'and with both rated, the home stops asking');
reset role;

select is((select count(*)::int from public.notifications
            where purpose = 'staff_low_rating' and user_id = 'c2c2c2c2-2222-4000-8000-0000000000a1'), 1,
  'the low rating ALSO reached the owner privately; the 5-star one did not');

-- Bina cannot rate Asha's visit; the owner cannot rate at all.
select set_config('request.jwt.claims',
  '{"sub":"c2c2c2c2-aaaa-4000-8000-00000000000b","role":"authenticated","app_role":"customer",'
  '"salon_id":"c2c2c2c2-0000-4000-8000-000000000001","customer_id":"c2c2c2c2-1111-4000-8000-00000000000b"}',
  true);
set local role authenticated;
select is((public.rate_visit('c2c2c2c2-6666-4000-8000-000000000001', 1, null) ->> 'reason'), 'not_found',
  'another customer''s visit reads as one that does not exist');
select is((select count(*)::int from public.visit_ratings), 0,
  'and a customer sees no one else''s ratings');
reset role;

select set_config('request.jwt.claims',
  '{"sub":"c2c2c2c2-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"c2c2c2c2-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select throws_ok($q$select public.rate_visit('c2c2c2c2-6666-4000-8000-000000000001', 5, null)$q$,
  '42501', NULL, 'nobody rates on a customer''s behalf - not even the owner');
select is((public.rating_summary(90) ->> 'average')::numeric, 3.5,
  'the owner sees the average');
select is((public.set_review_url('http://not-https.example') ->> 'reason'), 'bad_url',
  'the review link must be https');
reset role;

-- ---------------------------------------------------------------------------
-- The ask, once per visit
-- ---------------------------------------------------------------------------

delete from public.visit_ratings;
update public.salons set timezone = (
  select name from pg_timezone_names
   where name like '%/%' and extract(hour from now() at time zone name) between 12 and 19
   order by name limit 1)
 where id = 'c2c2c2c2-0000-4000-8000-000000000001';
select is((app.queue_rating_prompts('c2c2c2c2-0000-4000-8000-000000000001') ->> 'queued')::int, 2,
  'both unrated visits are asked about');
select is((app.queue_rating_prompts('c2c2c2c2-0000-4000-8000-000000000001') ->> 'queued')::int, 0,
  'and ONCE per visit - the next minute''s scan asks nothing');

-- ---------------------------------------------------------------------------
-- Erasure
-- ---------------------------------------------------------------------------

insert into public.visit_ratings (salon_id, visit_id, customer_id, stars, comment)
values ('c2c2c2c2-0000-4000-8000-000000000001', 'c2c2c2c2-6666-4000-8000-000000000001',
        'c2c2c2c2-1111-4000-8000-00000000000a', 4, 'Ask for Meera');
update public.customers set anonymised_at = now() where id = 'c2c2c2c2-1111-4000-8000-00000000000a';
select is((select comment from public.visit_ratings where visit_id = 'c2c2c2c2-6666-4000-8000-000000000001'),
  null::text, 'erasure takes the comment with the name; the stars stay in the salon''s average');

-- ---------------------------------------------------------------------------
-- The referral cap
-- ---------------------------------------------------------------------------

-- Esha has already earned twice this month - the cap.
insert into public.referrals (salon_id, referrer_id, referred_customer_id, code, status, reward_paise, claimed_at)
values
  ('c2c2c2c2-0000-4000-8000-000000000001', 'c2c2c2c2-1111-4000-8000-00000000000e',
   'c2c2c2c2-1111-4000-8000-0000000000f1', 'ESHAR1', 'pending_visit', 10000, now()),
  ('c2c2c2c2-0000-4000-8000-000000000001', 'c2c2c2c2-1111-4000-8000-00000000000e',
   'c2c2c2c2-1111-4000-8000-0000000000f2', 'ESHAR2', 'pending_visit', 10000, now()),
  ('c2c2c2c2-0000-4000-8000-000000000001', 'c2c2c2c2-1111-4000-8000-00000000000e',
   null, 'ESHAREF', 'invited', 0, null);

select set_config('request.jwt.claims',
  '{"sub":"c2c2c2c2-aaaa-4000-8000-00000000000b","role":"authenticated","app_role":"customer",'
  '"salon_id":"c2c2c2c2-0000-4000-8000-000000000001","customer_id":"c2c2c2c2-1111-4000-8000-00000000000b"}',
  true);
set local role authenticated;
select is(public.claim_referral('esharef') - 'status',
  '{"ok": true, "referred_paise": 5000, "referrer_capped": true}'::jsonb,
  'past the cap, the friend is still welcomed - and told plainly the referrer is capped');
reset role;
select is((select reward_paise from public.referrals
            where referred_customer_id = 'c2c2c2c2-1111-4000-8000-00000000000b'), 0::bigint,
  'and the referrer''s share of THIS claim is fixed at 0 - nothing promised is taken back later');

-- ---------------------------------------------------------------------------
-- Add-ons that fit
-- ---------------------------------------------------------------------------

insert into public.services (id, salon_id, name, price_paise, duration_minutes) values
  ('c2c2c2c2-3333-4000-8000-000000000001', 'c2c2c2c2-0000-4000-8000-000000000001', 'Haircut', 30000, 30),
  ('c2c2c2c2-3333-4000-8000-000000000002', 'c2c2c2c2-0000-4000-8000-000000000002', 'Other''s cut', 30000, 30);
insert into public.add_ons (id, salon_id, name, price_paise)
values ('c2c2c2c2-7777-4000-8000-000000000001', 'c2c2c2c2-0000-4000-8000-000000000001', 'Head massage', 10000);

select throws_ok($q$insert into public.service_addons (salon_id, service_id, add_on_id)
  values ('c2c2c2c2-0000-4000-8000-000000000001', 'c2c2c2c2-3333-4000-8000-000000000002',
          'c2c2c2c2-7777-4000-8000-000000000001')$q$,
  '23514', NULL, 'a link cannot name another salon''s service, however it is written');

select set_config('request.jwt.claims',
  '{"sub":"c2c2c2c2-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"c2c2c2c2-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select is(public.set_add_on_services('c2c2c2c2-7777-4000-8000-000000000001',
            array['c2c2c2c2-3333-4000-8000-000000000001', 'c2c2c2c2-3333-4000-8000-000000000002']::uuid[])
            -> 'service_ids',
  '["c2c2c2c2-3333-4000-8000-000000000001"]'::jsonb,
  'the owner links an add-on to their own services; another salon''s id is dropped');
reset role;

select set_config('request.jwt.claims',
  '{"sub":"c2c2c2c2-aaaa-4000-8000-00000000000b","role":"authenticated","app_role":"customer",'
  '"salon_id":"c2c2c2c2-0000-4000-8000-000000000001","customer_id":"c2c2c2c2-1111-4000-8000-00000000000b"}',
  true);
set local role authenticated;
select throws_ok($q$select public.set_add_on_services('c2c2c2c2-7777-4000-8000-000000000001', '{}')$q$,
  '42501', NULL, 'a customer cannot change which services an add-on goes with');
reset role;

select * from finish();
