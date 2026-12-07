-- RELEASE GATE: one salon's whole life, through the real functions, in the
-- order people use them (feature test plan, 7 Dec 2026, channel A).
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- Every other gate checks one property with hand-made rows. This one makes
-- nothing by hand that a function can make: the console provisions the salon,
-- the owner signs in through the staff door, the customer joins with the code
-- and an OTP, the booking comes from available_slots, the money from the
-- ledger. A step that only works with hand-made rows fails here.

select plan(233);

create temp table j (k text primary key, v text);
grant select, insert, update on j to public;
create function pg_temp.g(p text) returns text language sql stable as $$ select v from j where k = p $$;
create function pg_temp.u(p text) returns uuid language sql stable as $$ select v::uuid from j where k = p $$;
create function pg_temp.put(p text, x text) returns text language sql as $$
  insert into j values (p, x) on conflict (k) do update set v = excluded.v returning v $$;

-- Real claims, from the real hook, for an account.
create function pg_temp.as_user(p_auth uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    (public.custom_access_token_hook(jsonb_build_object('user_id', p_auth,
       'claims', jsonb_build_object('sub', p_auth, 'role', 'authenticated'))) -> 'claims')::text, true);
$$;

-- A login exactly as the app and the Edge Functions run it: the code is
-- resolved and the join started (anon), otp-send begins and records the
-- challenge, otp-verify counts the attempt, picks the door, completes, links
-- a first account, finishes the login and records the declared age.
create function pg_temp.login(p_phone text, p_as text, p_auth uuid,
                              p_consents jsonb default '{}'::jsonb, p_age jsonb default null)
returns jsonb language plpgsql as $$
declare b jsonb; v uuid; c jsonb; f jsonb; who uuid;
begin
  b := public.otp_begin(p_phone, 'journey-' || p_phone || '-' || p_as);
  if not coalesce((b ->> 'ok')::boolean, false) then return b; end if;
  v := public.otp_record_challenge(p_phone, (b ->> 'salon_id')::uuid,
                                   'tf-' || p_phone || p_as || random()::text, 'platform');
  perform public.otp_attempt(v);
  perform public.otp_choose_role(v, p_as);
  c := public.otp_complete(v);
  who := coalesce((c ->> 'auth_user_id')::uuid, p_auth);
  if c ->> 'auth_user_id' is null then
    insert into auth.users (id) values (who) on conflict do nothing;
    perform public.otp_link_identity(v, who);
  end if;
  f := public.otp_finish_login(v, who, p_consents);
  if p_age is not null and coalesce((f ->> 'ok')::boolean, false) and f ->> 'outcome' <> 'staff' then
    f := f || jsonb_build_object('age', public.record_age_declaration(who, p_age));
  end if;
  return f || jsonb_build_object('auth_user_id', who);
end $$;

-- The operator.
insert into auth.users (id) values ('e2e00000-aaaa-4000-8000-00000000000f');
insert into public.platform_admins (id, email, name, is_super, active)
values ('e2e00000-aaaa-4000-8000-00000000000f', 'journey-op@crayora.test', 'Journey Op', true, true);
select pg_temp.put('op', 'e2e00000-aaaa-4000-8000-00000000000f');

-- ===========================================================================
-- A1  Console onboarding
-- ===========================================================================

select pg_temp.put('prov', app_admin.provision_salon(pg_temp.u('op'),
  'Studio Nine Private Limited', 'Studio Nine', 'Sunita Rao', '9877700001', 'growth', 0,
  '9877700009', 'hello@studionine.example', '12 MG Road, Bengaluru', null)::text);
select pg_temp.put('salon', pg_temp.g('prov')::jsonb ->> 'salon_id');
select pg_temp.put('code', pg_temp.g('prov')::jsonb ->> 'join_code');

select is((select status::text from public.salons where id = pg_temp.u('salon')), 'setup',
  'A1 a provisioned salon starts in setup');
select ok(pg_temp.g('code') ~ '^CRAY-[A-Z0-9]{6}$', 'A1 and has a join code');

select is(app_admin.publish_branding(pg_temp.u('op'), pg_temp.u('salon'),
  '{"displayName":"Studio Nine","brand":{"light":{"primary":"#1f6f5c"}},"resolved":{"light":{"color":{"primary":"#1f6f5c","onPrimary":"#ffffff","surface":"#fcfcfb","textPrimary":"#1a1a19"},"radius":{"base":12}},"dark":{"color":{"primary":"#3fbf9f","onPrimary":"#1a1a19","surface":"#1a1a19","textPrimary":"#ffffff"},"radius":{"base":12}}}}'::jsonb),
  1, 'A1 branding publishes as version 1');

select lives_ok(format($q$select app_admin.set_salon_rules(%L, %L,
  '{"wallet_rule":{"topup_paise":50000,"bonus_paise":5000,"min_topup_paise":50000},"reward_rule":{"referrer_paise":10000,"referred_paise":5000}}'::jsonb)$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 rules save');
select lives_ok(format($q$select app_admin.set_grievance_contact(%L, %L, 'Sunita Rao', 'privacy@studionine.example', null)$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 the privacy contact saves');
select lives_ok(format($q$select app_admin.set_salon_gst(%L, %L, '29ABCDE1234F1Z5', 1800, 'registered')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 GST saves');
select lives_ok(format($q$select app_admin.set_review_url(%L, %L, 'https://g.page/r/studionine/review')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 the review link saves');
select lives_ok(format($q$select app_admin.set_messaging_identity(%L, %L, 'STNINE', null, 'not_started')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 the messaging identity saves');
select lives_ok(format($q$select app_admin.set_integration_secret(%L, %L, 'razorpay',
  '{"key_secret":"journey-secret","webhook_secret":"journey-hook"}', 'rzp_test_' || 'Journey12345')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 the Razorpay keys save');

select pg_temp.put('svc_cut', app_admin.upsert_service(pg_temp.u('op'), pg_temp.u('salon'), null,
  'Haircut', 50000, 30, 'Hair', 30)::text);
select pg_temp.put('svc_facial', app_admin.upsert_service(pg_temp.u('op'), pg_temp.u('salon'), null,
  'Facial', 120000, 60, 'Skin', 45)::text);
select pg_temp.put('addon_massage', app_admin.upsert_add_on(pg_temp.u('op'), pg_temp.u('salon'), null,
  'Head massage', 20000, 15)::text);
select pg_temp.put('addon_mask', app_admin.upsert_add_on(pg_temp.u('op'), pg_temp.u('salon'), null,
  'Face mask', 30000, 10)::text);
select lives_ok(format($q$select app_admin.set_service_add_on(%L, %L, %L, %L, true)$q$,
  pg_temp.g('op'), pg_temp.g('salon'), pg_temp.g('svc_cut'), pg_temp.g('addon_massage')),
  'A1 head massage goes with a haircut');
select lives_ok(format($q$select app_admin.set_service_add_on(%L, %L, %L, %L, true)$q$,
  pg_temp.g('op'), pg_temp.g('salon'), pg_temp.g('svc_facial'), pg_temp.g('addon_mask')),
  'A1 a face mask goes with a facial');
select pg_temp.put('suresh', app_admin.upsert_staff(pg_temp.u('op'), pg_temp.u('salon'), null, 'Suresh')::text);
select pg_temp.put('priya', app_admin.upsert_staff(pg_temp.u('op'), pg_temp.u('salon'), null, 'Priya')::text);
select is((select count(*)::int from public.services where salon_id = pg_temp.u('salon') and active), 2,
  'A1 two services in the menu');

select throws_ok(format($q$select app_admin.activate_salon(%L, %L, 'go live')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'P0001', null,
  'A1 activation is refused before the first payment');
select lives_ok(format($q$select app_admin.set_billing(%L, %L, 'growth', 899900, current_date, 'first month')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 billing sets');
select is((select monthly_price_paise from public.plans where code = 'growth'),
          (select monthly_price_paise from public.subscriptions where salon_id = pg_temp.u('salon')),
  'A1 the subscription price is the plan''s');
select lives_ok(format($q$select app_admin.record_setup_fee(%L, %L, 'waived', 'no setup fee')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 the setup fee is waived');
select lives_ok(format($q$select app_admin.record_subscription_payment(%L, %L, 899900, 1, 'UPI 4471', current_date)$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 the first month is recorded');
select lives_ok(format($q$select app_admin.activate_salon(%L, %L, 'go live')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A1 the salon activates');
select is((select status::text from public.salons where id = pg_temp.u('salon')), 'active', 'A1 and is active');
select ok((select count(*) from public.audit_log where salon_id = pg_temp.u('salon')) >= 12,
  'A1 every console step is audited');

-- ===========================================================================
-- A2  The owner signs in and sets the salon up
-- ===========================================================================

set local role anon;
select is(public.resolve_join_code(pg_temp.g('code'), 'journey-device') ->> 'salon_id', pg_temp.g('salon'),
  'A2 the owner''s app resolves the salon code before login');
select ok(public.start_join(pg_temp.g('code'), '9877700001', 'journey-device') is not null, 'A2 and starts the join');
reset role;
select pg_temp.put('owner_login', pg_temp.login('9877700001', 'staff', 'e2e00000-aaaa-4000-8000-0000000000a1')::text);
select is(pg_temp.g('owner_login')::jsonb ->> 'outcome', 'staff', 'A2 the owner signs in through the staff door');
select pg_temp.put('owner', 'e2e00000-aaaa-4000-8000-0000000000a1');

select pg_temp.as_user(pg_temp.u('owner'));
select is(current_setting('request.jwt.claims')::jsonb ->> 'app_role', 'owner', 'A2 with the owner''s role');
set local role authenticated;

select is(public.my_salon_id(), pg_temp.u('salon'), 'A2 the owner''s session is the salon''s');
select is((public.my_branding() ->> 'version')::int, 1, 'A2 the owner reads the published branding');

select is(public.set_staff_week(pg_temp.u('suresh'),
  '[{"day":1,"starts":"10:00","ends":"19:00"},{"day":2,"starts":"10:00","ends":"19:00"},
    {"day":3,"starts":"10:00","ends":"19:00"},{"day":4,"starts":"10:00","ends":"19:00"},
    {"day":5,"starts":"10:00","ends":"19:00"},{"day":6,"starts":"10:00","ends":"19:00"},
    {"day":0,"starts":"10:00","ends":"14:00"}]'::jsonb) ->> 'ok', 'true', 'A2 the owner sets Suresh''s week');

select pg_temp.put('off', public.add_time_off(pg_temp.u('priya'),
  (current_date + 20)::timestamptz, (current_date + 21)::timestamptz, 'Leave')::text);
select is(pg_temp.g('off')::jsonb ->> 'ok', 'true', 'A2 Priya''s leave is added');
select is(public.remove_time_off((pg_temp.g('off')::jsonb ->> 'id')::uuid) ->> 'ok', 'true', 'A2 and removed');

select is(public.set_bonus_expiry(90) ->> 'ok', 'true', 'A2 bonus expiry 90 days');
select is(public.set_birthday_offer('20% off any service in your birthday month') ->> 'ok', 'true', 'A2 the birthday offer saves');
select is(public.set_win_back('Rs 100 off your next visit', 60) ->> 'ok', 'true', 'A2 the win-back offer saves');
select is(public.set_review_url('https://g.page/r/studionine/review') ->> 'ok', 'true', 'A2 the owner saves the review link');
select is(public.set_add_on_services(pg_temp.u('addon_massage'),
  array[pg_temp.u('svc_cut'), pg_temp.u('svc_facial')]) ->> 'ok', 'true', 'A2 head massage now goes with both');

select pg_temp.put('banner', public.save_salon_banner(null,
  'https://craysalon-join.crayoratech.workers.dev/brand/banners/' || pg_temp.g('salon') || '/' || repeat('a', 64) || '.jpg',
  'Winter looks', 'book', true, null, null)::text);
select is(pg_temp.g('banner')::jsonb ->> 'ok', 'true', 'A2 the owner adds a banner');
select pg_temp.put('banner2', public.save_salon_banner(null,
  'https://craysalon-join.crayoratech.workers.dev/brand/banners/' || pg_temp.g('salon') || '/' || repeat('b', 64) || '.jpg',
  'Bridal', 'none', true, null, null)::text);
select is(public.move_salon_banner((pg_temp.g('banner2')::jsonb ->> 'id')::uuid, -1) ->> 'ok', 'true', 'A2 moves one up');
select is(public.delete_salon_banner((pg_temp.g('banner2')::jsonb ->> 'id')::uuid) ->> 'ok', 'true', 'A2 and deletes it');

reset role;

-- ===========================================================================
-- A3  Team logins and who may do what
-- ===========================================================================

select pg_temp.as_user(pg_temp.u('owner'));
set local role authenticated;
select pg_temp.put('mgr_begin', public.staff_login_begin('Meena', '9877700002', 'manager')::text);
select pg_temp.put('sty_begin', public.staff_login_begin('Ravi', '9877700003', 'staff')::text);
select is(pg_temp.g('mgr_begin')::jsonb ->> 'ok', 'true', 'A3 the owner starts adding a manager');
reset role;
select is(public.staff_login_record((pg_temp.g('mgr_begin')::jsonb ->> 'challenge_id')::uuid, 'tf-mgr'), true,
  'A3 staff-login records the code it sent');
select is(public.staff_login_attempt((pg_temp.g('mgr_begin')::jsonb ->> 'challenge_id')::uuid, pg_temp.u('owner')) ->> 'ok',
  'true', 'A3 the owner''s attempt is counted');
select is(public.staff_login_complete((pg_temp.g('mgr_begin')::jsonb ->> 'challenge_id')::uuid, pg_temp.u('owner')) ->> 'ok',
  'true', 'A3 the manager login is added once the code checks');
select public.staff_login_record((pg_temp.g('sty_begin')::jsonb ->> 'challenge_id')::uuid, 'tf-sty');
select public.staff_login_attempt((pg_temp.g('sty_begin')::jsonb ->> 'challenge_id')::uuid, pg_temp.u('owner'));
select is(public.staff_login_complete((pg_temp.g('sty_begin')::jsonb ->> 'challenge_id')::uuid, pg_temp.u('owner')) ->> 'ok',
  'true', 'A3 and a stylist login');

select is(pg_temp.login('9877700002', 'staff', 'e2e00000-aaaa-4000-8000-0000000000a2') ->> 'outcome', 'staff',
  'A3 the manager signs in');
select is(pg_temp.login('9877700003', 'staff', 'e2e00000-aaaa-4000-8000-0000000000a3') ->> 'outcome', 'staff',
  'A3 the stylist signs in');
select pg_temp.put('mgr', 'e2e00000-aaaa-4000-8000-0000000000a2');
select pg_temp.put('sty', 'e2e00000-aaaa-4000-8000-0000000000a3');
set local role anon;
select public.start_join(pg_temp.g('code'), '9877700099', 'journey-device');
reset role;
select is(pg_temp.login('9877700099', 'staff', 'e2e00000-aaaa-4000-8000-0000000000a9') ->> 'reason', 'not_staff',
  'A3 a number the salon never added is not let in at the staff door');

select pg_temp.as_user(pg_temp.u('owner'));
set local role authenticated;
select is((select count(*)::int from public.list_staff_logins()), 3, 'A3 the owner sees three logins');
select pg_temp.put('sty_user', (select id::text from public.list_staff_logins() where name = 'Ravi'));
select is(public.set_staff_login_active(pg_temp.u('sty_user'), false) ->> 'ok', 'true', 'A3 the owner switches the stylist off');
select is((select active from public.list_staff_logins() where name = 'Ravi'), false, 'A3 and the list says so');
select is(public.set_staff_login_active(pg_temp.u('sty_user'), true) ->> 'ok', 'true', 'A3 and back on');
reset role;

select pg_temp.as_user(pg_temp.u('mgr'));
select is(current_setting('request.jwt.claims')::jsonb ->> 'app_role', 'manager', 'A3 the manager''s role');
set local role authenticated;
select is(public.set_staff_week(pg_temp.u('priya'),
  '[{"day":1,"starts":"11:00","ends":"20:00"},{"day":2,"starts":"11:00","ends":"20:00"},{"day":3,"starts":"11:00","ends":"20:00"},
    {"day":4,"starts":"11:00","ends":"20:00"},{"day":5,"starts":"11:00","ends":"20:00"},{"day":6,"starts":"11:00","ends":"20:00"},
    {"day":0,"starts":"11:00","ends":"20:00"}]'::jsonb) ->> 'ok', 'true', 'A3 the manager sets Priya''s week');
select lives_ok($q$insert into public.services (salon_id, name, price_paise, duration_minutes, category, active)
  values (public.my_salon_id(), 'Beard trim', 20000, 15, 'Hair', true)$q$, 'A3 the manager adds a service');
reset role;

select pg_temp.as_user(pg_temp.u('sty'));
select is(current_setting('request.jwt.claims')::jsonb ->> 'app_role', 'staff', 'A3 the stylist''s role');
set local role authenticated;
select throws_ok(format($q$select public.set_staff_week(%L, '[]'::jsonb)$q$, pg_temp.g('suresh')),
  '42501', null, 'A3 a stylist cannot set hours');
select throws_ok($q$insert into public.services (salon_id, name, price_paise, duration_minutes, active)
  values (public.my_salon_id(), 'Free cut', 0, 15, true)$q$, '42501', null, 'A3 nor add to the menu');
select throws_like('select public.set_bonus_expiry(0)', '%only the salon''s owner%', 'A3 nor change the salon''s rules');
reset role;

-- ===========================================================================
-- A4  A customer joins with the code
-- ===========================================================================

set local role anon;
select is(public.resolve_join_code(lower(pg_temp.g('code')), 'journey-device-2') ->> 'display_name', 'Studio Nine',
  'A4 the code resolves, typed in lower case');
select ok((public.resolve_join_code(pg_temp.g('code'), 'journey-device-2') -> 'branding') is not null,
  'A4 and carries the branding before any login');
select public.start_join(pg_temp.g('code'), '9877711111', 'journey-device-2');
select public.start_join(pg_temp.g('code'), '9877722222', 'journey-device-3');
reset role;

select pg_temp.put('asha_login', pg_temp.login('9877711111', 'customer', 'e2e00000-cccc-4000-8000-0000000000c1',
  '{"promotional": true, "reminders": true}'::jsonb, '{"adult": true}'::jsonb)::text);
select is(pg_temp.g('asha_login')::jsonb ->> 'outcome', 'bound', 'A4 Asha joins and is bound');
select pg_temp.put('asha', 'e2e00000-cccc-4000-8000-0000000000c1');
select pg_temp.put('ravi_login', pg_temp.login('9877722222', 'customer', 'e2e00000-cccc-4000-8000-0000000000c2',
  '{}'::jsonb, '{"adult": true}'::jsonb)::text);
select is(pg_temp.g('ravi_login')::jsonb ->> 'outcome', 'bound', 'A4 Ravi joins too');
select pg_temp.put('ravi', 'e2e00000-cccc-4000-8000-0000000000c2');
select pg_temp.put('asha_c', (select id::text from public.customers where auth_user_id = pg_temp.u('asha')));
select pg_temp.put('ravi_c', (select id::text from public.customers where auth_user_id = pg_temp.u('ravi')));
select is((select count(*)::int from public.customer_identities where phone_hash = app.phone_hash('9877711111')), 1,
  'A4 one binding for Asha''s number');
select is(pg_temp.login('9877711111', 'customer', 'e2e00000-cccc-4000-8000-0000000000c1') ->> 'outcome', 'returning',
  'A4 signing in again is a return, not a second binding');

select pg_temp.as_user(pg_temp.u('asha'));
select is(current_setting('request.jwt.claims')::jsonb ->> 'app_role', 'customer', 'A4 Asha''s session is a customer''s');
set local role authenticated;
select is((select granted from public.my_consents() where purpose = 'promotional'), true, 'A4 her promotional consent is recorded');
select is((public.my_branding() ->> 'version')::int, 1, 'A4 she reads the salon''s branding');
reset role;

-- ===========================================================================
-- A5  Asha's profile and her data rights
-- ===========================================================================

select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select is(public.update_my_profile('Asha Rao', 'hi') ->> 'ok', 'true', 'A5 Asha sets her name and Hindi');
select is((select name || '/' || language from public.customers where id = pg_temp.u('asha_c')), 'Asha Rao/hi',
  'A5 and reads them back');
select is(public.set_my_birthday(12, 25) ->> 'ok', 'true', 'A5 she sets her birthday');
select is(public.set_nominee('Kiran Rao', '9877733333', 'Sister') ->> 'ok', 'true', 'A5 she names a nominee');
select is(public.my_nominee() ->> 'name', 'Kiran Rao', 'A5 and sees them');
select is(public.clear_nominee() ->> 'ok', 'true', 'A5 and clears them');
select is(public.my_nominee() ->> 'name', null, 'A5 who is then gone');
select is(public.set_consent('promotional', false) ->> 'ok', 'true', 'A5 withdrawing consent is one call');
select is((select granted from public.my_consents() where purpose = 'promotional'), false, 'A5 and is recorded');
select is(public.set_consent('promotional', true) ->> 'ok', 'true', 'A5 as is giving it again');
select is(public.request_data_right('access') ->> 'ok', 'true', 'A5 she asks for a copy of her data');
reset role;

-- ===========================================================================
-- A8  Wallet: a top-up, captured by the webhook
-- ===========================================================================

select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select is((public.topup_quote(100000) ->> 'bonus_paise')::bigint, 10000::bigint,
  'A8 Rs 1,000 quotes the salon''s Rs 100 bonus');
select is(public.topup_quote(100000) ->> 'refundable', 'false', 'A8 and says it is not refundable');
select pg_temp.put('topup', public.start_topup('e2e00000-9999-4000-8000-000000000001', 100000)::text);
select is(pg_temp.g('topup')::jsonb ->> 'ok', 'true', 'A8 Asha starts the top-up');
reset role;

select is(public.attach_payment_order((pg_temp.g('topup')::jsonb ->> 'payment_id')::uuid, 'order_journey_1'), true,
  'A8 create-payment-order attaches the Razorpay order');
select is(public.webhook_seen('razorpay', 'evt_journey_1', pg_temp.u('salon'), '{}'::jsonb), false,
  'A8 the webhook event is new');
select is(public.record_payment_captured((pg_temp.g('topup')::jsonb ->> 'payment_id')::uuid, 'pay_journey_1', 100000,
  pg_temp.u('salon'), 'order_journey_1') ->> 'ok', 'true', 'A8 the capture credits the wallet');
select is(public.record_payment_captured((pg_temp.g('topup')::jsonb ->> 'payment_id')::uuid, 'pay_journey_1', 100000,
  pg_temp.u('salon'), 'order_journey_1') ->> 'ok', 'true', 'A8 a replayed capture is harmless');

select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select is((public.my_wallet() ->> 'balance_paise')::bigint, 110000::bigint, 'A8 Rs 1,000 paid + Rs 100 bonus, once');
select is((select count(*)::int from public.my_wallet_history()), 2, 'A8 two ledger rows: the top-up and the bonus');
reset role;
select is((select count(*)::int from public.wallet_lots where customer_id = pg_temp.u('asha_c') and kind = 'paid' and expires_at is not null),
  0, 'A8 paid credit never expires');
select ok((select expires_at::date from public.wallet_lots where customer_id = pg_temp.u('asha_c') and kind = 'bonus')
  = current_date + 90, 'A8 the bonus carries the owner''s 90 days');

-- ===========================================================================
-- A6  Booking
-- ===========================================================================

create temp table day8 as select (current_date + 8) as d;
grant select on day8 to public;

select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select cmp_ok((select count(*)::int from public.available_slots(pg_temp.u('salon'), pg_temp.u('svc_cut'),
  pg_temp.u('suresh'), (select d from day8), array[pg_temp.u('addon_massage')], 15)), '>', 0,
  'A6 Suresh has free times for a haircut and head massage');
select pg_temp.put('slot1', (select min(starts_at)::text from public.available_slots(pg_temp.u('salon'), pg_temp.u('svc_cut'),
  pg_temp.u('suresh'), (select d from day8), array[pg_temp.u('addon_massage')], 15)));
select pg_temp.put('bk1', public.create_booking('e2e00000-9999-4000-8000-000000000011', pg_temp.u('svc_cut'),
  pg_temp.g('slot1')::timestamptz, pg_temp.u('suresh'), null, array[pg_temp.u('addon_massage')])::text);
select is(pg_temp.g('bk1')::jsonb ->> 'ok', 'true', 'A6 Asha books a haircut with a head massage');
select is((pg_temp.g('bk1')::jsonb ->> 'total_paise')::bigint, 70000::bigint, 'A6 for Rs 500 + Rs 200');
select is(public.create_booking('e2e00000-9999-4000-8000-000000000011', pg_temp.u('svc_cut'),
  pg_temp.g('slot1')::timestamptz, pg_temp.u('suresh'), null, array[pg_temp.u('addon_massage')]) ->> 'booking_id',
  pg_temp.g('bk1')::jsonb ->> 'booking_id', 'A6 a retried tap returns the same booking');
select is(public.create_booking('e2e00000-9999-4000-8000-000000000012', pg_temp.u('svc_cut'),
  pg_temp.g('slot1')::timestamptz, pg_temp.u('suresh'), null, array[pg_temp.u('addon_mask')]) ->> 'ok', 'false',
  'A6 a face mask does not go with a haircut and is refused');
reset role;
select pg_temp.as_user(pg_temp.u('ravi'));
set local role authenticated;
select is(public.create_booking('e2e00000-9999-4000-8000-000000000013', pg_temp.u('svc_cut'),
  pg_temp.g('slot1')::timestamptz, pg_temp.u('suresh')) ->> 'ok', 'false', 'A6 Ravi cannot take Asha''s taken time');
select pg_temp.put('bk_ravi', public.create_booking('e2e00000-9999-4000-8000-000000000014', pg_temp.u('svc_facial'),
  (select min(starts_at) from public.available_slots(pg_temp.u('salon'), pg_temp.u('svc_facial'), pg_temp.u('priya'),
     (select d from day8), '{}'::uuid[], 15)), pg_temp.u('priya'))::text);
select is(pg_temp.g('bk_ravi')::jsonb ->> 'ok', 'true', 'A6 Ravi books a facial with Priya');
select is((select count(*)::int from public.booking_items where booking_id = (pg_temp.g('bk_ravi')::jsonb ->> 'booking_id')::uuid
  and kind = 'add_on'), 0, 'A6 with no add-on he did not choose');
select is(public.cancel_booking('e2e00000-9999-4000-8000-000000000015', (pg_temp.g('bk_ravi')::jsonb ->> 'booking_id')::uuid,
  'Change of plan') ->> 'ok', 'true', 'A6 Ravi cancels it');
reset role;

select pg_temp.as_user(pg_temp.u('owner'));
set local role authenticated;
select pg_temp.put('holiday', public.add_time_off(null, ((current_date + 9) + time '00:00') at time zone 'Asia/Kolkata',
  ((current_date + 9) + time '23:59') at time zone 'Asia/Kolkata', 'Diwali')::text);
select is((select count(*)::int from public.available_slots(pg_temp.u('salon'), pg_temp.u('svc_cut'), null,
  current_date + 9, '{}'::uuid[], 15)), 0, 'A6 a salon holiday leaves nothing bookable');
select is(public.remove_time_off((pg_temp.g('holiday')::jsonb ->> 'id')::uuid) ->> 'ok', 'true', 'A6 the holiday is removed');
select cmp_ok((select count(*)::int from public.available_slots(pg_temp.u('salon'), pg_temp.u('svc_cut'), null,
  current_date + 9, '{}'::uuid[], 15)), '>', 0, 'A6 and the day opens again');
reset role;

-- ===========================================================================
-- A9a  Refer & earn is Pro's; the friend claims before their first visit
-- ===========================================================================

select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select throws_like('select public.my_referral_code()', '%not_in_plan%', 'A9 on Growth, refer & earn is refused by the server');
reset role;
select lives_ok(format($q$select app_admin.set_billing(%L, %L, 'pro', 999900, current_date, 'upgrade to Pro')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A9 the operator moves the salon to Pro');
select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select ok('referrals' = any(public.my_features()), 'A9 Pro carries refer & earn');
select pg_temp.put('ref', public.my_referral_code()::text);
select ok(pg_temp.g('ref')::jsonb ->> 'code' is not null, 'A9 Asha has a referral code');
reset role;
select pg_temp.as_user(pg_temp.u('ravi'));
set local role authenticated;
select is(public.claim_referral(pg_temp.g('ref')::jsonb ->> 'code') ->> 'ok', 'true', 'A9 Ravi claims Asha''s code');
select is(public.claim_referral(pg_temp.g('ref')::jsonb ->> 'code') ->> 'ok', 'false', 'A9 but only once');
reset role;
select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select is(public.claim_referral(pg_temp.g('ref')::jsonb ->> 'code') ->> 'ok', 'false', 'A9 Asha cannot refer herself');
select is((public.my_wallet() ->> 'balance_paise')::bigint, 110000::bigint, 'A9 nothing is paid on a claim alone');
reset role;

-- ===========================================================================
-- A7  Visits and bills
-- ===========================================================================

-- Asha's haircut: started with her code, completed with a tip, paid from her wallet.
select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select pg_temp.put('code1', public.my_start_code((pg_temp.g('bk1')::jsonb ->> 'booking_id')::uuid));
select ok(pg_temp.g('code1') ~ '^[0-9]{4}$', 'A7 Asha''s app shows her start code');
reset role;

select pg_temp.as_user(pg_temp.u('sty'));
set local role authenticated;
select throws_ok('select count(*) from public.booking_start_codes', '42501', null, 'A7 the stylist cannot read codes');
select is(public.start_service('e2e00000-9999-4000-8000-000000000021', (pg_temp.g('bk1')::jsonb ->> 'booking_id')::uuid,
  case when pg_temp.g('code1') = '0000' then '1111' else '0000' end) ->> 'reason', 'wrong_code', 'A7 a wrong code is refused');
select is(public.start_service('e2e00000-9999-4000-8000-000000000022', (pg_temp.g('bk1')::jsonb ->> 'booking_id')::uuid,
  pg_temp.g('code1')) ->> 'method', 'code', 'A7 her code starts the service');
select pg_temp.put('done1', public.mark_visit_complete('e2e00000-9999-4000-8000-000000000023',
  (pg_temp.g('bk1')::jsonb ->> 'booking_id')::uuid, null, 5000)::text);
select is(pg_temp.g('done1')::jsonb ->> 'ok', 'true', 'A7 the stylist marks it complete with a Rs 50 tip');
select is(public.mark_visit_complete('e2e00000-9999-4000-8000-000000000023',
  (pg_temp.g('bk1')::jsonb ->> 'booking_id')::uuid, null, 5000) ->> 'visit_id', pg_temp.g('done1')::jsonb ->> 'visit_id',
  'A7 a replayed complete (offline sync) is the same visit');
reset role;
select pg_temp.put('visit1', pg_temp.g('done1')::jsonb ->> 'visit_id');

select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select pg_temp.put('bill1', (select e::text from jsonb_array_elements(public.my_bills()) e
  where e ->> 'visit_id' = pg_temp.g('visit1')));
select ok(pg_temp.g('bill1') is not null, 'A7 the bill is in Asha''s app');
select pg_temp.put('paid1', public.pay_bill_from_wallet('e2e00000-9999-4000-8000-000000000024', pg_temp.u('visit1'))::text);
select is(pg_temp.g('paid1')::jsonb ->> 'payment_status', 'paid', 'A7 her wallet pays it in full');
select is((public.my_wallet() ->> 'balance_paise')::bigint,
  110000 - (pg_temp.g('bill1')::jsonb ->> 'due_paise')::bigint, 'A7 and the wallet is down by exactly the bill');
reset role;
select is((select payment_status::text from public.visits where id = pg_temp.u('visit1')), 'paid', 'A7 the visit is paid');
select is((select sum(amount_paise) from public.wallet_transactions where customer_id = pg_temp.u('asha_c'))::bigint,
  (select balance_paise from public.wallet_accounts where customer_id = pg_temp.u('asha_c')),
  'A7 the ledger sums to the balance');

-- Ravi's walk-in: booked by the owner now, started without a code, paid at the counter.
select pg_temp.as_user(pg_temp.u('owner'));
set local role authenticated;
select pg_temp.put('walkin_at', (select min(starts_at)::text from public.available_slots(pg_temp.u('salon'), pg_temp.u('svc_cut'),
  pg_temp.u('suresh'), (select d from day8) + 1, '{}'::uuid[], 15)));
select pg_temp.put('bk2', public.create_booking('e2e00000-9999-4000-8000-000000000031', pg_temp.u('svc_cut'),
  pg_temp.g('walkin_at')::timestamptz, pg_temp.u('suresh'), pg_temp.u('ravi_c'), '{}'::uuid[], 'walk_in')::text);
select is(pg_temp.g('bk2')::jsonb ->> 'ok', 'true', 'A7 the owner books Ravi in');
select is(public.start_service('e2e00000-9999-4000-8000-000000000032', (pg_temp.g('bk2')::jsonb ->> 'booking_id')::uuid)
  ->> 'ok', 'true', 'A7 and starts him without a code');
select pg_temp.put('done2', public.mark_visit_complete('e2e00000-9999-4000-8000-000000000033',
  (pg_temp.g('bk2')::jsonb ->> 'booking_id')::uuid)::text);
select is(pg_temp.g('done2')::jsonb ->> 'ok', 'true', 'A7 and completes it');
reset role;
select is((select start_method from public.bookings where id = (pg_temp.g('bk2')::jsonb ->> 'booking_id')::uuid),
  'without_code', 'A7 a start without the code is recorded, never silent');

select pg_temp.as_user(pg_temp.u('ravi'));
set local role authenticated;
select is(public.request_counter_payment((pg_temp.g('done2')::jsonb ->> 'visit_id')::uuid) ->> 'ok', 'true',
  'A7 Ravi says he will pay at the counter');
select is(public.pay_bill_from_wallet(gen_random_uuid(), pg_temp.u('visit1')) ->> 'reason', 'no_such_bill',
  'A7 and cannot touch Asha''s bill');
reset role;

select pg_temp.as_user(pg_temp.u('mgr'));
set local role authenticated;
select is((public.checkout_quote((pg_temp.g('bk2')::jsonb ->> 'booking_id')::uuid) ->> 'due_paise')::bigint, 50000::bigint,
  'A7 the counter is asked for Rs 500');
select is(public.checkout_booking('e2e00000-9999-4000-8000-000000000034', (pg_temp.g('bk2')::jsonb ->> 'booking_id')::uuid,
  true, 'cash') ->> 'ok', 'true', 'A7 the manager takes it in cash');
reset role;
select is((select payment_status::text from public.visits where id = (pg_temp.g('done2')::jsonb ->> 'visit_id')::uuid), 'paid',
  'A7 Ravi''s visit is paid');
-- The documents are issued at commit (deferred triggers); fire them as a commit would.
set constraints all immediate;
set constraints all deferred;
select is((select kind::text from public.invoices where visit_id = pg_temp.u('visit1')), 'tax_invoice',
  'A7 Asha''s visit has a tax invoice - the salon is GST-registered');
select is((select gstin from public.invoices where visit_id = pg_temp.u('visit1')), '29ABCDE1234F1Z5',
  'A7 carrying the salon''s GSTIN');
select is((select count(*)::int from public.receipts where customer_id = pg_temp.u('asha_c')), 1,
  'A7 the top-up has a receipt');
select is((select count(*)::int from public.invoices where customer_id = pg_temp.u('asha_c')), 1,
  'A7 and never a tax invoice - Asha has one invoice, for her visit');
select is((select count(*)::int from public.invoices where visit_id = (pg_temp.g('done2')::jsonb ->> 'visit_id')::uuid), 1,
  'A7 Ravi''s cash visit has its invoice too');

-- ===========================================================================
-- A9b  Rewards after the friend's paid visit; ratings; birthday; due list
-- ===========================================================================

-- Rewards are released by the automation sweep the dispatch clock runs, not at payment.
select is((app.release_due_referrals(pg_temp.u('salon')) ->> 'released')::int, 1, 'A9 the sweep releases one referral');
select is((select balance_paise from public.wallet_accounts where customer_id = pg_temp.u('ravi_c')), 5000::bigint,
  'A9 Ravi''s first visit was paid: his Rs 50 is released');
select is((select sum(amount_paise) from public.wallet_transactions where customer_id = pg_temp.u('asha_c')
  and kind::text like '%referr%')::bigint, 10000::bigint, 'A9 and Asha''s Rs 100 for referring him');

select pg_temp.as_user(pg_temp.u('ravi'));
set local role authenticated;
select is(public.my_rating_prompt() ->> 'visit_id', pg_temp.g('done2')::jsonb ->> 'visit_id', 'A9 Ravi is asked to rate his visit');
select is(public.rate_visit((pg_temp.g('done2')::jsonb ->> 'visit_id')::uuid, 2, 'Waited too long') ->> 'review_url',
  'https://g.page/r/studionine/review', 'A9 a 2-star rater is offered the review link too');
select is(public.my_rating_prompt(), null, 'A9 and is not asked again');
reset role;
select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select is(public.rate_visit(pg_temp.u('visit1'), 5, 'Lovely') ->> 'review_url', 'https://g.page/r/studionine/review',
  'A9 as is a 5-star one');
select is(public.my_birthday_offer() ->> 'offer', '20% off any service in your birthday month', 'A9 Asha sees the birthday offer');
select is(public.my_referrals() ->> 'count', null, 'A9 my_referrals answers');
reset role;

-- ===========================================================================
-- A10  What the owner reads
-- ===========================================================================

select pg_temp.as_user(pg_temp.u('owner'));
set local role authenticated;
select is((public.rating_summary(90) ->> 'count')::int, 2, 'A10 two ratings');
select is((public.rating_summary(90) ->> 'low')::int, 1, 'A10 one of them low');
select is((select count(*)::int from public.list_customers()), 2, 'A10 two customers');
select is((select balance_paise from public.list_customers('Asha')), 45000::bigint,
  'A10 Asha''s balance reads Rs 1,100 - Rs 750 bill + Rs 100 referral = Rs 450, read-only');
select pg_temp.put('dash', public.owner_dashboard()::text);
select is((pg_temp.g('dash')::jsonb ->> 'outstanding_credit_paise')::bigint,
  (select sum(balance_paise) from public.wallet_accounts where salon_id = pg_temp.u('salon'))::bigint,
  'A10 outstanding credit is the sum of the wallets');
select ok(public.owner_insights(30) is not null, 'A10 insights answer');
select ok((select count(*) from public.due_customers()) >= 0, 'A10 the due list answers');
select is(public.my_salon_billing() ->> 'plan', 'pro', 'A10 the owner sees the plan');
reset role;
select pg_temp.as_user(pg_temp.u('sty'));
set local role authenticated;
select throws_ok('select public.owner_dashboard()', '42501', null, 'A10 a stylist cannot read the dashboard');
reset role;

-- ===========================================================================
-- A11  Crayora support
-- ===========================================================================

select throws_ok(format($q$select app_admin.support_customers(%L, %L)$q$, pg_temp.g('op'), pg_temp.g('salon')),
  'P0001', null, 'A11 no customer list without a support session');
select pg_temp.put('sess', app_admin.start_support_session(pg_temp.u('op'), pg_temp.u('salon'), 'Ticket 101: wallet query', 30)::text);
select ok(pg_temp.g('sess')::jsonb ->> 'session_id' is not null, 'A11 a support session opens with a reason');
select ok(app_admin.support_customers(pg_temp.u('op'), pg_temp.u('salon'))::text not like '%9877711111%',
  'A11 the customer list is masked');
select ok(app_admin.support_unmask_phone(pg_temp.u('op'), pg_temp.u('asha_c'), 'Customer on the phone') like '%9877711111%',
  'A11 one number is unmasked, with a reason');
select lives_ok(format($q$select app_admin.end_support_session(%L, %L)$q$, pg_temp.g('op'),
  pg_temp.g('sess')::jsonb ->> 'session_id'), 'A11 the session ends');
select throws_ok(format($q$select app_admin.support_customers(%L, %L)$q$, pg_temp.g('op'), pg_temp.g('salon')),
  'P0001', null, 'A11 and the list closes with it');
select is(app_admin.lookup_binding(pg_temp.u('op'), '9877711111', 'Ticket 102') ->> 'salon_id', pg_temp.g('salon'),
  'A11 a binding lookup names the salon');
select ok(app_admin.wallet_correct(pg_temp.u('op'), pg_temp.u('asha_c'), 1000, 'Ticket 101: rounding') is not null,
  'A11 the operator posts a correction');
select is((select balance_paise from public.wallet_accounts where customer_id = pg_temp.u('asha_c')), 46000::bigint,
  'A11 which moves the balance by exactly that');
select is((app_admin.publish_announcement(pg_temp.u('op'), array[pg_temp.u('salon')], 'Holiday hours', 'Closed on the 25th',
  null, null, 'event', now() - interval '1 minute', now() + interval '2 days') ->> 'salons')::int, 1,
  'A11 an announcement goes to the salon');
select pg_temp.put('ann', (select id::text from app_admin.list_announcements(pg_temp.u('op'), pg_temp.u('salon')) where live));
select ok(pg_temp.g('ann') is not null, 'A11 and is live');
select ok(app_admin.end_announcement(pg_temp.u('op'), pg_temp.u('ann')) is not null, 'A11 and can be ended');
select ok((app_admin.set_app_config(pg_temp.u('op'), pg_temp.u('salon'), array['bookings', 'book'], array['services', 'quick'],
  '{"referrals": true}', 'Bookings first') ->> 'ok')::boolean, 'A11 the operator arranges the app''s home');
select pg_temp.as_user(pg_temp.u('asha'));
set local role authenticated;
select is(public.my_app_config() -> 'home_tiles' ->> 0, 'bookings', 'A11 and Asha''s app reads it');
reset role;
select lives_ok(format($q$select app_admin.set_feature_flag(%L, %L, 'win_back', false, 'Owner asked')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A11 a feature flag is switched');
select ok(jsonb_typeof(app_admin.list_operators(pg_temp.u('op'))) is not null, 'A11 the operators list answers');
select ok((app_admin.platform_metrics(pg_temp.u('op')) ->> 'salons') is not null, 'A11 platform metrics answer');
select ok(app_admin.billing_overview(pg_temp.u('op'), pg_temp.u('salon')) is not null, 'A11 the billing overview answers');
select ok(app_admin.list_support_sessions(pg_temp.u('op'), pg_temp.u('salon'))::text like '%Ticket 101%',
  'A11 the session is on record');

-- Data rights: Asha's copy, then Ravi's erasure.
select pg_temp.put('req_access', (select request_id::text from app_admin.list_data_rights_requests(pg_temp.u('op'))
  where salon_name = 'Studio Nine' and kind = 'access'));
select ok(pg_temp.g('req_access') is not null, 'A11 Asha''s request is in the queue');
select ok(app_admin.access_request_export(pg_temp.u('op'), pg_temp.u('req_access'))::text like '%Asha Rao%',
  'A11 her copy carries her data');
select lives_ok(format($q$select app_admin.complete_access_request(%L, %L, 'email')$q$, pg_temp.g('op'), pg_temp.g('req_access')),
  'A11 and is marked sent');
select pg_temp.as_user(pg_temp.u('ravi'));
set local role authenticated;
select is(public.request_data_right('erasure') ->> 'ok', 'true', 'A11 Ravi asks to be erased');
reset role;
select pg_temp.put('req_erase', (select request_id::text from app_admin.list_data_rights_requests(pg_temp.u('op'))
  where salon_name = 'Studio Nine' and kind = 'erasure'));
select ok(app_admin.carry_out_erasure(pg_temp.u('op'), pg_temp.u('req_erase'), 'Customer request') is not null,
  'A11 the operator carries it out');
select is((select name from public.customers where id = pg_temp.u('ravi_c')), null, 'A11 his identity is gone');
select is((select count(*)::int from public.visits where customer_id = pg_temp.u('ravi_c')), 1, 'A11 and his paid visit stays');


-- ===========================================================================
-- A11b  The rest of the console
-- ===========================================================================

select pg_temp.put('anil', app_admin.add_salon_login(pg_temp.u('op'), pg_temp.u('salon'), 'Anil', '9877700004', 'staff')::text);
select ok(pg_temp.g('anil') is not null, 'A11 the operator adds a login from the console');
select lives_ok(format($q$select app_admin.set_salon_login_active(%L, %L, false, 'Left the salon')$q$, pg_temp.g('op'), pg_temp.g('anil')),
  'A11 and switches it off');
select is((select active from public.users where id = pg_temp.u('anil')), false, 'A11 which is off');
select ok(app_admin.get_app_config(pg_temp.u('op'), pg_temp.u('salon')) -> 'home_tiles' is not null, 'A11 the app config reads back');
select lives_ok(format($q$select app_admin.record_asset(%L, %L, 'qr_pack', 'salons/%s/qr/pack.pdf')$q$,
  pg_temp.g('op'), pg_temp.g('salon'), pg_temp.g('salon')), 'A11 the QR pack is recorded');
select throws_like(format($q$select app_admin.record_asset(%L, %L, 'qr_pack', 'salons/other/qr/pack.pdf')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), '%prefix%', 'A11 but never under another salon''s folder');
select lives_ok(format($q$select app_admin.record_integration_test(%L, %L, 'razorpay', true, 'Order created')$q$,
  pg_temp.g('op'), pg_temp.g('salon')), 'A11 a passed Razorpay test is recorded');
select lives_ok(format($q$select app_admin.set_whatsapp_template(%L, %L, 'booking_confirmed', 'en', 'booking_confirmed_v1', 'en',
  array['salon', 'when'])$q$, pg_temp.g('op'), pg_temp.g('salon')), 'A11 a WhatsApp template is mapped');
select throws_like(format($q$select app_admin.set_whatsapp_template(%L, %L, 'booking_confirmed', 'en', 'booking_confirmed_v1', 'en',
  array['balance'])$q$, pg_temp.g('op'), pg_temp.g('salon')), '%is not a value this message has%',
  'A11 with only the values that message has');
select ok(app_admin.set_app_versions(pg_temp.u('op'), 1, 2, 'https://play.google.com/store/apps/details?id=in.crayora.craysalon',
  'Journey release') is not null, 'A11 app versions are set');
select lives_ok(format($q$select app_admin.set_operator_phone(%L, '9877700005')$q$, pg_temp.g('op')), 'A11 the operator sets their number');
insert into auth.users (id) values ('e2e00000-aaaa-4000-8000-00000000000e');
insert into public.platform_admins (id, email, name, is_super, active)
values ('e2e00000-aaaa-4000-8000-00000000000e', 'journey-op2@crayora.test', 'Second Op', false, true);
select ok(app_admin.set_operator_active(pg_temp.u('op'), 'e2e00000-aaaa-4000-8000-00000000000e', false, 'Left Crayora') is not null,
  'A11 a super-admin switches another operator off');
select throws_like(format($q$select app_admin.set_operator_active(%L, %L, false, 'Me')$q$, pg_temp.g('op'), pg_temp.g('op')),
  '%your own access%', 'A11 but never themselves');
select lives_ok(format($q$select app_admin.wallet_correct_by_phone(%L, '9877711111', 500, 'Ticket 103')$q$, pg_temp.g('op')),
  'A11 a correction by phone number');
-- A second salon, and a customer moved between them.
select pg_temp.put('prov2', app_admin.provision_salon(pg_temp.u('op'), 'Studio Ten LLP', 'Studio Ten', 'Ten Owner', '9877700006',
  'starter', 0)::text);
select pg_temp.put('salon2', pg_temp.g('prov2')::jsonb ->> 'salon_id');
select app_admin.set_grievance_contact(pg_temp.u('op'), pg_temp.u('salon2'), 'Ten Owner', 'ten@example.in', null);
select app_admin.record_setup_fee(pg_temp.u('op'), pg_temp.u('salon2'), 'waived', 'no setup fee');
select throws_like(format($q$select app_admin.activate_salon(%L, %L, 'go live')$q$, pg_temp.g('op'), pg_temp.g('salon2')),
  '%still to do: branding, menu, team%', 'A11 a paid salon with nothing to book is not switched on');
select app_admin.publish_branding(pg_temp.u('op'), pg_temp.u('salon2'),
  '{"displayName":"Studio Ten","brand":{"light":{"primary":"#1f6f5c"}},"resolved":{"light":{"color":{"primary":"#1f6f5c","onPrimary":"#ffffff","surface":"#fcfcfb","textPrimary":"#1a1a19"},"radius":{"base":12}},"dark":{"color":{"primary":"#3fbf9f","onPrimary":"#1a1a19","surface":"#1a1a19","textPrimary":"#ffffff"},"radius":{"base":12}}}}'::jsonb);
select app_admin.upsert_service(pg_temp.u('op'), pg_temp.u('salon2'), null, 'Haircut', 30000, 30);
select app_admin.upsert_staff(pg_temp.u('op'), pg_temp.u('salon2'), null, 'Ten Stylist');
select app_admin.activate_salon(pg_temp.u('op'), pg_temp.u('salon2'), 'go live');
set local role anon;
select public.start_join(pg_temp.g('code'), '9877755555', 'journey-device-4');
reset role;
select pg_temp.put('divya', pg_temp.login('9877755555', 'customer', 'e2e00000-cccc-4000-8000-0000000000c3', '{}'::jsonb, '{"adult": true}'::jsonb)::text);
select is(pg_temp.g('divya')::jsonb ->> 'outcome', 'bound', 'A11 Divya joins Studio Nine');
select is(pg_temp.login('9877755555', 'customer', 'e2e00000-cccc-4000-8000-0000000000c3') ->> 'outcome', 'returning',
  'A11 and her number stays with Studio Nine');
select lives_ok(format($q$select app_admin.transfer_customer(%L, '9877755555', %L, 'Moved to Studio Ten', 0)$q$,
  pg_temp.g('op'), pg_temp.g('salon2')), 'A11 the operator transfers her, with a reason');
select is((select salon_id from public.customer_identities where phone_hash = app.phone_hash('9877755555')), pg_temp.u('salon2'),
  'A11 and her one binding is now Studio Ten''s');
select lives_ok(format($q$select app_admin.unbind_customer(%L, '9877755555', 'Asked to leave')$q$, pg_temp.g('op')),
  'A11 and can be unbound');
select is((select count(*)::int from public.customer_identities where phone_hash = app.phone_hash('9877755555')), 0,
  'A11 leaving no binding at all');

-- Last: with its only payment reversed, the salon is unpaid again.
select pg_temp.put('subpay', (select id::text from public.subscription_payments where salon_id = pg_temp.u('salon') order by id limit 1));
select ok(app_admin.reverse_subscription_payment(pg_temp.u('op'), pg_temp.g('subpay')::bigint, 'Entered twice') is not null,
  'A11 a subscription payment is reversed, as a new row');
select is((select count(*)::int from public.subscription_payments where salon_id = pg_temp.u('salon')), 2,
  'A11 the original stays - append-only');


-- ===========================================================================
-- A12  Billing lifecycle and offboarding
-- ===========================================================================

select ok(app_admin.extend_subscription(pg_temp.u('op'), pg_temp.u('salon'), 30, 'Goodwill') is not null, 'A12 a month is added');
select lives_ok(format($q$select app_admin.set_salon_status(%L, %L, 'suspended', 'Unpaid')$q$, pg_temp.g('op'), pg_temp.g('salon')),
  'A12 the salon is suspended');
select pg_temp.as_user(pg_temp.u('owner'));
set local role authenticated;
select is(public.set_review_url('https://g.page/r/other/review') ->> 'ok', 'false', 'A12 a suspended salon''s owner cannot write');
reset role;
select lives_ok(format($q$select app_admin.reactivate_salon(%L, %L, 'Paid')$q$, pg_temp.g('op'), pg_temp.g('salon')),
  'A12 and reactivated');
select is((select status::text from public.salons where id = pg_temp.u('salon')), 'active', 'A12 active again');
select ok(app_admin.salon_export(pg_temp.u('op'), pg_temp.u('salon'))::text like '%Asha Rao%', 'A12 the export carries the customers');

-- Closing: suspended, 90 days on, export offered, credit settled, name typed.
select app_admin.set_salon_status(pg_temp.u('op'), pg_temp.u('salon'), 'suspended', 'Closing');
update public.subscriptions set renews_at = now() - interval '98 days' where salon_id = pg_temp.u('salon');
select throws_like(format($q$select app_admin.purge_salon(%L, %L, 'Closed', 'Studio Nine')$q$, pg_temp.g('op'), pg_temp.g('salon')),
  '%export%', 'A12 no purge before the export is offered');
select lives_ok(format($q$select app_admin.record_export_offered(%L, %L, 'Emailed the owner')$q$, pg_temp.g('op'), pg_temp.g('salon')),
  'A12 the export offer is recorded');
select throws_like(format($q$select app_admin.purge_salon(%L, %L, 'Closed', 'Studio Nine')$q$, pg_temp.g('op'), pg_temp.g('salon')),
  '%credit%', 'A12 no purge while customers hold credit');
select ok(app_admin.record_credit_settlement(pg_temp.u('op'), pg_temp.u('salon'), 'Refunded in cash at the counter') is not null,
  'A12 the settlement is recorded');
select throws_like(format($q$select app_admin.purge_salon(%L, %L, 'Closed', 'Studio 9')$q$, pg_temp.g('op'), pg_temp.g('salon')),
  '%type the salon%', 'A12 the name must be typed exactly');
select is(app_admin.purge_salon(pg_temp.u('op'), pg_temp.u('salon'), 'Closed', 'Studio Nine') ->> 'ok', 'true', 'A12 the salon is purged');
select is((select count(*)::int from public.customers where salon_id = pg_temp.u('salon') and name is not null), 0,
  'A12 every customer is anonymised');
select is((select count(*)::int from public.customer_identities where salon_id = pg_temp.u('salon')), 0,
  'A12 every binding is released');
select is((select count(*)::int from public.invoices where salon_id = pg_temp.u('salon')), 2, 'A12 the invoices stay');
select ok((select count(*) from public.wallet_transactions where salon_id = pg_temp.u('salon')) > 0, 'A12 and the ledger');
select ok((select count(*) from public.audit_log where salon_id = pg_temp.u('salon') and action like '%purge%') = 1,
  'A12 the purge is audited');

-- ===========================================================================
-- A13  The website application, start to salon
-- ===========================================================================

select is(public.signup_otp_begin('9877744444', 'journey-site') ->> 'ok', 'true', 'A13 the site begins an OTP');
select pg_temp.put('sch', public.signup_otp_record('9877744444', 'tf-journey-site')::text);
select is(public.signup_otp_attempt(pg_temp.u('sch')) ->> 'verification_id', 'tf-journey-site', 'A13 an attempt is counted');
select pg_temp.put('app', public.signup_otp_complete(pg_temp.u('sch'), '9877744444',
  extensions.digest('journey-browser', 'sha256'), 'Kavya Iyer', 'Chennai') ->> 'application_id');
select ok(pg_temp.g('app') is not null, 'A13 the verified number opens an account');
select is(public.signup_profile(pg_temp.u('app'), extensions.digest('journey-browser', 'sha256'), 'Kavya Iyer', 'Chennai') ->> 'ok',
  'true', 'A13 the profile saves');
select is(public.signup_save(pg_temp.u('app'), extensions.digest('journey-browser', 'sha256'), 'starter', '{
  "owner":{"name":"Kavya Iyer","email":"kavya@example.in"},
  "salon":{"display_name":"Kavya Studio","legal_name":"Kavya Studio LLP","phone":"9877744444","gst_number":"",
           "address":{"line1":"4 Anna Salai","city":"Chennai","state":"Tamil Nadu","pincode":"600002"}},
  "hours":[{"day":1,"open":true,"starts":"10:00","ends":"20:00"}],
  "services":[{"name":"Haircut","category":"Hair","price_rupees":"250","duration_minutes":"30"}],
  "stylists":["Lakshmi"],
  "privacy":{"name":"Kavya Iyer","email":"kavya@example.in"},
  "languages":["en"],"brand":{"colour":"#7A3E9D"},"consent":{"terms":true,"dpa":true}}'::jsonb) -> 'missing',
  '[]'::jsonb, 'A13 a complete application has nothing missing');
select is((public.signup_checkout(pg_temp.u('app'), extensions.digest('journey-browser', 'sha256')) ->> 'amount_paise')::bigint,
  (select monthly_price_paise from public.plans where code = 'starter'), 'A13 checkout charges the plan''s price');
select is(public.signup_order_recorded(pg_temp.u('app'), extensions.digest('journey-browser', 'sha256'), 'order_journey_site',
  (select monthly_price_paise from public.plans where code = 'starter')) ->> 'ok', 'true', 'A13 the order is recorded');
select is((select count(*)::int from public.salons where display_name = 'Kavya Studio'), 0, 'A13 no salon before payment');
select pg_temp.put('confirmed', public.signup_payment_confirmed(pg_temp.u('app'), 'order_journey_site', 'pay_journey_site',
  (select monthly_price_paise from public.plans where code = 'starter'))::text);
select is(pg_temp.g('confirmed')::jsonb ->> 'status', 'provisioned', 'A13 the confirmed payment creates the salon');
select is((select status::text from public.salons where display_name = 'Kavya Studio'), 'setup', 'A13 in setup, not live');
select is((select count(*)::int from public.services s join public.salons x on x.id = s.salon_id where x.display_name = 'Kavya Studio'),
  1, 'A13 with the menu from the form');
select lives_ok(format($q$select app_admin.set_lead(%L, %L, 'contacted', 'Called Kavya')$q$, pg_temp.g('op'), pg_temp.g('app')),
  'A13 the operator updates the lead');
select lives_ok(format($q$select app_admin.send_signup_note(%L, %L, 'Please upload your logo')$q$, pg_temp.g('op'), pg_temp.g('app')),
  'A13 and sends a note');
select ok((select count(*) from public.platform_emails where application_id = pg_temp.u('app')) >= 2,
  'A13 the emails are queued, never sent inline');
select is(public.signup_unsubscribe((select unsubscribe_token from public.salon_applications where id = pg_temp.u('app'))) ->> 'ok',
  'true', 'A13 the owner can unsubscribe from reminders');
select lives_ok(format($q$select app_admin.retry_signup_provision(%L, %L)$q$, pg_temp.g('op'), pg_temp.g('app')),
  'A13 a retry on a provisioned application is harmless');
select is(app_admin.activate_salon_anyway(pg_temp.u('op'), (select id from public.salons where display_name = 'Kavya Studio'),
  'Owner is waiting; logo to follow') -> 'skipped', '["branding"]'::jsonb,
  'A13 a super-admin can activate before setup is complete, told only branding was skipped');
