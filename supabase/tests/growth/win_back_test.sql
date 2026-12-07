-- RELEASE GATE: win-back, who is due, and what earns (0127).
--
-- Never skipped, never deleted, never narrowed to pass.
--
--   * only the owner words the win-back offer, and only on a plan that has it
--   * ONE push per lapse (a constraint, not a check), 11 am-7 pm salon time,
--     only with the offers consent - never a child, never someone with a
--     booking already made, never someone whose own usual gap is longer
--   * a customer who comes back and lapses again is a new lapse
--   * the due list is the owner's and the manager's, of their own salon only
--   * the insights are a Growth/Pro feature, refused by the server on Starter

select plan(19);

insert into auth.users (id) values
  ('b1b1b1b1-aaaa-4000-8000-00000000000a'),
  ('b1b1b1b1-aaaa-4000-8000-0000000000a1'),
  ('b1b1b1b1-aaaa-4000-8000-0000000000a2'),
  ('b1b1b1b1-aaaa-4000-8000-0000000000b1'),
  ('b1b1b1b1-aaaa-4000-8000-00000000000f');

insert into public.platform_admins (id, email, name, is_super, active)
values ('b1b1b1b1-aaaa-4000-8000-00000000000f', 'winback@crayora.test', 'WB Op', true, true);

insert into public.salons (id, legal_name, display_name, join_code, status, timezone,
                           default_reminder_cycle_days, activated_by, activated_at)
values
  ('b1b1b1b1-0000-4000-8000-000000000001', 'WB Salon Ltd', 'WB Salon', 'CRAY-WBSAXN', 'active',
   'Asia/Kolkata', 30, 'b1b1b1b1-aaaa-4000-8000-00000000000f', now()),
  ('b1b1b1b1-0000-4000-8000-000000000002', 'Other Salon Ltd', 'Other Salon', 'CRAY-WBXTHR', 'active',
   'Asia/Kolkata', 30, 'b1b1b1b1-aaaa-4000-8000-00000000000f', now());

insert into public.subscriptions (salon_id, plan, status, setup_fee_status) values
  ('b1b1b1b1-0000-4000-8000-000000000001', 'growth', 'active', 'waived'),
  ('b1b1b1b1-0000-4000-8000-000000000002', 'growth', 'active', 'waived')
on conflict (salon_id) do update set plan = excluded.plan;

insert into public.users (id, salon_id, role, name, phone, phone_hash, active, auth_user_id)
values
  ('b1b1b1b1-2222-4000-8000-0000000000a1', 'b1b1b1b1-0000-4000-8000-000000000001', 'owner',
   'Owner', '+919722200021', app.phone_hash('9722200021'), true, 'b1b1b1b1-aaaa-4000-8000-0000000000a1'),
  ('b1b1b1b1-2222-4000-8000-0000000000a2', 'b1b1b1b1-0000-4000-8000-000000000001', 'manager',
   'Manager', '+919722200022', app.phone_hash('9722200022'), true, 'b1b1b1b1-aaaa-4000-8000-0000000000a2'),
  ('b1b1b1b1-2222-4000-8000-0000000000b1', 'b1b1b1b1-0000-4000-8000-000000000002', 'owner',
   'Other Owner', '+919722200031', app.phone_hash('9722200031'), true, 'b1b1b1b1-aaaa-4000-8000-0000000000b1');

-- The customers, by what each one is for.
insert into public.customers (id, salon_id, auth_user_id, name, phone, phone_hash, is_minor, last_visit_at)
values
  -- Lapsed 90 days, said yes to offers.
  ('b1b1b1b1-1111-4000-8000-00000000000a', 'b1b1b1b1-0000-4000-8000-000000000001',
   'b1b1b1b1-aaaa-4000-8000-00000000000a', 'Asha', '9722200001', app.phone_hash('9722200001'), false,
   now() - interval '90 days'),
  -- Lapsed 90 days, no consent.
  ('b1b1b1b1-1111-4000-8000-00000000000b', 'b1b1b1b1-0000-4000-8000-000000000001', null,
   'Bhanu', '9722200002', app.phone_hash('9722200002'), false, now() - interval '90 days'),
  -- A child, lapsed.
  ('b1b1b1b1-1111-4000-8000-00000000000c', 'b1b1b1b1-0000-4000-8000-000000000001', null,
   'Chotu', '9722200003', app.phone_hash('9722200003'), true, now() - interval '90 days'),
  -- Lapsed, but has already booked.
  ('b1b1b1b1-1111-4000-8000-00000000000d', 'b1b1b1b1-0000-4000-8000-000000000001', null,
   'Dev', '9722200004', app.phone_hash('9722200004'), false, now() - interval '90 days'),
  -- Due in about five days.
  ('b1b1b1b1-1111-4000-8000-00000000000e', 'b1b1b1b1-0000-4000-8000-000000000001', null,
   'Esha', '9722200005', app.phone_hash('9722200005'), false, now() - interval '25 days'),
  -- 90 days, but her own usual gap is 50 days: not lapsed until 100.
  ('b1b1b1b1-1111-4000-8000-00000000001f', 'b1b1b1b1-0000-4000-8000-000000000001', null,
   'Farah', '9722200006', app.phone_hash('9722200006'), false, now() - interval '90 days'),
  -- Came in two days ago.
  ('b1b1b1b1-1111-4000-8000-000000000020', 'b1b1b1b1-0000-4000-8000-000000000001', null,
   'Gita', '9722200007', app.phone_hash('9722200007'), false, now() - interval '2 days'),
  -- Overdue by five days: due, not lapsed.
  ('b1b1b1b1-1111-4000-8000-000000000021', 'b1b1b1b1-0000-4000-8000-000000000001', null,
   'Hari', '9722200008', app.phone_hash('9722200008'), false, now() - interval '35 days'),
  -- Left over a year ago.
  ('b1b1b1b1-1111-4000-8000-000000000022', 'b1b1b1b1-0000-4000-8000-000000000001', null,
   'Ivan', '9722200009', app.phone_hash('9722200009'), false, now() - interval '400 days');

insert into public.consents (salon_id, customer_id, purpose, granted, source)
values ('b1b1b1b1-0000-4000-8000-000000000001', 'b1b1b1b1-1111-4000-8000-00000000000a',
        'promotional', true, 'app');

insert into public.services (id, salon_id, name, price_paise, duration_minutes)
values ('b1b1b1b1-3333-4000-8000-000000000001', 'b1b1b1b1-0000-4000-8000-000000000001',
        'Haircut', 50000, 30);
insert into public.customer_service_intervals (salon_id, customer_id, service_id, median_days, sample_n)
values ('b1b1b1b1-0000-4000-8000-000000000001', 'b1b1b1b1-1111-4000-8000-00000000001f',
        'b1b1b1b1-3333-4000-8000-000000000001', 50, 3);

insert into public.staff (id, salon_id, name)
values ('b1b1b1b1-4444-4000-8000-000000000001', 'b1b1b1b1-0000-4000-8000-000000000001', 'Meera');

insert into public.bookings (id, salon_id, customer_id, staff_id, starts_at, ends_at, status)
values
  -- Dev's booking, the day after tomorrow.
  ('b1b1b1b1-5555-4000-8000-000000000001', 'b1b1b1b1-0000-4000-8000-000000000001',
   'b1b1b1b1-1111-4000-8000-00000000000d', 'b1b1b1b1-4444-4000-8000-000000000001',
   now() + interval '2 days', now() + interval '2 days 30 minutes', 'confirmed'),
  -- Gita's haircut, done two days ago.
  ('b1b1b1b1-5555-4000-8000-000000000002', 'b1b1b1b1-0000-4000-8000-000000000001',
   'b1b1b1b1-1111-4000-8000-000000000020', 'b1b1b1b1-4444-4000-8000-000000000001',
   now() - interval '2 days', now() - interval '2 days' + interval '30 minutes', 'completed');
insert into public.booking_items (salon_id, booking_id, kind, ref_id, name_snapshot, price_paise, duration_minutes)
values ('b1b1b1b1-0000-4000-8000-000000000001', 'b1b1b1b1-5555-4000-8000-000000000002', 'service',
        'b1b1b1b1-3333-4000-8000-000000000001', 'Haircut', 50000, 30);
insert into public.visits (salon_id, booking_id, customer_id, staff_id, final_amount_paise, tip_paise,
                           payment_status, completed_at)
values ('b1b1b1b1-0000-4000-8000-000000000001', 'b1b1b1b1-5555-4000-8000-000000000002',
        'b1b1b1b1-1111-4000-8000-000000000020', 'b1b1b1b1-4444-4000-8000-000000000001',
        50000, 5000, 'unpaid', now() - interval '2 days');

-- ---------------------------------------------------------------------------
-- Who may set it
-- ---------------------------------------------------------------------------

select set_config('request.jwt.claims',
  '{"sub":"b1b1b1b1-aaaa-4000-8000-0000000000a2","role":"authenticated","app_role":"manager",'
  '"salon_id":"b1b1b1b1-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select throws_ok($q$select public.set_win_back('20% off', 60)$q$, '42501', NULL,
  'only the owner words the win-back offer');
reset role;

select set_config('request.jwt.claims',
  '{"sub":"b1b1b1b1-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"b1b1b1b1-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select is((public.set_win_back('20% off', 10) ->> 'reason'), 'days',
  'a lapse shorter than 30 days is refused - that is a reminder, not a win-back');
select is((public.set_win_back('20% off', 60) ->> 'ok'), 'true',
  'the owner words it on a Growth plan');
reset role;

-- ---------------------------------------------------------------------------
-- The scan
-- ---------------------------------------------------------------------------

update public.salons set timezone = (
  select name from pg_timezone_names
   where name like '%/%' and extract(hour from now() at time zone name) between 1 and 8
   order by name limit 1)
 where id = 'b1b1b1b1-0000-4000-8000-000000000001';
select is((app.queue_win_backs('b1b1b1b1-0000-4000-8000-000000000001') ->> 'queued')::int, 0,
  'no win-back before 11 am salon time');

update public.salons set timezone = (
  select name from pg_timezone_names
   where name like '%/%' and extract(hour from now() at time zone name) between 12 and 17
   order by name limit 1)
 where id = 'b1b1b1b1-0000-4000-8000-000000000001';
select is((app.queue_win_backs('b1b1b1b1-0000-4000-8000-000000000001') ->> 'queued')::int, 2,
  'in the afternoon: the two lapsed adults - not the child, not Dev who has booked, not Farah whose gap is longer, not Ivan who left a year ago');
select is((app.queue_win_backs('b1b1b1b1-0000-4000-8000-000000000001') ->> 'queued')::int, 0,
  'and ONCE per lapse - the next minute''s scan sends nothing (a constraint, not a check)');

select results_eq(
  $q$select customer_id, status::text from public.notifications
      where purpose = 'win_back' order by customer_id$q$,
  $q$values ('b1b1b1b1-1111-4000-8000-00000000000a'::uuid, 'pending'),
            ('b1b1b1b1-1111-4000-8000-00000000000b'::uuid, 'suppressed')$q$,
  'Asha, who said yes to offers, gets it; Bhanu, who did not, does not');

select matches(
  (select app.render_template(salon_id, template_key, 'en', 'push', params) from public.notifications
    where purpose = 'win_back' and customer_id = 'b1b1b1b1-1111-4000-8000-00000000000a'
    order by created_at limit 1),
  '^💜 We miss you, Asha! Come back to WB Salon: 20% off on your next visit\. Book in the app ✨$',
  'it reads as a sentence, in the owner''s words');

-- Asha came back, and lapsed again: a new lapse, a new message.
update public.customers set last_visit_at = now() - interval '80 days'
 where id = 'b1b1b1b1-1111-4000-8000-00000000000a';
select is((app.queue_win_backs('b1b1b1b1-0000-4000-8000-000000000001') ->> 'queued')::int, 1,
  'a customer who returned and lapsed again is a new lapse');

-- ---------------------------------------------------------------------------
-- Who is due
-- ---------------------------------------------------------------------------

select set_config('request.jwt.claims',
  '{"sub":"b1b1b1b1-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"b1b1b1b1-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select results_eq(
  $q$select name, state from public.due_customers() order by name$q$,
  $q$values ('Asha', 'lapsed'), ('Bhanu', 'lapsed'), ('Chotu', 'lapsed'), ('Esha', 'soon'),
            ('Farah', 'lapsed'), ('Hari', 'due')$q$,
  'the due list: due, soon and lapsed - never someone who has booked, came in this week, or left a year ago');
select is((select name from public.due_customers() limit 1), 'Hari',
  'the overdue come first - the ones a phone call can still win');
reset role;

select set_config('request.jwt.claims',
  '{"sub":"b1b1b1b1-aaaa-4000-8000-00000000000a","role":"authenticated","app_role":"customer",'
  '"salon_id":"b1b1b1b1-0000-4000-8000-000000000001","customer_id":"b1b1b1b1-1111-4000-8000-00000000000a"}',
  true);
set local role authenticated;
select throws_ok($q$select * from public.due_customers()$q$, '42501', NULL,
  'a customer never sees the due list');
reset role;

select set_config('request.jwt.claims',
  '{"sub":"b1b1b1b1-aaaa-4000-8000-0000000000b1","role":"authenticated","app_role":"owner",'
  '"salon_id":"b1b1b1b1-0000-4000-8000-000000000002"}', true);
set local role authenticated;
select is((select count(*)::int from public.due_customers()), 0,
  'another salon''s owner sees none of this salon''s customers');
reset role;

-- ---------------------------------------------------------------------------
-- What earns
-- ---------------------------------------------------------------------------

select set_config('request.jwt.claims',
  '{"sub":"b1b1b1b1-aaaa-4000-8000-0000000000a2","role":"authenticated","app_role":"manager",'
  '"salon_id":"b1b1b1b1-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select is(public.owner_insights(30) -> 'by_stylist' -> 0,
  '{"name":"Meera","visits":1,"revenue_paise":50000,"tips_paise":5000}'::jsonb,
  'revenue and tips by stylist');
select is((public.owner_insights(30) -> 'win_back' ->> 'sent')::int, 3,
  'and the win-backs sent, for the number that pays for the plan');
reset role;

-- ---------------------------------------------------------------------------
-- Starter
-- ---------------------------------------------------------------------------

update public.subscriptions set plan = 'starter' where salon_id = 'b1b1b1b1-0000-4000-8000-000000000001';

select set_config('request.jwt.claims',
  '{"sub":"b1b1b1b1-aaaa-4000-8000-0000000000a1","role":"authenticated","app_role":"owner",'
  '"salon_id":"b1b1b1b1-0000-4000-8000-000000000001"}', true);
set local role authenticated;
select throws_ok($q$select public.owner_insights(30)$q$, 'P0001', 'not_in_plan: insights',
  'Starter: the insights are refused by the server, not just hidden');
select is((public.set_win_back('20% off', 60) ->> 'reason'), 'not_in_plan',
  'Starter: win-back cannot be switched on');
select is((public.set_win_back(null, 60) ->> 'ok'), 'true',
  'but switching it off works on every plan');
reset role;

update public.salons set win_back_offer = 'left over from Growth'
 where id = 'b1b1b1b1-0000-4000-8000-000000000001';
update public.customers set last_visit_at = now() - interval '70 days'
 where id = 'b1b1b1b1-1111-4000-8000-00000000000a';
select is((app.queue_win_backs('b1b1b1b1-0000-4000-8000-000000000001') ->> 'queued')::int, 0,
  'and a Starter salon''s customers are sent no win-back, whatever is left in the offer');

select * from finish();
