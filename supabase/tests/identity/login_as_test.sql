-- RELEASE GATE: staff and customer are separate doors and separate accounts
-- (0121). Never skipped, never deleted, never narrowed to pass.
--
--   * the staff door signs a salon's login in as staff - and nobody else: a
--     number the salon has not added makes no customer
--   * the customer door makes a customer even of the owner's own number - on
--     a DIFFERENT account, so the owner's staff session and their customer
--     session never share a row
--   * an app that does not say keeps the old rule (staff first)

select plan(9);

insert into auth.users (id) values
  ('b2b2b2b2-aaaa-4000-8000-00000000000f'),
  ('b2b2b2b2-aaaa-4000-8000-0000000000a1'),   -- the owner's STAFF account
  ('b2b2b2b2-aaaa-4000-8000-0000000000c1');   -- the owner's CUSTOMER account

insert into public.platform_admins (id, email, name, is_super, active)
values ('b2b2b2b2-aaaa-4000-8000-00000000000f', 'login-as@crayora.test', 'Op', true, true);

insert into public.salons (id, legal_name, display_name, join_code, status,
                           activated_by, activated_at)
values ('b2b2b2b2-0000-4000-8000-000000000001', 'Doors Salon Ltd', 'Doors Salon',
        'CRAY-DRSSAN', 'active', 'b2b2b2b2-aaaa-4000-8000-00000000000f', now());

insert into public.users (id, salon_id, role, name, phone, phone_hash, active)
values ('b2b2b2b2-5555-4000-8000-0000000000a1', 'b2b2b2b2-0000-4000-8000-000000000001',
        'owner', 'Owner', '9855500001', app.phone_hash('9855500001'), true);

create or replace function pg_temp.verified(p_phone text, p_as text)
returns uuid language plpgsql as $$
declare v uuid;
begin
  v := public.otp_record_challenge(p_phone, 'b2b2b2b2-0000-4000-8000-000000000001',
                                   'mc-' || p_phone || p_as || random()::text, 'salon');
  perform public.otp_choose_role(v, p_as);
  return v;
end $$;

-- Records the account a login created. If the doors were ever merged again,
-- this would collide - and the gate must then FAIL, not crash.
create or replace function pg_temp.link(p_challenge uuid, p_auth uuid)
returns void language plpgsql as $$
begin
  perform public.otp_link_identity(p_challenge, p_auth);
exception when unique_violation then
  null;
end $$;

-- The owner, through the staff door.
create temp table s1 as select pg_temp.verified('9855500001', 'staff') as id;
select is((public.otp_complete((select id from s1)) ->> 'kind'), 'staff',
  'the staff door signs into a staff account');
select pg_temp.link((select id from s1), 'b2b2b2b2-aaaa-4000-8000-0000000000a1');
select is(
  public.otp_finish_login((select id from s1), 'b2b2b2b2-aaaa-4000-8000-0000000000a1') ->> 'outcome',
  'staff', 'and the owner is signed in as staff');

-- The same number, through the customer door.
create temp table c1 as select pg_temp.verified('9855500001', 'customer') as id;
select is((public.otp_complete((select id from c1)) ->> 'auth_user_id'), null,
  'the customer door does NOT reuse the staff account - it is a separate one');
select pg_temp.link((select id from c1), 'b2b2b2b2-aaaa-4000-8000-0000000000c1');
select is(
  public.otp_finish_login((select id from c1), 'b2b2b2b2-aaaa-4000-8000-0000000000c1') ->> 'outcome',
  'bound', 'and the owner becomes a customer of the salon, on that account');

select is(
  (public.custom_access_token_hook(jsonb_build_object(
     'user_id', 'b2b2b2b2-aaaa-4000-8000-0000000000a1', 'claims', '{}'::jsonb)) -> 'claims' ->> 'app_role'),
  'owner', 'the staff account''s sessions are the owner''s');
select is(
  (public.custom_access_token_hook(jsonb_build_object(
     'user_id', 'b2b2b2b2-aaaa-4000-8000-0000000000c1', 'claims', '{}'::jsonb)) -> 'claims' ->> 'app_role'),
  'customer', 'the customer account''s sessions are a customer''s - the two never mix');
select is(
  (select count(*)::int from public.customers where auth_user_id = 'b2b2b2b2-aaaa-4000-8000-0000000000a1'),
  0, 'no customer row hangs off the staff account');

-- A number the salon has not added, at the staff door.
create temp table s2 as select pg_temp.verified('9855500002', 'staff') as id;
select public.otp_complete((select id from s2));
insert into auth.users (id) values ('b2b2b2b2-aaaa-4000-8000-0000000000d1');
select is(
  public.otp_finish_login((select id from s2), 'b2b2b2b2-aaaa-4000-8000-0000000000d1') ->> 'reason',
  'not_staff', 'the staff door refuses a number the salon has not added');
select is(
  (select count(*)::int from public.customers where phone_hash = app.phone_hash('9855500002')),
  0, 'and makes no customer of it instead');

select * from finish();
