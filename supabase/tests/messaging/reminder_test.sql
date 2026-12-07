-- RELEASE GATE: reminders, the ladder, and the ack (M8)
--
-- Never skipped, never deleted, never narrowed to pass.
--
-- Three claims, each of which costs a salon money or a customer's trust when it
-- stops being true:
--
--   * **exactly one reminder per cycle, enforced by an INDEX** - a replayed
--     offline mark-complete, a retried job and a duplicate event are all no-ops
--   * **escalation is gated on an ACK**, never on FCM's response. FCM reports
--     "accepted by Google", and a ladder that trusts it either never escalates
--     or always does - the second spends the salon's money on every message
--   * **a salon with no WhatsApp templates and no RCS agent still works
--     completely** - the rungs it cannot use are skipped, never errored on

select plan(53);

-- The paid fallback is OFF in production since 0108; this file proves the ladder
-- behind the switch, so it turns the switch on for its own transaction.
set local cray.paid_fallback = 'on';

insert into auth.users (id) values
  ('eeeeeeee-aaaa-4000-8000-00000000000a'),
  ('eeeeeeee-aaaa-4000-8000-00000000000b'),
  ('eeeeeeee-aaaa-4000-8000-00000000000f');

insert into public.platform_admins (id, email, name, is_super, active)
values ('eeeeeeee-aaaa-4000-8000-00000000000f', 'm8@crayora.test', 'M8 Op', true, true);

-- A salon with NOTHING configured: no WhatsApp templates, no RCS agent. The
-- hardest case for the ladder, and the normal case on day one.
insert into public.salons (id, legal_name, display_name, join_code, status,
                           default_reminder_cycle_days, activated_by, activated_at)
values ('eeeeeeee-0000-4000-8000-000000000001', 'Bare Salon Ltd', 'Bare Salon',
        'CRAY-BARESA', 'active', 30,
        'eeeeeeee-aaaa-4000-8000-00000000000f', now());

insert into public.customers (id, salon_id, auth_user_id, name, phone_hash, language)
values
  ('eeeeeeee-1111-4000-8000-00000000000c', 'eeeeeeee-0000-4000-8000-000000000001',
   'eeeeeeee-aaaa-4000-8000-00000000000a', 'Asha', app.phone_hash('9788800011'), 'hi'),
  ('eeeeeeee-1111-4000-8000-00000000000d', 'eeeeeeee-0000-4000-8000-000000000001',
   'eeeeeeee-aaaa-4000-8000-00000000000b', 'Vikram', app.phone_hash('9788800012'), 'en');

-- Asha took service messages and refused marketing. Vikram took both.
insert into public.consents (salon_id, customer_id, purpose, granted, source)
values
  ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000c',
   'service_communication', true, 'binding'),
  ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000c',
   'promotional', false, 'binding'),
  ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000d',
   'service_communication', true, 'binding'),
  ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000d',
   'promotional', true, 'binding');

-- Provisioning creates one row per provider (0017). A salon inserted by hand
-- has none, so the ladder finds nothing to read - which is itself the "salon
-- with nothing configured" case asserted below, before these are switched on.
insert into public.salon_integrations (salon_id, provider, status)
values
  ('eeeeeeee-0000-4000-8000-000000000001', 'razorpay', 'missing'),
  ('eeeeeeee-0000-4000-8000-000000000001', 'message_central', 'missing'),
  ('eeeeeeee-0000-4000-8000-000000000001', 'whatsapp', 'missing'),
  ('eeeeeeee-0000-4000-8000-000000000001', 'rcs', 'missing');

insert into public.services (id, salon_id, name, price_paise, duration_minutes)
values ('eeeeeeee-2222-4000-8000-000000000001', 'eeeeeeee-0000-4000-8000-000000000001',
        'Haircut', 45000, 30);

insert into public.staff (id, salon_id, name, active)
values ('eeeeeeee-3333-4000-8000-000000000001', 'eeeeeeee-0000-4000-8000-000000000001',
        'Suresh', true);

-- ---------------------------------------------------------------------------
-- Automation A: one visit, one reminder
-- ---------------------------------------------------------------------------

insert into public.bookings (id, salon_id, customer_id, staff_id, starts_at, ends_at, status)
values ('eeeeeeee-4444-4000-8000-000000000001', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-1111-4000-8000-00000000000c', 'eeeeeeee-3333-4000-8000-000000000001',
        now() - interval '40 days', now() - interval '40 days' + interval '30 minutes',
        'completed');

insert into public.booking_items
  (booking_id, salon_id, kind, ref_id, name_snapshot, price_paise, duration_minutes)
values ('eeeeeeee-4444-4000-8000-000000000001', 'eeeeeeee-0000-4000-8000-000000000001',
        'service', 'eeeeeeee-2222-4000-8000-000000000001', 'Haircut', 45000, 30);

insert into public.visits (id, salon_id, booking_id, customer_id, staff_id,
                           final_amount_paise, completed_at)
values ('eeeeeeee-5555-4000-8000-000000000001', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-4444-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000c',
        'eeeeeeee-3333-4000-8000-000000000001', 45000, now() - interval '40 days');

create temp table a1 as
  select app.on_visit_completed('eeeeeeee-5555-4000-8000-000000000001') as r;

select isnt((select r ->> 'reminder_id' from a1), null,
  'a completed visit schedules a reminder');

select is(
  (select count(*)::int from public.reminders
    where customer_id = 'eeeeeeee-1111-4000-8000-00000000000c' and status = 'scheduled'),
  1,
  'exactly one');

select is(
  (select round(extract(epoch from (scheduled_for - (now() - interval '40 days')))
                / 86400.0)::int
     from public.reminders where customer_id = 'eeeeeeee-1111-4000-8000-00000000000c'),
  30,
  'due one salon cycle after the visit - there is no history to learn from yet');

select is((select r ->> 'median_days' from a1), null,
  'and no learned interval is claimed from a single visit');

select is(
  (select last_visit_at is not null from public.customers
    where id = 'eeeeeeee-1111-4000-8000-00000000000c'),
  true,
  'the customer''s last visit is recorded');

select is(
  (select completed from public.daily_salon_metrics
    where salon_id = 'eeeeeeee-0000-4000-8000-000000000001'),
  1,
  'and today''s numbers move with it');

-- THE IDEMPOTENCY CLAIM. The offline outbox replays; the job retries; the event
-- is delivered twice. All three arrive here as the same visit.
select is(
  (app.on_visit_completed('eeeeeeee-5555-4000-8000-000000000001') ->> 'reminder_id'),
  null,
  'replaying the SAME visit schedules nothing new - the index decides, not the caller');

select is(
  (select count(*)::int from public.reminders
    where customer_id = 'eeeeeeee-1111-4000-8000-00000000000c'
      and status in ('scheduled', 'sent', 'delivered')),
  1,
  'so a replayed offline mark-complete still leaves exactly one reminder');

-- ---------------------------------------------------------------------------
-- A second visit supersedes rather than duplicates
-- ---------------------------------------------------------------------------

insert into public.bookings (id, salon_id, customer_id, staff_id, starts_at, ends_at, status)
values ('eeeeeeee-4444-4000-8000-000000000002', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-1111-4000-8000-00000000000c', 'eeeeeeee-3333-4000-8000-000000000001',
        now() - interval '20 days', now() - interval '20 days' + interval '30 minutes',
        'completed');

insert into public.booking_items
  (booking_id, salon_id, kind, ref_id, name_snapshot, price_paise, duration_minutes)
values ('eeeeeeee-4444-4000-8000-000000000002', 'eeeeeeee-0000-4000-8000-000000000001',
        'service', 'eeeeeeee-2222-4000-8000-000000000001', 'Haircut', 45000, 30);

insert into public.visits (id, salon_id, booking_id, customer_id, staff_id,
                           final_amount_paise, completed_at)
values ('eeeeeeee-5555-4000-8000-000000000002', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-4444-4000-8000-000000000002', 'eeeeeeee-1111-4000-8000-00000000000c',
        'eeeeeeee-3333-4000-8000-000000000001', 45000, now() - interval '20 days');

create temp table a2 as
  select app.on_visit_completed('eeeeeeee-5555-4000-8000-000000000002') as r;

select is(
  (select count(*)::int from public.reminders
    where customer_id = 'eeeeeeee-1111-4000-8000-00000000000c'
      and status in ('scheduled', 'sent', 'delivered')),
  1,
  'a SECOND visit replaces the schedule rather than adding to it');

select is((select r ->> 'median_days' from a2), '20',
  'and two visits make an interval worth learning: the median of their own gaps');

select is(
  (select median_days::int from public.customer_service_intervals
    where customer_id = 'eeeeeeee-1111-4000-8000-00000000000c'),
  20,
  'recorded where the next reminder can read it (ARCHITECTURE 6.7)');

-- ---------------------------------------------------------------------------
-- Automation C: booking confirmed
-- ---------------------------------------------------------------------------

insert into public.bookings (id, salon_id, customer_id, staff_id, starts_at, ends_at, status)
values ('eeeeeeee-4444-4000-8000-000000000003', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-1111-4000-8000-00000000000c', 'eeeeeeee-3333-4000-8000-000000000001',
        now() + interval '2 days', now() + interval '2 days' + interval '30 minutes',
        'confirmed');

insert into public.booking_items
  (booking_id, salon_id, kind, ref_id, name_snapshot, price_paise, duration_minutes)
values ('eeeeeeee-4444-4000-8000-000000000003', 'eeeeeeee-0000-4000-8000-000000000001',
        'service', 'eeeeeeee-2222-4000-8000-000000000001', 'Haircut', 45000, 30);

create temp table c1 as
  select app.on_booking_confirmed('eeeeeeee-4444-4000-8000-000000000003') as r;

select is((select r ->> 'reminders_converted' from c1), '1',
  'booking stops the reminder that would have nagged someone who already booked');

select is(
  (select count(*)::int from public.reminders
    where customer_id = 'eeeeeeee-1111-4000-8000-00000000000c' and status = 'converted'),
  2,
  'and `converted` is what makes reminder conversion measurable later');

select is(
  (select locale from public.notifications
    where id = (select (r ->> 'notification_id')::uuid from c1)),
  'hi',
  'the confirmation is written in the customer''s OWN language, not the salon''s');

select is(
  (select status::text from public.notifications
    where id = (select (r ->> 'notification_id')::uuid from c1)),
  'pending',
  'and it is queued, because a booking confirmation is the service, not marketing');

-- ---------------------------------------------------------------------------
-- Consent decides before a paisa is spent
-- ---------------------------------------------------------------------------

-- Captured into a table FIRST. app.notify is volatile, and a volatile function
-- in a WHERE clause runs once per row scanned - creating a notification each
-- time. This codebase has made that mistake once already, in 0048's gate.
create temp table refused as
  select app.notify('eeeeeeee-0000-4000-8000-000000000001',
                    'eeeeeeee-1111-4000-8000-00000000000c',
                    'service_due', 'marketing', 'service_due') as id;

create temp table agreed as
  select app.notify('eeeeeeee-0000-4000-8000-000000000001',
                    'eeeeeeee-1111-4000-8000-00000000000d',
                    'service_due', 'marketing', 'service_due') as id;

select is(
  (select n.status::text from public.notifications n
     join refused r on r.id = n.id),
  'suppressed',
  'a customer who refused marketing is not sent marketing');

select is(
  (select n.status::text from public.notifications n
     join agreed a on a.id = n.id),
  'pending',
  'and one who agreed to it is');

select is(
  (select count(*)::int from public.notifications where status = 'suppressed'),
  1,
  'the suppression is WRITTEN DOWN - "we did not send this, and why" answers a complaint');

-- ---------------------------------------------------------------------------
-- The ladder, on a salon that has configured nothing
-- ---------------------------------------------------------------------------

-- 0102: a rung is only offered if the salon can actually send on it. Before,
-- SMS was offered to every salon and every one of those sends failed at the
-- provider - after waiting out a window first.
select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'transactional', '{push}')::text,
  null,
  'with no Message Central account at all there is no paid rung - the ladder ends, it does not fail at a provider');

update public.salon_integrations
   set vault_secret_id = extensions.gen_random_uuid(), status = 'ok'
 where salon_id = 'eeeeeeee-0000-4000-8000-000000000001' and provider = 'message_central';

select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'transactional', '{push}')::text,
  null,
  'nor with the account but no SMS sender ID - Message Central refuses an SMS without one');

update public.salon_integrations set sender_id = 'SALONX'
 where salon_id = 'eeeeeeee-0000-4000-8000-000000000001' and provider = 'message_central';

select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'transactional', '{push}')::text,
  'sms',
  'with the account and a sender ID, transactional falls to SMS - with no approved WhatsApp templates and no RCS agent');

select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'marketing', '{push}')::text,
  'sms',
  'marketing goes to SMS, never to WhatsApp Marketing at six times the price');

select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'marketing', '{push,sms}')::text,
  null,
  'and when the owner has not opted in, the ladder ends rather than spending their money');

update public.salon_integrations set whatsapp_template_status = 'approved'
 where salon_id = 'eeeeeeee-0000-4000-8000-000000000001' and provider = 'whatsapp';

select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'transactional', '{push}')::text,
  'sms',
  'approved templates with no WhatsApp Business number to send from are not a rung (0102)');

update public.salon_integrations set sender_id = '919800000001'
 where salon_id = 'eeeeeeee-0000-4000-8000-000000000001' and provider = 'whatsapp';

select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'transactional', '{push}')::text,
  'whatsapp',
  'once templates are approved, transactional prefers WhatsApp Utility - CHEAPER than SMS');

update public.salon_integrations set rcs_agent_status = 'verified'
 where salon_id = 'eeeeeeee-0000-4000-8000-000000000001' and provider = 'rcs';

select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'transactional', '{push}')::text,
  'rcs',
  'and a verified RCS agent sits above it: cheaper still, and branded in the Messages app');

-- 0108: the switch. Fully configured - RCS, WhatsApp, SMS - and still push only.
set local cray.paid_fallback = 'off';
select is(
  app.next_channel('eeeeeeee-0000-4000-8000-000000000001', 'transactional', '{push}')::text,
  null,
  'with the paid fallback switched off (0108), even a fully configured salon gets push only');
set local cray.paid_fallback = 'on';

-- ---------------------------------------------------------------------------
-- Automation K: the ack is what gates the spend
-- ---------------------------------------------------------------------------

insert into public.notification_deliveries
  (id, salon_id, notification_id, channel, provider_status, sent_at)
select 'eeeeeeee-6666-4000-8000-000000000001',
       'eeeeeeee-0000-4000-8000-000000000001', (r ->> 'notification_id')::uuid,
       'push', 'sent',
       -- Sent seven minutes ago. A booking confirmation waits five.
       now() - interval '7 minutes'
  from c1;

select is(
  (app.escalate_due_deliveries('eeeeeeee-0000-4000-8000-000000000001') ->> 'escalated'),
  '1',
  'a push unacked past its window escalates - FCM having accepted it proves nothing');

select is(
  (select count(*)::int from public.notification_deliveries
    where notification_id = (select (r ->> 'notification_id')::uuid from c1)
      and channel = 'rcs' and provider_status = 'queued'),
  1,
  'onto the next rung the salon can actually use, queued for the dispatcher');

-- Now the ack arrives for a second, identical case.
insert into public.notifications (id, salon_id, customer_id, purpose, category, locale, template_key)
values ('eeeeeeee-7777-4000-8000-000000000001', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-1111-4000-8000-00000000000c', 'booking_confirmed', 'transactional',
        'hi', 'booking_confirmed');

insert into public.notification_deliveries
  (id, salon_id, notification_id, channel, provider_status, sent_at, acked_at)
values ('eeeeeeee-6666-4000-8000-000000000002', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-7777-4000-8000-000000000001', 'push', 'sent',
        now() - interval '7 minutes', now() - interval '6 minutes');

select is(
  (app.escalate_due_deliveries('eeeeeeee-0000-4000-8000-000000000001') ->> 'escalated'),
  '0',
  'an ACKED push escalates nothing - which is the whole saving (ARCH 12.4)');

-- The ack belongs to the recipient, and to nobody else.
set local role authenticated;
select set_config(
  'request.jwt.claims',
  '{"sub":"eeeeeeee-aaaa-4000-8000-00000000000b",'
  '"app_role":"customer",'
  '"salon_id":"eeeeeeee-0000-4000-8000-000000000001"}',
  true
);

select is(
  (public.ack_notification('eeeeeeee-6666-4000-8000-000000000001') ->> 'reason'),
  'not_found',
  'another customer cannot acknowledge a message that was not theirs');

reset role;

-- ---------------------------------------------------------------------------
-- Templates: every message is the SALON's
-- ---------------------------------------------------------------------------

select is(
  app.render_template('eeeeeeee-0000-4000-8000-000000000001', 'booking_confirmed',
                      'hi', 'push', '{"when": "kal 4 baje"}'::jsonb),
  '✅ बुकिंग पक्की, जी! Bare Salon में आपकी सर्विस kal 4 baje को, हमारी टीम के साथ 🗓️',
  'a push body is rendered in the customer''s locale, with the SALON''s name in it');

select is(
  app.render_template('eeeeeeee-0000-4000-8000-000000000001', 'booking_confirmed',
                      'ta', 'push', '{"when": "tomorrow"}'::jsonb),
  '✅ You''re booked, there! Your visit at Bare Salon is confirmed for tomorrow with our team 🗓️',
  'an unseeded locale falls back to English - a message in the wrong language still arrives');

select is(
  app.render_template('eeeeeeee-0000-4000-8000-000000000001', 'no_such_key',
                      'en', 'push'),
  null,
  'and a key with no template renders nothing rather than something wrong');

select throws_ok(
  $q$insert into public.message_templates (salon_id, template_key, locale, channel, body)
     values (null, 'canary_key', 'en', 'push', 'Cray Salon: your booking is confirmed.')$q$,
  null, null,
  'a template that names the PRODUCT to a customer is refused (PRD 6.6)');

select throws_ok(
  $q$insert into public.message_templates (salon_id, template_key, locale, channel, body)
     values (null, 'canary_key', 'en', 'push', 'Your booking is confirmed.')$q$,
  null, null,
  'and so is a push body with no {{salon}} in it - every message is branded');

-- ---------------------------------------------------------------------------
-- The dispatcher's batch
-- ---------------------------------------------------------------------------

insert into public.notification_tokens (salon_id, customer_id, token, platform)
values ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000d',
        'fcm-token-vikram', 'android');

create temp table batch as
  select * from app.claim_notification_batch('eeeeeeee-0000-4000-8000-000000000001');

select is(
  (select channel::text from batch where customer_id = 'eeeeeeee-1111-4000-8000-00000000000d'),
  'push',
  'a customer with a live token gets the free channel first');

select is(
  (select count(*)::int from batch
    where customer_id = 'eeeeeeee-1111-4000-8000-00000000000c' and channel = 'push'),
  0,
  'and one with NO token never waits out a push window for a device that cannot receive');

-- The dispatcher runs every minute (0100), so two ticks can overlap. A claim is
-- a lease: what one dispatcher holds, the next one does not get to send again.
select is(
  (select count(*)::int from app.claim_notification_batch('eeeeeeee-0000-4000-8000-000000000001')),
  0,
  'a second dispatcher claiming at the same moment gets nothing - no message is sent twice');

reset role;

-- The watchdog (0100) must SEE a message the dispatcher left behind. A message
-- for a customer with a live token, eleven minutes old and never claimed, is
-- exactly what a stopped dispatcher leaves.
create temp table backlog_before as select late from public.dispatch_backlog();

insert into public.notifications (salon_id, customer_id, purpose, category, template_key, created_at)
values ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000d',
        'booking_confirmed', 'transactional', 'canary_key', now() - interval '11 minutes');

select is(
  (select late from public.dispatch_backlog()) - (select late from backlog_before),
  1,
  'a message left unsent for eleven minutes turns the dispatch watchdog red');

-- 0102: what the batch carries, per channel. A WhatsApp row carries the number,
-- the salon's WhatsApp sender, and the approved template with its values in
-- placeholder order; a push row never carries a phone number at all.
update public.customers set phone = '9788800011' where id = 'eeeeeeee-1111-4000-8000-00000000000c';
update public.customers set phone = '9788800012' where id = 'eeeeeeee-1111-4000-8000-00000000000d';
update public.salon_integrations set rcs_agent_status = 'not_started'
 where salon_id = 'eeeeeeee-0000-4000-8000-000000000001' and provider = 'rcs';

insert into public.message_templates
  (salon_id, template_key, locale, channel, provider_template_id, provider_lang, provider_variables)
values ('eeeeeeee-0000-4000-8000-000000000001', 'booking_confirmed', 'en', 'whatsapp',
        'booking_confirmed_v1', 'en', '{salon,when}');

insert into public.notifications (id, salon_id, customer_id, purpose, category, template_key, locale, params)
values
  ('eeeeeeee-0c02-4000-8000-000000000001', 'eeeeeeee-0000-4000-8000-000000000001',
   'eeeeeeee-1111-4000-8000-00000000000c', 'booking_confirmed', 'transactional',
   'booking_confirmed', 'hi', '{"when": "Fri 5 pm"}'),
  ('eeeeeeee-0c02-4000-8000-000000000002', 'eeeeeeee-0000-4000-8000-000000000001',
   'eeeeeeee-1111-4000-8000-00000000000d', 'booking_confirmed', 'transactional',
   'booking_confirmed', 'en', '{"when": "Fri 6 pm"}');

create temp table batch2 as
  select * from app.claim_notification_batch('eeeeeeee-0000-4000-8000-000000000001')
   where notification_id in ('eeeeeeee-0c02-4000-8000-000000000001',
                             'eeeeeeee-0c02-4000-8000-000000000002');

select results_eq(
  $q$select channel::text, phone, sender_id, wa_template, wa_lang, wa_variables::text
       from batch2 where notification_id = 'eeeeeeee-0c02-4000-8000-000000000001'$q$,
  $q$values ('whatsapp', '9788800011', '919800000001', 'booking_confirmed_v1', 'en',
             '{"Bare Salon","Fri 5 pm"}')$q$,
  'a WhatsApp row carries the number, the salon''s sender and the approved template with its values in order (0102)');

select results_eq(
  $q$select channel::text, phone from batch2
      where notification_id = 'eeeeeeee-0c02-4000-8000-000000000002'$q$,
  $q$values ('push', null::text)$q$,
  'and a push row never carries the customer''s phone number - a device is not a number');

-- 0103: a customer with no usable number must cost THAT message, not the
-- salon's whole batch - canonical_phone raises, and it used to take every
-- queued message down with it.
update public.customers set phone = 'not a number' where id = 'eeeeeeee-1111-4000-8000-00000000000c';
insert into public.notifications (id, salon_id, customer_id, purpose, category, template_key, locale, params)
values ('eeeeeeee-0c02-4000-8000-000000000003', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-1111-4000-8000-00000000000c', 'booking_confirmed', 'transactional',
        'booking_confirmed', 'en', '{"when": "Sat 4 pm"}');

select results_eq(
  $q$select channel::text, phone from app.claim_notification_batch('eeeeeeee-0000-4000-8000-000000000001')
      where notification_id = 'eeeeeeee-0c02-4000-8000-000000000003'$q$,
  $q$values ('whatsapp', null::text)$q$,
  'a malformed number makes that row number-less - the batch still comes back (0103)');

-- ---------------------------------------------------------------------------
-- The sweep: one bad salon must not stall every other salon
-- ---------------------------------------------------------------------------

-- A second live salon, so "the others still ran" means something.
insert into public.salons (id, legal_name, display_name, join_code, status,
                           activated_by, activated_at)
values ('eeeeeeee-0000-4000-8000-000000000002', 'Other Salon Ltd', 'Other Salon',
        'CRAY-THERS2', 'active',
        'eeeeeeee-aaaa-4000-8000-00000000000f', now());

-- Break ONE salon's expiry, inside this transaction only. This is the realistic
-- shape of the failure: bad data in one tenant, not a bug in the sweep.
create or replace function app.expire_due_bonus_lots(p_salon_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $broken$
begin
  if p_salon_id = 'eeeeeeee-0000-4000-8000-000000000001' then
    raise exception 'canary: this salon''s data is broken';
  end if;
  return jsonb_build_object('ok', true, 'lots_expired', 0, 'paise_expired', 0);
end;
$broken$;

create temp table swept as select app.run_due_automations() as r;

select is((select r ->> 'ok' from swept), 'true',
  'the sweep completes even when a salon inside it throws');

select is((select r ->> 'salons_failed' from swept), '1',
  'exactly the broken salon fails - the rest of the loop is unaffected');

select is(
  (select count(*)::int from public.domain_events
    where type = 'automation.failed'
      and salon_id = 'eeeeeeee-0000-4000-8000-000000000001'),
  1,
  'and its failure is RECORDED, not swallowed - silence here is how a salon''s '
  'reminders stop for a month before anyone notices');

-- ---------------------------------------------------------------------------
-- A scheduled reminder is worth nothing until it is SENT
-- ---------------------------------------------------------------------------
--
-- The gate above asserts that a visit schedules exactly one reminder, and that
-- a replay schedules none. Both were true while NOTHING read scheduled_for -
-- every reminder this system scheduled sat in the table forever (0066). A gate
-- written beside the code it tests inherits that code's blind spot, so this
-- section deliberately starts from the other end: from the message.

-- Vikram agreed to marketing; Asha refused it. Give each a due reminder.
insert into public.reminders
  (salon_id, customer_id, service_id, cycle_key, type, scheduled_for, status)
values
  ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000d',
   'eeeeeeee-2222-4000-8000-000000000001', 'due-now-vikram', 'service_due',
   now() - interval '1 hour', 'scheduled'),
  ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000c',
   'eeeeeeee-2222-4000-8000-000000000001', 'due-now-asha', 'service_due',
   now() - interval '1 hour', 'scheduled'),
  -- And one that is NOT due, which must not move.
  ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-1111-4000-8000-00000000000d',
   null, 'not-due-yet', 'service_due', now() + interval '10 days', 'scheduled');

create temp table reminded as
  select app.send_due_reminders('eeeeeeee-0000-4000-8000-000000000001') as r;

select is((select r ->> 'sent' from reminded), '1',
  'a reminder that is due becomes a message');

select is((select r ->> 'opted_out' from reminded), '1',
  'and one for a customer who refused marketing is closed as opted_out, not sent - '
  'counting it as sent would quietly deflate the conversion rate');

select is(
  (select status::text from public.reminders where cycle_key = 'due-now-vikram'),
  'sent',
  'the sent reminder leaves `scheduled`, which is what stops it being sent twice');

select is(
  (select status::text from public.reminders where cycle_key = 'not-due-yet'),
  'scheduled',
  'a reminder that is not due yet is untouched');

select is(
  (app.send_due_reminders('eeeeeeee-0000-4000-8000-000000000001') ->> 'sent'),
  '0',
  'running the sweep again sends nothing - the status transition is the guard');

-- Scoped to the reminder that produced it. An earlier section of this file also
-- creates service_due notifications, and a count that catches those is a count
-- that would stay green if this code stopped working.
select is(
  (select count(*)::int from public.notifications
    where purpose = 'service_due' and category = 'marketing' and status = 'pending'
      and params ? 'reminder_id'),
  1,
  'the message exists and is queued for the dispatcher');

-- The whole point of scheduling one: it must reach the ladder.
select is(
  (select count(*)::int from public.notifications n
    where n.purpose = 'service_due' and n.customer_id = 'eeeeeeee-1111-4000-8000-00000000000c'
      and n.status = 'suppressed' and n.params ? 'reminder_id'),
  1,
  'and the refused one is written down rather than dropped');

select * from finish();
