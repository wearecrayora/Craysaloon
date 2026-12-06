-- GATE: managers and stylists get a login (0105).
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- Before 0105 nothing could create a manager or stylist login - the owner's,
-- made at provisioning, was the only one a salon could ever have.

select plan(29);

select set_config('app.phone_hash_pepper', 'logins-test-pepper', true);

insert into auth.users (id) values ('10501050-aaaa-4000-8000-00000000000f'),
  ('10501050-1111-4000-8000-000000000001');
insert into public.platform_admins (id, email, name, is_super, active)
values ('10501050-aaaa-4000-8000-00000000000f', 'logins@crayora.test', 'Logins Op', true, true);

insert into public.salons (id, legal_name, display_name, join_code, status, activated_by, activated_at)
values
  ('10501050-0000-4000-8000-000000000001', 'Login Salon Ltd', 'Login Salon', 'CRAY-KGNQ22',
   'active', '10501050-aaaa-4000-8000-00000000000f', now()),
  ('10501050-0000-4000-8000-000000000002', 'Other Salon Ltd', 'Other Salon', 'CRAY-KGNQ33',
   'active', '10501050-aaaa-4000-8000-00000000000f', now());

insert into public.users (id, salon_id, role, name, phone, phone_hash, active, auth_user_id)
values ('10501050-1111-4000-8000-000000000001', '10501050-0000-4000-8000-000000000001',
        'owner', 'Owner', '9810501050', app.phone_hash('9810501050'), true,
        '10501050-1111-4000-8000-000000000001');

create temp table stylist as
  select app_admin.add_salon_login('10501050-aaaa-4000-8000-00000000000f',
           '10501050-0000-4000-8000-000000000001', 'Priya', '+91 98105 01051', 'staff') as id;

select results_eq(
  $q$select role::text, name, phone, active from public.users where id = (select id from stylist)$q$,
  $q$values ('staff', 'Priya', '9810501051', true)$q$,
  'Crayora gives a stylist a login: the salon, their name, their own number');

select is(
  (select app.resolve_otp_sender('9810501051') ->> 'salon_id')::uuid,
  '10501050-0000-4000-8000-000000000001'::uuid,
  'and that number now signs in to that salon, like the owner''s does');

select throws_ok(
  $q$select app_admin.add_salon_login('10501050-aaaa-4000-8000-00000000000f',
       '10501050-0000-4000-8000-000000000002', 'Priya again', '9810501051', 'manager')$q$,
  null, null,
  'one number, one salon login - a second salon for the same number is refused');

select throws_ok(
  $q$select app_admin.add_salon_login('10501050-aaaa-4000-8000-00000000000f',
       '10501050-0000-4000-8000-000000000001', 'Usurper', '9810501059', 'owner')$q$,
  null, null,
  'an owner is never added here - the owner is set at provisioning');

select throws_ok(
  $q$select app_admin.set_salon_login_active('10501050-aaaa-4000-8000-00000000000f',
       '10501050-1111-4000-8000-000000000001', false, 'testing')$q$,
  null, null,
  'and the owner''s login is never switched off here');

select app_admin.set_salon_login_active('10501050-aaaa-4000-8000-00000000000f',
  (select id from stylist), false, 'Left the salon');

select is(
  (select active from public.users where id = (select id from stylist)),
  false,
  'a stylist who leaves is switched off, with a reason');

select is(
  (select count(*)::int from public.audit_log
    where actor_user_id = '10501050-aaaa-4000-8000-00000000000f'
      and action in ('login.added', 'login.deactivated')),
  2,
  'both acts are in the audit trail');

select is(
  (select app.resolve_otp_sender('9810501051') ->> 'salon_id'),
  null,
  'and their number no longer signs in to the salon');

select is(
  (select count(*)::int
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'app_admin' and p.proname in ('add_salon_login', 'set_salon_login_active')
      and (has_function_privilege('authenticated', p.oid, 'EXECUTE')
        or has_function_privilege('anon', p.oid, 'EXECUTE'))),
  0,
  'no salon user can call either - logins are Crayora''s to give');

-- ---------------------------------------------------------------------------
-- 0106: the owner adds their own staff, from the app
-- 0126: ...and only for a number its holder has proved with a 2Factor code
-- ---------------------------------------------------------------------------

-- The whole verified path, as the staff-login Edge Function runs it: the owner
-- begins; after the send, the function records 2Factor's session; after
-- "OTP Matched", it completes as the same session. Definer, because record and
-- complete are service_role's - which is the point.
create function pg_temp.verified_login(p_name text, p_phone text, p_role text)
returns jsonb language plpgsql security definer as $$
declare b jsonb;
begin
  b := public.staff_login_begin(p_name, p_phone, p_role);
  if not coalesce((b ->> 'ok')::boolean, false) then return b; end if;
  perform public.staff_login_record((b ->> 'challenge_id')::uuid, 'tf-session-test');
  return public.staff_login_complete((b ->> 'challenge_id')::uuid, auth.uid());
end $$;

select is(to_regprocedure('public.add_staff_login(text, text, text)'), null,
  'the unverified add is gone - no build of the app can skip the code');

select results_eq(
  $q$select p.proname::text collate "C", has_function_privilege('authenticated', p.oid, 'EXECUTE')
       from pg_proc p join pg_namespace n on n.oid = p.pronamespace
      where n.nspname = 'public'
        and p.proname::text collate "C" in ('staff_login_begin', 'staff_login_record',
                                            'staff_login_attempt', 'staff_login_complete')
      order by 1$q$,
  $q$values ('staff_login_attempt'::text collate "C", false), ('staff_login_begin', true),
            ('staff_login_complete', false), ('staff_login_record', false)$q$,
  'the owner can only BEGIN; recording, attempting and completing are the server''s');

create function pg_temp.as_role(p_role text, p_salon uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', '10501050-1111-4000-8000-000000000001', 'app_role', p_role,
                      'salon_id', p_salon)::text, true);
$$;

set local role authenticated;
select pg_temp.as_role('owner', '10501050-0000-4000-8000-000000000001');

create temp table owner_added as
  select pg_temp.verified_login('Ravi', '9810501061', 'staff') as r;

select is((select r ->> 'ok' from owner_added), 'true',
  'the owner adds a stylist from the app - no wait for Crayora');

select is(
  (select count(*)::int from public.list_staff_logins() where name = 'Ravi' and role = 'staff'),
  1, 'and sees them in the list of who can sign in');

select is(
  (public.staff_login_begin('Ravi again', '9810501061', 'manager') ->> 'reason'),
  'number_in_use',
  'one number, one salon - refused before any SMS, and naming no salon');

-- No code was ever sent for this one (no 2Factor session recorded).
create temp table unsent as select public.staff_login_begin('Asha', '9810501063', 'staff') as b;
reset role;
select is(
  (public.staff_login_complete((select (b ->> 'challenge_id')::uuid from unsent),
     '10501050-1111-4000-8000-000000000001') ->> 'reason'),
  'expired', 'a challenge whose code was never sent cannot be completed');

-- A code that was sent: another session cannot finish it, and five wrong codes end it.
create temp table sent as select public.staff_login_begin('Asha', '9810501063', 'staff') as b;
select ok((select (b ->> 'ok')::boolean from sent), 'a resend supersedes the first code');
select public.staff_login_record((select (b ->> 'challenge_id')::uuid from sent), 'tf-session-asha');
select is(
  (public.staff_login_attempt((select (b ->> 'challenge_id')::uuid from sent),
     '10501050-aaaa-4000-8000-00000000000f') ->> 'reason'),
  'expired', 'another session cannot try codes against this owner''s challenge');
select is(
  (public.staff_login_complete((select (b ->> 'challenge_id')::uuid from sent),
     '10501050-aaaa-4000-8000-00000000000f') ->> 'reason'),
  'expired', 'nor complete it');
select is(
  (select count(*)::int from generate_series(1, 5) g
    where (public.staff_login_attempt((select (b ->> 'challenge_id')::uuid from sent),
             '10501050-1111-4000-8000-000000000001') ->> 'ok')::boolean),
  5, 'the owner''s session gets five attempts');
select is(
  (public.staff_login_attempt((select (b ->> 'challenge_id')::uuid from sent),
     '10501050-1111-4000-8000-000000000001') ->> 'reason'),
  'too_many_attempts', 'and not a sixth');
select is((select count(*)::int from public.users where phone = '9810501063'), 0,
  'no login exists for a number nobody proved');

-- Proved, but in the ten minutes another salon's login took the number.
set local role authenticated;
create temp table raced as select public.staff_login_begin('Kiran', '9810501064', 'staff') as b;
reset role;
select public.staff_login_record((select (b ->> 'challenge_id')::uuid from raced), 'tf-session-kiran');
select app_admin.add_salon_login('10501050-aaaa-4000-8000-00000000000f',
  '10501050-0000-4000-8000-000000000002', 'Kiran elsewhere', '9810501064', 'staff');
select is(
  (public.staff_login_complete((select (b ->> 'challenge_id')::uuid from raced),
     '10501050-1111-4000-8000-000000000001') ->> 'reason'),
  'number_in_use', 'completing checks the number again - one number, one salon');

set local role authenticated;
select is(
  (select count(*)::int from generate_series(1, 4) g
    where public.staff_login_begin('Spam', '9810501065', 'staff') ->> 'reason' = 'rate_limited'),
  1, 'a fourth code to one number in ten minutes is refused - every code is an SMS');

select is(
  (public.set_staff_login_active('10501050-1111-4000-8000-000000000001', false) ->> 'reason'),
  'owner_login',
  'the owner cannot switch their own login off');

select is(
  (public.set_staff_login_active((select (r ->> 'id')::uuid from owner_added), false) ->> 'ok'),
  'true',
  'and switches a stylist off when they leave');

-- Another salon's owner: that login does not exist for them.
select pg_temp.as_role('owner', '10501050-0000-4000-8000-000000000002');
select is(
  (public.set_staff_login_active((select (r ->> 'id')::uuid from owner_added), true) ->> 'reason'),
  'not_found',
  'another salon''s owner cannot touch this salon''s logins - not even see that they exist');

select pg_temp.as_role('manager', '10501050-0000-4000-8000-000000000001');
select throws_ok($q$select public.staff_login_begin('Sneha', '9810501062', 'staff')$q$,
  '42501', null, 'a manager cannot add logins - the owner decides who gets in');

select pg_temp.as_role('staff', '10501050-0000-4000-8000-000000000001');
select throws_ok($q$select * from public.list_staff_logins()$q$,
  '42501', null, 'nor can a stylist see who else has a login');

reset role;

select is(
  (select count(*)::int from public.audit_log
    where salon_id = '10501050-0000-4000-8000-000000000001' and actor_kind = 'owner'
      and action in ('login.added', 'login.deactivated')),
  2,
  'the owner''s acts are in the audit trail as the owner''s');

select * from finish();
