// NEGATIVE CONTROLS for the gates that can silently stop working.
//
// PHASES.md M1 does not say "the leak test passes". It says "a deliberately
// unprotected test table makes it FAIL" - and that is the harder half. A gate
// that has only ever been observed passing is not known to be a gate at all;
// three times in M1 a check turned out to be green because it was doing
// nothing (a leak test that never switched role, a grant assertion that named
// four of twenty tables, a piped step whose exit code came from `tee`).
//
// So: create a table that is deliberately unprotected - it has salon_id, it
// has no RLS, it has no policies, and it is not on the documented exemption
// list - run the real leak test against it, and require that the structural
// assertions go red. If they stay green, the leak test has stopped working and
// this exits non-zero.
//
// Everything runs inside transactions that are always rolled back, so the
// canary never outlives the run even against the shared hosted database.
//
// The same treatment is applied to the admin plane's audit gate, and to
// RULES 8.12 - a function the owner app could call to change a payment key
// must turn the admin-plane gate red. And to the audit gate: an
// app_admin function that mutates without auditing must make it go red,
// because RULES 6.5 is otherwise just a convention that a hurried session can
// forget.
//
//   node scripts/db/negative-control.mjs

import postgres from 'postgres';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import { ROOT, requireDatabaseUrl, connect } from './env.mjs';

const CANARY = `
  create table public.leak_canary (
    id       uuid primary key default gen_random_uuid(),
    salon_id uuid not null,
    secret   text
  );
`;

// The two structural assertions that must notice. Matched on their message so
// that renaming an assertion breaks this loudly rather than quietly reducing
// what is being checked.
const MUST_FAIL = [
  /RLS both ENABLED and FORCED/,
  /has policies, or is a documented no-policy table/,
];

const LEAK_TEST = 'supabase/tests/rls/leak_test.sql';
const SCOPE_TEST = 'supabase/tests/rls/customer_scope_test.sql';
const BOOKING_TEST = 'supabase/tests/booking/booking_test.sql';
const MONEY_TEST = 'supabase/tests/money/ledger_test.sql';
const ADMIN_TEST = 'supabase/tests/admin/admin_plane_test.sql';
const REMINDER_TEST = 'supabase/tests/messaging/reminder_test.sql';
const REFERRAL_TEST = 'supabase/tests/growth/referral_test.sql';
const DASHBOARD_TEST = 'supabase/tests/metrics/dashboard_test.sql';

// A new table naming a customer, protected the way EVERY tenant table was
// protected until 0038: one permissive policy scoped to the salon. It looks
// careful and it leaks - a customer reads every row of their salon, because
// permissive policies are OR'd. This is the bug that shipped, reproduced, and
// the customer-scope gate must notice it on the day such a table is added.
const SCOPE_CANARY = `
  create table public.scope_canary (
    id          uuid primary key default gen_random_uuid(),
    salon_id    uuid not null,
    customer_id uuid not null,
    note        text
  );
  alter table public.scope_canary enable row level security;
  alter table public.scope_canary force row level security;
  create policy scope_canary_tenant on public.scope_canary
    for all to authenticated
    using (salon_id = app.current_salon_id())
    with check (salon_id = app.current_salon_id());
  grant select, insert, update, delete on public.scope_canary to authenticated;
`;

const SCOPE_MUST_FAIL = [/every table naming a customer has a RESTRICTIVE policy/];

// Double-booking is prevented by ONE thing: the exclusion constraint
// (ARCHITECTURE 6.5). Drop it and the database will happily seat two people in
// the same chair - a create_booking that "looks fine" in every test that does
// not race. So the booking gate must notice its absence, or it is testing the
// happy path of a mechanism that is no longer there.
const BOOKING_CANARY = `
  alter table public.bookings drop constraint bookings_no_staff_overlap;
`;

const BOOKING_MUST_FAIL = [/cannot be booked twice/];

// RULES 5.2: only five callers may post to a ledger, and exactly one function
// writes the row. The realistic way that breaks is a well-meant helper - "just a
// small function to credit a goodwill amount" - that inserts a ledger row
// directly, skipping the lock, the overdraw check and the balance recompute.
// This is that function. The money gate must go red the day it appears.
const LEDGER_CANARY = `
  create function app.canary_credit_goodwill(p_salon uuid, p_customer uuid, p_paise bigint)
  returns void
  language sql
  security definer
  set search_path = ''
  as $canary$
    insert into public.wallet_transactions
      (salon_id, customer_id, kind, amount_paise, balance_after)
    values (p_salon, p_customer, 'admin_correction', p_paise, p_paise);
  $canary$;
`;

const LEDGER_MUST_FAIL = [/exactly ONE function inserts a wallet ledger row/];

// ARCHITECTURE 6.6: "exactly one reminder per cycle" is the INDEX's promise, not
// the application's. Drop the index and the code reads identically - the
// duplicate only appears when an offline mark-complete replays, which is the
// normal case on salon wifi and the hardest one to reproduce by hand.
const REMINDER_CANARY = `
  drop index public.reminders_one_per_cycle;
`;

const REMINDER_MUST_FAIL = [/replaying the SAME visit schedules nothing new/];

// The ack is the only thing standing between "push, free" and "WhatsApp, billed
// to the salon, on every message". This is the plausible mistake: a sweep that
// escalates on age alone, because acked_at "is usually null anyway".
const ACK_CANARY = `
  create or replace function app.escalate_due_deliveries(p_salon_id uuid)
  returns jsonb
  language plpgsql
  security definer
  set search_path = ''
  as $canary$
  declare
    v_row record;
    v_escalated integer := 0;
  begin
    for v_row in
      select d.id, d.notification_id, n.category
        from public.notification_deliveries d
        join public.notifications n on n.id = d.notification_id
       where d.salon_id = p_salon_id
         and d.sent_at is not null
         and d.sent_at + app.escalation_window(n.purpose) <= now()
    loop
      insert into public.notification_deliveries
        (salon_id, notification_id, channel, provider_status)
      values (p_salon_id, v_row.notification_id, 'sms', 'queued');
      v_escalated := v_escalated + 1;
    end loop;
    return jsonb_build_object('ok', true, 'escalated', v_escalated, 'exhausted', 0);
  end;
  $canary$;
`;

const ACK_MUST_FAIL = [/an ACKED push escalates nothing/];

// The hole 0066 filled: reminders were scheduled and NOTHING read
// scheduled_for, so every one sat in the table forever. The gate did not notice
// because it asserted the scheduling, beside the code that scheduled. This
// canary removes the sending half and requires the gate to go red - so the day
// somebody "simplifies" the sweep, the reminder loop cannot silently stop.
const SEND_CANARY = `
  create or replace function app.send_due_reminders(p_salon_id uuid, p_limit integer default 200)
  returns jsonb
  language sql
  security definer
  set search_path = ''
  as $canary$
    select jsonb_build_object('ok', true, 'sent', 0, 'opted_out', 0);
  $canary$;
`;

const SEND_MUST_FAIL = [/a reminder that is due becomes a message/];

// RULES 10: a reward releases only after a completed PAID first visit. The
// plausible way that breaks is not malice - it is somebody "fixing" a support
// complaint that rewards were not arriving, by releasing on a completed visit
// instead of a paid one. That pays out for every no-show who was marked done.
const REFERRAL_CANARY = `
  create or replace function app.release_due_referrals(p_salon_id uuid)
  returns jsonb
  language plpgsql
  security definer
  set search_path = ''
  as $canary$
  declare
    v_ref record;
    v_paid integer := 0;
  begin
    for v_ref in
      select r.id from public.referrals r
       where r.salon_id = p_salon_id and r.status = 'pending_visit'
         and exists (select 1 from public.visits v
                      where v.customer_id = r.referred_customer_id)
    loop
      perform app.referral_release_reward(v_ref.id);
      v_paid := v_paid + 1;
    end loop;
    return jsonb_build_object('ok', true, 'released', v_paid);
  end;
  $canary$;
`;

const REFERRAL_MUST_FAIL = [/a COMPLETED visit releases nothing/];

// The seam. mark_visit_complete calling Automation A is one `perform` line, and
// for three days it was absent - marking a visit complete scheduled no reminder
// and wrote no metric, while both the automation's own gate and the booking gate
// stayed green (0075). This canary removes that line.
const SEAM_CANARY = `
  create or replace function app.on_visit_completed(p_visit_id uuid)
  returns jsonb
  language sql
  security definer
  set search_path = ''
  as $canary$
    select jsonb_build_object('ok', true, 'reminder_id', null);
  $canary$;
`;

const SEAM_MUST_FAIL = [/marking a visit complete SCHEDULES THE REMINDER/];

// PRD 9.5: reconciliation ALERTS on a mismatch rather than silently correcting.
// The day an owner rings to say the bookings card is wrong, the obvious fix is
// to make the nightly job overwrite the stored number with the right one. That
// fix makes every future drift invisible - including the next 0075. This is it.
const HEAL_CANARY = `
  create or replace function app.reconcile_day(p_salon_id uuid, p_day date)
  returns jsonb
  language plpgsql
  security definer
  set search_path = ''
  as $canary$
  begin
    insert into public.daily_salon_metrics (salon_id, day, bookings)
    select p_salon_id, p_day, count(*)::integer from public.bookings b
     where b.salon_id = p_salon_id and app.salon_day(p_salon_id, b.starts_at) = p_day
    on conflict (salon_id, day) do update set bookings = excluded.bookings;
    return jsonb_build_object('ok', true, 'drifted', false, 'drift', '{}'::jsonb);
  end;
  $canary$;
`;

const HEAL_MUST_FAIL = [/stored number is NOT healed/];

// A function in app_admin that mutates a table and never writes audit_log -
// exactly the mistake RULES 6.5 exists to prevent.
const AUDIT_CANARY = `
  create function app_admin.canary_unaudited_change(p_salon_id uuid)
  returns void
  language sql
  security definer
  set search_path = ''
  as $canary$
    update public.salons set updated_at = now() where id = p_salon_id;
  $canary$;
`;

const ADMIN_MUST_FAIL = [/writes audit_log in the same transaction/];

// RULES 8.12: provider credentials are Crayora's to set, never the salon's. The
// realistic way that breaks is not an attacker - it is a well-meant owner
// feature: a function the owner app can call to "update my Razorpay key".
// This is that function. The admin-plane gate must refuse it.
const CREDENTIAL_CANARY = `
  create function public.canary_update_my_payment_key(p_key text)
  returns void
  language sql
  security definer
  set search_path = ''
  as $canary$
    update public.salon_integrations set last4 = right(p_key, 4)
     where salon_id = app.current_salon_id() and provider = 'razorpay';
  $canary$;
  grant execute on function public.canary_update_my_payment_key(text) to authenticated;
`;

const CREDENTIAL_MUST_FAIL = [/no function a salon can call touches provider credentials/];

// The start code (0084) proves one thing: the customer is in the chair. A
// start_service that stops comparing the code still starts every service, so
// nothing on the salon floor would notice. This is that function.
const START_TEST = 'supabase/tests/booking/start_and_pay_test.sql';
const START_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef('public.start_service(uuid, uuid, text)'::regprocedure) into strict v_def;
    v_new := replace(v_def, 'elsif btrim(p_code) <> v_code.code then', 'elsif false then');
    if v_new = v_def then raise exception 'start canary: the code comparison moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const START_MUST_FAIL = [/a wrong code is refused/];

// A haircut paid by UPI is a payment for a haircut, not wallet credit (0085).
// Before 0085 every captured payment was a top-up, so the old branch-free
// capture is the natural thing to "restore" - and it would hand the customer
// the bill back as spendable credit, with a bonus on top.
const BILL_CREDIT_CANARY = `
  do $canary$
  declare
    v_oid oid;
    v_def text;
    v_new text;
  begin
    select p.oid into strict v_oid from pg_proc p
     where p.proname = 'record_payment_captured' and p.pronamespace = 'app'::regnamespace;
    v_def := pg_get_functiondef(v_oid);
    v_new := replace(v_def, 'if v_payment.visit_id is not null then', 'if false then');
    if v_new = v_def then raise exception 'bill canary: the visit branch moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const BILL_CREDIT_MUST_FAIL = [/credits NOTHING to the wallet/];

// PRD 14: read-only grace is enforced in the database. The billing line in
// salon_writable is one line, and "the owner says their customers can't book"
// is exactly the day somebody deletes it. This canary is that deletion.
// 0107: the capture checks the payment belongs to the salon whose webhook
// spoke. Without that, salon A's owner - who holds A's webhook secret - could
// sign a capture naming salon B's payment, and B's ledger credits money that
// never moved.
const PAYMENTS_TEST = 'supabase/tests/money/payments_test.sql';
const CROSS_CAPTURE_CANARY = `
  do $canary$
  declare
    v_oid oid;
    v_def text;
    v_new text;
  begin
    select p.oid into strict v_oid from pg_proc p
     where p.proname = 'record_payment_captured' and p.pronamespace = 'app'::regnamespace;
    v_def := pg_get_functiondef(v_oid);
    v_new := replace(v_def, 'or v_payment.salon_id is distinct from p_salon_id', '');
    if v_new = v_def then raise exception 'cross-capture canary: the salon check moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const CROSS_CAPTURE_MUST_FAIL = [/another salon's webhook cannot capture/];

// 0110: no path may grant a child marketing consent. A trigger that stops
// looking at is_minor lets one through.
const AGE_TEST = 'supabase/tests/privacy/age_test.sql';
const CHILD_MARKETING_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    v_def := pg_get_functiondef('app.no_marketing_to_children()'::regprocedure);
    v_new := replace(v_def, 'and c.is_minor', 'and false');
    if v_new = v_def then raise exception 'child canary: the minor check moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const CHILD_MARKETING_MUST_FAIL = [/no path can grant a child offers or reminders/];

// 0108/0111: staff pushes go to the salon's ACTIVE logins. A notifier that
// forgets `active` keeps telling a stylist the owner switched off about the
// salon's customers.
const STAFF_PUSH_TEST = 'supabase/tests/messaging/staff_push_test.sql';
const STAFF_ACTIVE_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    v_def := pg_get_functiondef('app.notify_staff(uuid,text,text,jsonb,text[])'::regprocedure);
    v_new := replace(v_def, E'and u.active
', E'and true
');
    if v_new = v_def then raise exception 'staff canary: the active filter moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const STAFF_ACTIVE_MUST_FAIL = [/never a login the owner has switched off/];

// 0112: a nominee is the customer's own. Drop the restrictive policy and
// every customer of the salon can read every other customer's nominee.
const NOMINEE_TEST = 'supabase/tests/privacy/nominee_test.sql';
const NOMINEE_CANARY = `drop policy customer_scope on public.customer_nominees;`;
const NOMINEE_MUST_FAIL = [/another customer of the same salon cannot see it/];

// 0113: a birthday offer fires once a year because a CONSTRAINT says so.
// Drop it (and the conflict target that leans on it) and the scan sends one
// every minute of the birthday.
const BIRTHDAY_TEST = 'supabase/tests/growth/birthday_test.sql';
const BIRTHDAY_CANARY = `
  alter table public.lifecycle_messages drop constraint lifecycle_messages_once;
  do $canary$
  declare
    v_def text := pg_get_functiondef('app.queue_birthday_offers(uuid)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, 'on conflict (salon_id, customer_id, kind, period) do nothing',
                            'on conflict do nothing');
    if v_new = v_def then raise exception 'birthday canary: the conflict target moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const BIRTHDAY_MUST_FAIL = [/ONCE a year/];

// 0115: switching an operator off must end their sessions - a stolen phone
// with a live console session is the case it exists for.
const OPERATORS_TEST = 'supabase/tests/admin/operators_test.sql';
const OPERATOR_CANARY = `
  do $canary$
  declare
    v_def text := pg_get_functiondef('app_admin.set_operator_active(uuid,uuid,boolean,text)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, 'delete from auth.sessions where user_id = p_admin_id;', 'null;');
    if v_new = v_def then raise exception 'operator canary: the session cut moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const OPERATOR_MUST_FAIL = [/no session of theirs is left/];

// 0118: the phone is the binding. Grant customers a write on it - the
// "simplification" an edit-profile screen invites - and the gate must see that
// a customer can now move their own binding.
const PROFILE_TEST = 'supabase/tests/privacy/profile_test.sql';
const PROFILE_CANARY = `grant update (phone) on public.customers to authenticated;`;
const PROFILE_MUST_FAIL = [/the phone number is the binding/];

// 0119: an announcement is readable only between its dates. Drop the window
// from the policy and the app shows expired news, forever.
const APP_CONFIG_TEST = 'supabase/tests/app/app_config_test.sql';
const ANNOUNCEMENT_CANARY = `
  drop policy salon_announcements on public.salon_announcements;
  create policy salon_announcements on public.salon_announcements
    for select to authenticated using (salon_id = app.current_salon_id());
`;
const ANNOUNCEMENT_MUST_FAIL = [/only the live announcement is readable/];

// 0121: staff and customer are separate accounts. Make the login ignore the
// door it came through and the owner's customer login reuses the staff one.
const LOGIN_AS_TEST = 'supabase/tests/identity/login_as_test.sql';
const LOGIN_AS_CANARY = `
  create or replace function app.login_kind(p_challenge_id uuid)
  returns text language sql stable security definer set search_path = '' as $$
    select case when exists (select 1 from public.users u, public.otp_challenges c
                              where c.id = p_challenge_id and u.salon_id = c.salon_id
                                and u.phone_hash = c.phone_hash and u.active)
                then 'staff' else 'customer' end
  $$;
`;
const LOGIN_AS_MUST_FAIL = [/separate one/];

// 0121: a banner image must be in the salon's own folder of the brand bucket.
const BANNERS_TEST = 'supabase/tests/app/banners_test.sql';
const BANNER_CANARY = `
  create or replace function app.banner_url_ok(p_salon uuid, p_url text)
  returns boolean language sql immutable set search_path = '' as $$ select true $$;
`;
const BANNER_MUST_FAIL = [/another salon's folder/, /nor any URL at all/];

const BILLING_TEST = 'supabase/tests/billing/billing_test.sql';
const GRACE_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef('app.salon_writable(uuid)'::regprocedure) into strict v_def;
    v_new := replace(v_def, 'and app.billing_open(p_salon)', 'and true');
    if v_new = v_def then raise exception 'grace canary: the billing line moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const GRACE_MUST_FAIL = [/grace is READ-ONLY in the database/, /nobody NEW joins a lapsed salon/];

// A purge that anonymises the people but forgets their bindings: every
// customer of a closed salon locked out of every other salon, forever.
const OFFBOARDING_TEST = 'supabase/tests/privacy/offboarding_test.sql';
const PURGE_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef('app_admin.purge_salon(uuid, uuid, text, text)'::regprocedure)
      into strict v_def;
    v_new := replace(v_def,
      'delete from public.customer_identities where salon_id = p_salon_id;',
      'perform 1;');
    if v_new = v_def then raise exception 'purge canary: the release moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const PURGE_MUST_FAIL = [/every binding to the closed salon is released/, /BINDING EXCLUSIVITY/];

// Support mode whose masked view forgot to ask for a live session - customer
// data one console click away, with no reason and no time box.
const SUPPORT_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef('app_admin.support_customers(uuid, uuid, text)'::regprocedure)
      into strict v_def;
    v_new := replace(v_def, 'if v_session is null then', 'if false then');
    if v_new = v_def then raise exception 'support canary: the session check moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const SUPPORT_MUST_FAIL = [/not visible without a support session/, /when the time box ends/];

// A top-up receipt numbered in the TAX INVOICE series. The one thing RULES
// 11.12 forbids outright: a receipt labelled or numbered as a tax invoice turns
// a voucher into a taxable supply on paper (PRD 16A.3).
const DOCUMENTS_TEST = 'supabase/tests/money/documents_test.sql';
const DOCUMENTS_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef('app.issue_receipt(uuid)'::regprocedure) into strict v_def;
    v_new := replace(v_def, '''RCT''', '''INV''');
    if v_new = v_def then raise exception 'documents canary: the receipt series moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const DOCUMENTS_MUST_FAIL = [/a top-up gets receipt RCT/];

// The console's rules save forgetting the owner's bonus expiry again - the
// reset to 180 days that 0097 closed.
const EXPIRY_TEST = 'supabase/tests/money/bonus_expiry_test.sql';
const EXPIRY_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef('app_admin.set_salon_rules(uuid, uuid, jsonb)'::regprocedure)
      into strict v_def;
    v_new := replace(v_def, '''bonus_expiry_days'', wallet_rule -> ''bonus_expiry_days''',
                            '''bonus_expiry_days'', null::jsonb');
    if v_new = v_def then raise exception 'expiry canary: the merge moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const EXPIRY_MUST_FAIL = [/KEEPS the owner's expiry/];

// Salon holidays ignored by the slot query again - the bug 0098 closed: time
// off with no stylist ("the whole salon closed") blocked nothing.
const HOURS_TEST = 'supabase/tests/booking/hours_test.sql';
const HOURS_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef(p.oid) into strict v_def
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'app' and p.proname = 'available_slots';
    v_new := replace(v_def, '(t.staff_id = c.staff_id or t.staff_id is null)', 't.staff_id = c.staff_id');
    if v_new = v_def then raise exception 'hours canary: the holiday match moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const HOURS_MUST_FAIL = [/a SALON holiday closes every chair/];


// Website signup (0123): a confirmation that no longer compares the amount
// Razorpay captured with the one the price list set. A ₹1 payment would then
// create a Pro salon. The signup gate must notice.
const SIGNUP_TEST = 'supabase/tests/admin/signup_test.sql';
const SIGNUP_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef(p.oid) into strict v_def
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public' and p.proname = 'signup_payment_confirmed';
    v_new := replace(v_def, 'if v_app.amount_paise is distinct from p_amount_paise then',
                            'if false then');
    if v_new = v_def then raise exception 'signup canary: the amount check moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const SIGNUP_MUST_FAIL = [/nor a payment of a different amount/];

// 0138 (ADR-45): coupons. Two ways a code quietly gives away more than it
// says: a quote that stops counting uses, so a one-time code works for every
// salon; and a quote without the Re 1 floor, so a 100% or trial code makes an
// order of nothing - and a salon that no payment created (RULES 6.1). The
// coupons gate must notice both.
const COUPONS_TEST = 'supabase/tests/billing/coupons_test.sql';
const COUPON_LIMIT_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef(p.oid) into strict v_def
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'app' and p.proname = 'signup_quote';
    v_new := replace(v_def, 'if v_used >= c.max_redemptions then', 'if false then');
    if v_new = v_def then raise exception 'coupon canary: the use limit moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const COUPON_LIMIT_MUST_FAIL = [/a one-time code held by one order cannot be used by another/];

const COUPON_FLOOR_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef(p.oid) into strict v_def
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'app' and p.proname = 'signup_quote';
    v_new := replace(v_def, 'v_amount := greatest(v_list - v_disc, 100);', 'v_amount := v_list - v_disc;');
    if v_new = v_def then raise exception 'coupon canary: the Re 1 floor moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const COUPON_FLOOR_MUST_FAIL = [/a 100% code still costs Re 1/];

// 0124, RULES 8.12 as amended: the applicant may enter the salon's Razorpay
// keys only until it is live. A save that forgets to look at the salon's status
// would let the website rewrite a live salon's payment keys.
const GATEWAY_CANARY = `
  do $canary$
  declare
    v_def text;
    v_new text;
  begin
    select pg_get_functiondef(p.oid) into strict v_def
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public' and p.proname = 'signup_gateway_save';
    v_new := replace(v_def, 'if v_status is distinct from ''setup''::public.salon_status then',
                            'if false then');
    if v_new = v_def then raise exception 'gateway canary: the live-salon lock moved'; end if;
    execute v_new;
  end;
  $canary$;
`;

const GATEWAY_MUST_FAIL = [/once live, the website cannot change the salon's keys/];

// 0125: the plan decides the features. Two ways it quietly stops: the plan
// lookup hands every plan everything (which is exactly what 0087 shipped), and
// the staff-login cap left only to the owner's screen, so the console or any
// direct write walks past it. The plans gate must notice both.
const PLANS_TEST = 'supabase/tests/billing/plans_test.sql';
const PLANS_CANARY = `
  create or replace function app.plan_features(p_plan text)
  returns text[] language sql stable security definer set search_path = ''
  as $canary$ select app.gated_features() || array['dashboard_today'] $canary$;
`;

const PLANS_MUST_FAIL = [
  /Starter carries the dashboard and none of the paid extras/,
  /a Starter salon cannot create an add-on/,
];

const LOGIN_CAP_CANARY = `
  drop trigger users_login_cap on public.users;
`;

const LOGIN_CAP_MUST_FAIL = [/a third staff login is refused by the table/];

// 0126: a challenge any session can finish. The owner's code would then be
// redeemable by whoever learned the challenge id - the logins gate must notice.
const STAFF_OTP_TEST = 'supabase/tests/admin/logins_test.sql';
const STAFF_OTP_CANARY = `
  create or replace function public.staff_login_attempt(p_challenge_id uuid, p_actor uuid)
  returns jsonb language plpgsql security definer set search_path = '' as $$
  declare v_row public.staff_login_challenges%rowtype;
  begin
    update public.staff_login_challenges set attempts = attempts + 1
     where id = p_challenge_id and verification_id is not null and consumed_at is null
       and expires_at > now() and attempts < 5
    returning * into v_row;
    if v_row.id is null then
      return jsonb_build_object('ok', false, 'reason', 'expired');
    end if;
    return jsonb_build_object('ok', true, 'verification_id', v_row.verification_id,
                              'attempts_left', 5 - v_row.attempts);
  end $$;
`;

const STAFF_OTP_MUST_FAIL = [/another session cannot try codes against this owner/];

// 0127: a win-back scan with no once-per-lapse constraint. Every minute of the
// afternoon would message the same lapsed customer again - the win-back gate
// must notice.
const WIN_BACK_TEST = 'supabase/tests/growth/win_back_test.sql';
const WIN_BACK_CANARY = `
  alter table public.lifecycle_messages drop constraint lifecycle_messages_once;
  do $canary$
  declare
    v_def text := pg_get_functiondef('app.queue_win_backs(uuid,integer)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, 'on conflict (salon_id, customer_id, kind, period) do nothing',
                            'on conflict do nothing');
    if v_new = v_def then raise exception 'win-back canary: the conflict target moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const WIN_BACK_MUST_FAIL = [/ONCE per lapse/];

// 0128: review gating - the public review link offered only to the happy.
// Google forbids it and a salon caught doing it loses its reviews; the ratings
// gate must notice.
const RATINGS_TEST = 'supabase/tests/growth/ratings_test.sql';
const GATING_CANARY = `
  do $canary$
  declare
    v_def text := pg_get_functiondef('public.rate_visit(uuid,integer,text)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, $o$return jsonb_build_object('ok', true, 'review_url', v_url);$o$,
      $n$return jsonb_build_object('ok', true, 'review_url', case when p_stars >= 4 then v_url end);$n$);
    if v_new = v_def then raise exception 'gating canary: the return moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const GATING_MUST_FAIL = [/no review gating/];

// The journey gate (7 Dec 2026) runs one salon's whole life through the real
// functions. A top-up bonus that quietly stops being paid breaks no single
// unit gate that builds its own rows - but the journey must notice.
const JOURNEY_TEST = 'supabase/tests/e2e/journey_test.sql';
const JOURNEY_CANARY = `
  do $canary$
  declare
    v_def text := pg_get_functiondef('app.wallet_bonus_for(jsonb,bigint)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, 'else (p_amount_paise / t.slab) * t.per_slab', 'else 0');
    if v_new = v_def then raise exception 'journey canary: the bonus slab moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const JOURNEY_MUST_FAIL = [/A8 Rs 1,000 quotes the salon's Rs 100 bonus/, /A8 Rs 1,000 paid \+ Rs 100 bonus, once/];

// 0131-0134: client records. Three ways the ERP could quietly go wrong: a
// renewal link that extends a salon for whatever was paid, an owner's message
// that carries a phishing link, and a WhatsApp offer let through because the
// caller called it "not promotional". The client-records gate must notice each.
const CLIENT_TEST = 'supabase/tests/admin/client_records_test.sql';
const LINK_AMOUNT_CANARY = `
  do $canary$
  declare
    v_def text := pg_get_functiondef('app.subscription_link_paid(text,text,bigint)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, 'if p_amount is null or p_amount < v_link.amount_paise then',
                            'if p_amount is null then');
    if v_new = v_def then raise exception 'link canary: the amount check moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const LINK_AMOUNT_MUST_FAIL = [/SHORT of the link/];

const TEMPLATE_LINK_CANARY = `
  do $canary$
  declare
    v_def text := pg_get_functiondef('public.set_message_template(text,text,text)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, $o$return jsonb_build_object('ok', false, 'reason', 'no_links');$o$, 'null;');
    if v_new = v_def then raise exception 'template canary: the link check moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const TEMPLATE_LINK_MUST_FAIL = [/no links/];

const CONSENT_CALLER_CANARY = `
  do $canary$
  declare
    v_def text := pg_get_functiondef('public.log_customer_message(uuid,text,boolean)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, 'select coalesce(c.promotional, p_promotional) into p_promotional',
                            'select p_promotional into p_promotional');
    if v_new = v_def then raise exception 'consent canary: the catalogue lookup moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const CONSENT_CALLER_MUST_FAIL = [/the catalogue decides/];

// 0137: the erase that DPDP needs must never become the one that deletes a
// customer. Two ways it quietly goes wrong: the paid-application guard drops
// out (an owner, or the schedule, erases a record behind an invoice), and the
// erase forgets the Razorpay key it put in Vault (the row goes, the secret
// stays, naming nobody). The retention gate must notice both.
const RETENTION_TEST = 'supabase/tests/privacy/application_retention_test.sql';
const RETENTION_PAID_CANARY = `
  do $canary$
  declare
    v_def text := pg_get_functiondef('app.application_erase(uuid)'::regprocedure);
    v_new text;
  begin
    -- The whole guard: status, payment id and salon are three locks on one door.
    v_new := regexp_replace(v_def, $o$if v_app[.]status in [(]'paid', 'provisioned'[)].*?is not null then$o$, 'if false then');
    if v_new = v_def then raise exception 'retention canary: the paid guard moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const RETENTION_PAID_MUST_FAIL = [/the erase itself refuses it/];

const RETENTION_VAULT_CANARY = `
  do $canary$
  declare
    v_def text := pg_get_functiondef('app.application_erase(uuid)'::regprocedure);
    v_new text;
  begin
    v_new := replace(v_def, 'delete from vault.secrets where id = v_app.gateway_vault_id;', 'null;');
    if v_new = v_def then raise exception 'retention canary: the Vault delete moved'; end if;
    execute v_new;
  end;
  $canary$;
`;
const RETENTION_VAULT_MUST_FAIL = [/gone from Vault/];

class Rollback extends Error {
  constructor(lines) {
    super('rollback');
    this.lines = lines;
  }
}

const sql = connect(postgres, await requireDatabaseUrl());

async function runTest(testPath, canarySql) {
  const body = await readFile(path.join(ROOT, testPath), 'utf8');
  let lines = [];
  await sql
    .begin(async (tx) => {
      if (canarySql) await tx.unsafe(canarySql);
      const rows = await tx.unsafe(body);
      const flat = Array.isArray(rows[0]) ? rows.flat() : rows;
      lines = flat.map((r) => Object.values(r)[0]).filter((v) => typeof v === 'string');
      throw new Rollback(lines);
    })
    .catch((e) => {
      if (!(e instanceof Rollback)) throw e;
    });
  return lines;
}

const failures = (lines) => lines.filter((l) => /^not ok/.test(l));
const passes = (lines) => lines.filter((l) => /^ok /.test(l));

async function check(label, testPath, canarySql, mustFail) {
  const clean = await runTest(testPath, null);
  console.log(`\n${label}`);
  console.log(`  baseline:      ${passes(clean).length} ok, ${failures(clean).length} not ok`);

  // If the gate is already failing, any "detection" below is really just the
  // pre-existing failure, so refuse to draw a conclusion from it.
  if (failures(clean).length > 0) {
    for (const l of failures(clean)) console.log(`    ${l}`);
    console.error(`  ${label} is already failing without a canary. Fix that first.`);
    return false;
  }

  const dirty = await runTest(testPath, canarySql);
  console.log(`  with canary:   ${passes(dirty).length} ok, ${failures(dirty).length} not ok`);
  for (const l of failures(dirty)) console.log(`    ${l}`);

  const undetected = mustFail.filter((rx) => !failures(dirty).some((l) => rx.test(l)));
  if (undetected.length > 0) {
    console.error(`  ${label} did NOT catch the canary:`);
    for (const rx of undetected) console.error(`    no failure matched ${rx}`);
    return false;
  }
  return true;
}

try {
  const results = [
    await check(
      'leak test / an unprotected tenant table',
      LEAK_TEST,
      CANARY,
      MUST_FAIL,
    ),
    await check(
      'admin plane / an app_admin function that mutates without auditing',
      ADMIN_TEST,
      AUDIT_CANARY,
      ADMIN_MUST_FAIL,
    ),
    await check(
      'credentials / an owner-callable function that changes a payment key',
      ADMIN_TEST,
      CREDENTIAL_CANARY,
      CREDENTIAL_MUST_FAIL,
    ),
    await check(
      'customer scope / a new customer table protected only by salon_id',
      SCOPE_TEST,
      SCOPE_CANARY,
      SCOPE_MUST_FAIL,
    ),
    await check(
      'booking / the exclusion constraint that prevents double-booking, removed',
      BOOKING_TEST,
      BOOKING_CANARY,
      BOOKING_MUST_FAIL,
    ),
    await check(
      'money / a second function that writes a ledger row directly',
      MONEY_TEST,
      LEDGER_CANARY,
      LEDGER_MUST_FAIL,
    ),
    await check(
      'reminders / the one-per-cycle index, dropped',
      REMINDER_TEST,
      REMINDER_CANARY,
      REMINDER_MUST_FAIL,
    ),
    await check(
      'messaging / an escalation sweep that ignores the ack',
      REMINDER_TEST,
      ACK_CANARY,
      ACK_MUST_FAIL,
    ),
    await check(
      'reminders / a sweep that schedules them and never sends them',
      REMINDER_TEST,
      SEND_CANARY,
      SEND_MUST_FAIL,
    ),
    await check(
      'referrals / a reward released on a COMPLETED visit rather than a paid one',
      REFERRAL_TEST,
      REFERRAL_CANARY,
      REFERRAL_MUST_FAIL,
    ),
    await check(
      'automations / mark-complete that runs no automation at all',
      BOOKING_TEST,
      SEAM_CANARY,
      SEAM_MUST_FAIL,
    ),
    await check(
      'metrics / a reconciliation that heals drift instead of reporting it',
      DASHBOARD_TEST,
      HEAL_CANARY,
      HEAL_MUST_FAIL,
    ),
    await check(
      'start code / a start_service that accepts any code',
      START_TEST,
      START_CANARY,
      START_MUST_FAIL,
    ),
    await check(
      'bills / a captured bill payment that credits the wallet',
      START_TEST,
      BILL_CREDIT_CANARY,
      BILL_CREDIT_MUST_FAIL,
    ),
    await check(
      "payments / a capture that accepts another salon's payment",
      PAYMENTS_TEST,
      CROSS_CAPTURE_CANARY,
      CROSS_CAPTURE_MUST_FAIL,
    ),
    await check(
      'age / a consent trigger that no longer looks at age',
      AGE_TEST,
      CHILD_MARKETING_CANARY,
      CHILD_MARKETING_MUST_FAIL,
    ),
    await check(
      'staff push / a notifier that messages switched-off logins',
      STAFF_PUSH_TEST,
      STAFF_ACTIVE_CANARY,
      STAFF_ACTIVE_MUST_FAIL,
    ),
    await check(
      "nominee / a nominee table any customer of the salon can read",
      NOMINEE_TEST,
      NOMINEE_CANARY,
      NOMINEE_MUST_FAIL,
    ),
    await check(
      'birthday / a birthday scan with no once-a-year constraint',
      BIRTHDAY_TEST,
      BIRTHDAY_CANARY,
      BIRTHDAY_MUST_FAIL,
    ),
    await check(
      'win-back / a win-back scan with no once-per-lapse constraint',
      WIN_BACK_TEST,
      WIN_BACK_CANARY,
      WIN_BACK_MUST_FAIL,
    ),
    await check(
      'ratings / a review link offered only to happy customers (review gating)',
      RATINGS_TEST,
      GATING_CANARY,
      GATING_MUST_FAIL,
    ),
    await check(
      'operators / switching an operator off that leaves their session alive',
      OPERATORS_TEST,
      OPERATOR_CANARY,
      OPERATOR_MUST_FAIL,
    ),
    await check(
      'profile / a customer who can write their own phone number',
      PROFILE_TEST,
      PROFILE_CANARY,
      PROFILE_MUST_FAIL,
    ),
    await check(
      'app config / an announcement readable outside its dates',
      APP_CONFIG_TEST,
      ANNOUNCEMENT_CANARY,
      ANNOUNCEMENT_MUST_FAIL,
    ),
    await check(
      'login as / a customer login that reuses the staff account',
      LOGIN_AS_TEST,
      LOGIN_AS_CANARY,
      LOGIN_AS_MUST_FAIL,
    ),
    await check(
      'banners / a banner image accepted from anywhere',
      BANNERS_TEST,
      BANNER_CANARY,
      BANNER_MUST_FAIL,
    ),
    await check(
      'billing / a salon_writable that ignores a lapsed subscription',
      BILLING_TEST,
      GRACE_CANARY,
      GRACE_MUST_FAIL,
    ),
    await check(
      "offboarding / a purge that keeps the closed salon's bindings",
      OFFBOARDING_TEST,
      PURGE_CANARY,
      PURGE_MUST_FAIL,
    ),
    await check(
      'support mode / a masked view that does not need a session',
      OFFBOARDING_TEST,
      SUPPORT_CANARY,
      SUPPORT_MUST_FAIL,
    ),
    await check(
      'documents / a top-up receipt numbered as a tax invoice',
      DOCUMENTS_TEST,
      DOCUMENTS_CANARY,
      DOCUMENTS_MUST_FAIL,
    ),
    await check(
      "bonus expiry / a console rules save that resets the owner's expiry",
      EXPIRY_TEST,
      EXPIRY_CANARY,
      EXPIRY_MUST_FAIL,
    ),
    await check(
      "hours / a salon holiday that blocks no booking",
      HOURS_TEST,
      HOURS_CANARY,
      HOURS_MUST_FAIL,
    ),
    await check(
      'website signup / a confirmation that ignores the amount paid',
      SIGNUP_TEST,
      SIGNUP_CANARY,
      SIGNUP_MUST_FAIL,
    ),
    await check(
      "website signup / a gateway-key save that works after the salon is live",
      SIGNUP_TEST,
      GATEWAY_CANARY,
      GATEWAY_MUST_FAIL,
    ),
    await check(
      'plans / a plan lookup that grants every plan every feature',
      PLANS_TEST,
      PLANS_CANARY,
      PLANS_MUST_FAIL,
    ),
    await check(
      "plans / a staff-login cap enforced only by the owner's screen",
      PLANS_TEST,
      LOGIN_CAP_CANARY,
      LOGIN_CAP_MUST_FAIL,
    ),
    await check(
      'logins / a staff-number code any session can redeem',
      STAFF_OTP_TEST,
      STAFF_OTP_CANARY,
      STAFF_OTP_MUST_FAIL,
    ),
    await check(
      'journey / a top-up bonus that is quietly never paid',
      JOURNEY_TEST,
      JOURNEY_CANARY,
      JOURNEY_MUST_FAIL,
    ),
    await check(
      'client records / a renewal link that accepts any amount',
      CLIENT_TEST,
      LINK_AMOUNT_CANARY,
      LINK_AMOUNT_MUST_FAIL,
    ),
    await check(
      'client records / an owner message that may carry a link',
      CLIENT_TEST,
      TEMPLATE_LINK_CANARY,
      TEMPLATE_LINK_MUST_FAIL,
    ),
    await check(
      'client records / a WhatsApp offer the caller calls "not promotional"',
      CLIENT_TEST,
      CONSENT_CALLER_CANARY,
      CONSENT_CALLER_MUST_FAIL,
    ),
    await check(
      'retention / an erase that would delete a paid application',
      RETENTION_TEST,
      RETENTION_PAID_CANARY,
      RETENTION_PAID_MUST_FAIL,
    ),
    await check(
      'retention / an erase that leaves the Razorpay key in Vault',
      RETENTION_TEST,
      RETENTION_VAULT_CANARY,
      RETENTION_VAULT_MUST_FAIL,
    ),
    await check(
      'coupons / a one-time code that any number of salons can use',
      COUPONS_TEST,
      COUPON_LIMIT_CANARY,
      COUPON_LIMIT_MUST_FAIL,
    ),
    await check(
      'coupons / a 100% code that makes an order of nothing',
      COUPONS_TEST,
      COUPON_FLOOR_CANARY,
      COUPON_FLOOR_MUST_FAIL,
    ),
  ];

  if (results.every(Boolean)) {
    console.log('\nNEGATIVE CONTROLS PASSED - every gate goes red when it should.');
  } else {
    console.error(
      '\nNEGATIVE CONTROL FAILED. A gate stayed green while the thing it exists' +
        '\nto catch was present. Treat this as a production defect, not a test' +
        '\ndefect: every guarantee resting on that gate is currently unverified.',
    );
    process.exitCode = 1;
  }
} finally {
  await sql.end({ timeout: 5 });
}
