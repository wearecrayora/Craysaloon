-- 0127 Win-back, who is due, and what earns (7 Dec 2026).
--
-- Three things a salon owner pays for, because each one is money they can see:
--
--   * WHO IS DUE (every plan). The customers whose usual gap since their last
--     visit is up - or about to be - with a phone number to call. The learned
--     interval (customer_service_intervals, M7) already decides the reminder;
--     this puts the same knowledge in front of the person at the counter, who
--     can do something a push cannot: ring. Starter included: it is the
--     cheapest proof the app knows the salon's customers.
--
--   * WIN-BACK (Growth, Pro). A customer who has not come back for well past
--     their usual gap gets ONE push, in the owner's words ("20% off your next
--     visit"), per lapse - a unique constraint on (customer, last visit), not a
--     check. It is marketing, so app.notify suppresses it without the offers
--     consent, and a child is never sent it. A customer with a booking already
--     made is not "lapsed" and is left alone. Like the birthday offer it is a
--     description honoured at the counter, never wallet credit (RULES 5.2: no
--     new ledger caller).
--
--   * WHAT EARNS (Growth, Pro). Revenue and tips by stylist, the services and
--     add-ons that sell, the customers who spend most, and how many win-backs
--     brought someone back - the number that justifies the plan.
--
-- Plan placement is a pricing decision taken here on the owner's behalf: Pro
-- keeps everything it had (referrals, the retention cohorts, announcements,
-- the font), and Growth gains the two things that make it worth Rs 4,000 a
-- month more than Starter.

-- ---------------------------------------------------------------------------
-- 1. The price list and the gate vocabulary
-- ---------------------------------------------------------------------------

update public.plans
   set features = features || array['win_back', 'insights']
 where code in ('growth', 'pro')
   and not ('win_back' = any(features));

create or replace function app.gated_features()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['dashboard', 'referrals', 'add_ons', 'birthday', 'banners',
               'retention', 'announcements', 'custom_font', 'win_back', 'insights']
$$;

comment on function app.gated_features() is
  'The features the database gates (0125, 0127). Plan lists come from public.plans; this is the vocabulary my_features, billing_overview and set_feature_flag share.';

-- ---------------------------------------------------------------------------
-- 2. The owner's win-back offer
-- ---------------------------------------------------------------------------

alter table public.salons
  add column if not exists win_back_offer text
    check (win_back_offer is null or length(btrim(win_back_offer)) between 2 and 120),
  add column if not exists win_back_days integer not null default 60
    check (win_back_days between 30 and 365);

comment on column public.salons.win_back_offer is
  'What the salon offers a customer who has stopped coming, in the owner''s words (0127). Null = no win-back. A description honoured at the counter - never wallet credit.';
comment on column public.salons.win_back_days is
  'Days since the last visit before a customer counts as lapsed (0127), 30-365. A customer whose own usual gap is longer waits twice that gap instead.';

grant select (win_back_offer, win_back_days) on public.salons to authenticated;

create or replace function public.set_win_back(p_offer text, p_days integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon  uuid := app.current_salon_id();
  v_before jsonb;
  v_offer  text := nullif(btrim(coalesce(p_offer, '')), '');
  v_days   integer := coalesce(p_days, 60);
begin
  if v_salon is null or app.current_app_role() is distinct from 'owner' then
    raise exception 'set_win_back: only the salon''s owner words the win-back offer'
      using errcode = '42501';
  end if;
  if v_offer is not null and length(v_offer) not between 2 and 120 then
    return jsonb_build_object('ok', false, 'reason', 'length');
  end if;
  if v_days not between 30 and 365 then
    return jsonb_build_object('ok', false, 'reason', 'days');
  end if;
  -- Switching it ON needs the plan; switching it off never does (0125).
  if v_offer is not null and not app.salon_has_feature(v_salon, 'win_back') then
    return jsonb_build_object('ok', false, 'reason', 'not_in_plan');
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  select jsonb_build_object('win_back_offer', s.win_back_offer, 'win_back_days', s.win_back_days)
    into v_before
    from public.salons s where s.id = v_salon for update;
  update public.salons
     set win_back_offer = v_offer, win_back_days = v_days, updated_at = now()
   where id = v_salon;

  insert into public.audit_log (salon_id, actor_user_id, actor_kind, action, entity,
                                entity_id, before_state, after_state)
  values (v_salon, auth.uid(), 'owner', 'salon.win_back_set', 'salons', v_salon::text, v_before,
          jsonb_build_object('win_back_offer', v_offer, 'win_back_days', v_days));

  return jsonb_build_object('ok', true, 'win_back_offer', v_offer, 'win_back_days', v_days);
end;
$$;

revoke all on function public.set_win_back(text, integer) from public, anon;
grant execute on function public.set_win_back(text, integer) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Once per lapse, by constraint
-- ---------------------------------------------------------------------------
-- The period of a win-back is the last visit it is about. The same lapse can
-- never be messaged twice; a customer who comes back and lapses again has a
-- new last visit, and so a new period.

alter table public.lifecycle_messages drop constraint if exists lifecycle_messages_kind_check;
alter table public.lifecycle_messages
  add constraint lifecycle_messages_kind_check check (kind in ('birthday', 'win_back'));

create or replace function app.queue_win_backs(p_salon_id uuid, p_limit integer default 100)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon  record;
  v_local  timestamp;
  v_row    record;
  v_queued integer := 0;
begin
  select s.win_back_offer, s.win_back_days, coalesce(s.timezone, 'Asia/Kolkata') as tz
    into v_salon
    from public.salons s where s.id = p_salon_id;
  if v_salon.win_back_offer is null or not app.salon_has_feature(p_salon_id, 'win_back') then
    return jsonb_build_object('ok', true, 'queued', 0);
  end if;

  -- 11 am to 7 pm salon time: an offer, not an interruption.
  v_local := now() at time zone v_salon.tz;
  if extract(hour from v_local) < 11 or extract(hour from v_local) >= 19 then
    return jsonb_build_object('ok', true, 'queued', 0);
  end if;

  for v_row in
    select c.id, c.last_visit_at
      from public.customers c
     where c.salon_id = p_salon_id
       and c.status = 'active'
       and c.anonymised_at is null
       and c.deleted_at is null
       and not c.is_minor
       and c.last_visit_at is not null
       -- Not someone who left years ago: switching win-back on must not wake
       -- the whole history of the salon at once.
       and c.last_visit_at > now() - interval '365 days'
       -- Lapsed: past the owner's threshold, or twice the customer's own
       -- usual gap if that is longer.
       and c.last_visit_at < now() - make_interval(days => greatest(
             v_salon.win_back_days,
             coalesce((select ceil(2 * min(i.median_days))::integer
                         from public.customer_service_intervals i
                        where i.salon_id = p_salon_id and i.customer_id = c.id), 0)))
       -- Already coming back: not lapsed.
       and not exists (
         select 1 from public.bookings b
          where b.salon_id = p_salon_id and b.customer_id = c.id
            and b.status in ('pending', 'confirmed', 'in_progress')
            and b.starts_at > now() - interval '1 day')
     order by c.last_visit_at desc
     limit greatest(coalesce(p_limit, 100), 1)
  loop
    insert into public.lifecycle_messages (salon_id, customer_id, kind, period)
    values (p_salon_id, v_row.id, 'win_back',
            to_char(v_row.last_visit_at at time zone 'UTC', 'YYYY-MM-DD'))
    on conflict (salon_id, customer_id, kind, period) do nothing;
    if found then
      -- Marketing: app.notify suppresses it without the offers consent.
      perform app.notify(p_salon_id, v_row.id, 'win_back', 'marketing', 'win_back',
        jsonb_build_object('customer_id', v_row.id, 'gift', v_salon.win_back_offer));
      v_queued := v_queued + 1;
    end if;
  end loop;

  return jsonb_build_object('ok', true, 'queued', v_queued);
end;
$$;

revoke all on function app.queue_win_backs(uuid, integer) from public, anon, authenticated;

comment on function app.queue_win_backs(uuid, integer) is
  'Win-back (0127): one push per lapse, in the owner''s words, 11 am-7 pm salon time; never a child, never with a booking already made. Once-per-lapse is lifecycle_messages_once.';

create or replace function app.run_due_automations(p_nudge_days integer default 7)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon   record;
  v_escalated integer := 0;
  v_expired   integer := 0;
  v_nudged    integer := 0;
  v_reminded  integer := 0;
  v_referred  integer := 0;
  v_summaries integer := 0;
  v_birthdays integer := 0;
  v_win_backs integer := 0;
  v_failed    integer := 0;
  v_result  jsonb;
begin
  for v_salon in
    select s.id from public.salons s where s.status in ('active', 'grace')
  loop
    begin
      v_result := app.send_due_reminders(v_salon.id);
      v_reminded := v_reminded + coalesce((v_result ->> 'sent')::integer, 0);

      v_result := app.release_due_referrals(v_salon.id);
      v_referred := v_referred + coalesce((v_result ->> 'released')::integer, 0);

      v_result := app.escalate_due_deliveries(v_salon.id);
      v_escalated := v_escalated + coalesce((v_result ->> 'escalated')::integer, 0);

      v_result := app.expire_due_bonus_lots(v_salon.id);
      v_expired := v_expired + coalesce((v_result ->> 'lots_expired')::integer, 0);

      v_result := app.nudge_expiring_bonus(v_salon.id, p_nudge_days);
      v_nudged := v_nudged + coalesce((v_result ->> 'nudged')::integer, 0);

      -- 0112: the owner's day, at 9 pm salon time.
      v_result := app.queue_daily_summary(v_salon.id);
      v_summaries := v_summaries + coalesce((v_result ->> 'queued')::integer, 0);

      -- 0113: birthday offers, from 10 am salon time, once a year each.
      v_result := app.queue_birthday_offers(v_salon.id);
      v_birthdays := v_birthdays + coalesce((v_result ->> 'queued')::integer, 0);

      -- 0127: win-back, 11 am to 7 pm salon time, once per lapse.
      v_result := app.queue_win_backs(v_salon.id);
      v_win_backs := v_win_backs + coalesce((v_result ->> 'queued')::integer, 0);
    exception when others then
      v_failed := v_failed + 1;
      insert into public.domain_events (salon_id, type, aggregate_id, payload)
      values (v_salon.id, 'automation.failed', null,
              jsonb_build_object('sqlstate', sqlstate, 'message', sqlerrm));
    end;
  end loop;

  return jsonb_build_object(
    'ok', true, 'reminded', v_reminded, 'referrals_released', v_referred,
    'escalated', v_escalated, 'expired', v_expired, 'nudged', v_nudged,
    'summaries', v_summaries, 'birthdays', v_birthdays, 'win_backs', v_win_backs,
    'salons_failed', v_failed);
end;
$$;

-- The words. Every push names the salon (PRD 6.6); the offer is the owner's.
insert into public.message_templates (salon_id, template_key, locale, channel, body) values
  (null, 'win_back', 'en', 'push', '{{salon}}: we miss you, {{customer}}! {{gift}} on your next visit - book in the app.'),
  (null, 'win_back', 'hi', 'push', '{{salon}}: {{customer}}, हमें आपकी याद आ रही है! अगली बार आने पर {{gift}} - ऐप में बुक करें।'),
  (null, 'win_back', 'hi_Latn', 'push', '{{salon}}: {{customer}}, humein aapki yaad aa rahi hai! Agli baar aane par {{gift}} - app mein book karein.');

-- ---------------------------------------------------------------------------
-- 4. Who is due (every plan)
-- ---------------------------------------------------------------------------
-- A customer's usual gap: the shortest learned interval across their services,
-- else the salon's default reminder cycle, else 30 days. "Due" is from a week
-- before that gap is up; "lapsed" is past the win-back threshold. Someone with
-- a booking already made is not on the list - there is nothing to chase.

create or replace function public.due_customers(p_limit integer default 100)
returns table (
  id uuid, name text, phone text, last_visit_at timestamptz, due_on date,
  days_overdue integer, state text, visits integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_today date;
  v_default integer;
  v_lapse integer;
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception 'due_customers: owners and managers only' using errcode = '42501';
  end if;
  v_today := app.salon_day(v_salon, now());
  select coalesce(s.default_reminder_cycle_days, 30), s.win_back_days
    into v_default, v_lapse
    from public.salons s where s.id = v_salon;

  return query
  with gaps as (
    select c.id, c.name, c.phone, c.last_visit_at,
           (app.salon_day(v_salon, c.last_visit_at)
             + coalesce((select ceil(min(i.median_days))::integer
                           from public.customer_service_intervals i
                          where i.salon_id = v_salon and i.customer_id = c.id),
                        v_default)) as due
      from public.customers c
     where c.salon_id = v_salon
       and c.status = 'active'
       and c.anonymised_at is null
       and c.deleted_at is null
       and c.last_visit_at is not null
       and c.last_visit_at > now() - interval '365 days'
       and not exists (
         select 1 from public.bookings b
          where b.salon_id = v_salon and b.customer_id = c.id
            and b.status in ('pending', 'confirmed', 'in_progress')
            and b.starts_at > now() - interval '1 day')
  )
  select g.id, g.name, g.phone, g.last_visit_at, g.due,
         greatest(v_today - g.due, 0)::integer,
         case when g.due > v_today then 'soon'
              when v_today - app.salon_day(v_salon, g.last_visit_at) > v_lapse then 'lapsed'
              else 'due' end,
         (select count(*) from public.visits v where v.customer_id = g.id)::integer
    from gaps g
   where g.due <= v_today + 7
   order by case when g.due > v_today then 1
                 when v_today - app.salon_day(v_salon, g.last_visit_at) > v_lapse then 2
                 else 0 end,
            g.due desc, g.id
   limit least(greatest(coalesce(p_limit, 100), 1), 500);
end;
$$;

revoke all on function public.due_customers(integer) from public, anon;
grant execute on function public.due_customers(integer) to authenticated;

comment on function public.due_customers(integer) is
  'Customers due for a visit (0127), every plan, owners and managers: due (gap is up), soon (within 7 days), lapsed (past the win-back threshold). Excludes anyone with a booking already made.';

-- ---------------------------------------------------------------------------
-- 5. What earns (Growth, Pro)
-- ---------------------------------------------------------------------------

create or replace function public.owner_insights(p_days integer default 30)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_days  integer := least(greatest(coalesce(p_days, 30), 7), 365);
  v_since timestamptz := now() - make_interval(days => least(greatest(coalesce(p_days, 30), 7), 365));
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception 'owner_insights: owners and managers only' using errcode = '42501';
  end if;
  -- A plan feature, checked here - the hidden card is only a courtesy.
  if not app.salon_has_feature(v_salon, 'insights') then
    raise exception 'not_in_plan: insights';
  end if;

  return jsonb_build_object(
    'days', v_days,

    'by_stylist', coalesce((
      select jsonb_agg(x order by x.revenue_paise desc, x.name)
        from (select coalesce(st.name, '') as name,
                     count(*)::integer as visits,
                     coalesce(sum(v.final_amount_paise), 0)::bigint as revenue_paise,
                     coalesce(sum(v.tip_paise), 0)::bigint as tips_paise
                from public.visits v
                left join public.staff st on st.id = v.staff_id
               where v.salon_id = v_salon and v.completed_at >= v_since
               group by st.id, st.name
               limit 50) x), '[]'::jsonb),

    'top_services', coalesce((
      select jsonb_agg(x order by x.count desc, x.name)
        from (select bi.name_snapshot as name, count(*)::integer as count,
                     coalesce(sum(bi.price_paise), 0)::bigint as revenue_paise
                from public.booking_items bi
                join public.visits v on v.booking_id = bi.booking_id
               where bi.salon_id = v_salon and bi.kind = 'service' and v.completed_at >= v_since
               group by bi.ref_id, bi.name_snapshot
               order by count(*) desc, bi.name_snapshot
               limit 10) x), '[]'::jsonb),

    'top_add_ons', coalesce((
      select jsonb_agg(x order by x.count desc, x.name)
        from (select bi.name_snapshot as name, count(*)::integer as count,
                     coalesce(sum(bi.price_paise), 0)::bigint as revenue_paise
                from public.booking_items bi
                join public.visits v on v.booking_id = bi.booking_id
               where bi.salon_id = v_salon and bi.kind = 'add_on' and v.completed_at >= v_since
               group by bi.ref_id, bi.name_snapshot
               order by count(*) desc, bi.name_snapshot
               limit 10) x), '[]'::jsonb),

    -- Of the visits in the window, how many carried at least one add-on.
    'add_on_take_up', (
      select jsonb_build_object(
               'visits', count(*)::integer,
               'with_add_on', count(*) filter (where exists (
                   select 1 from public.booking_items bi
                    where bi.booking_id = v.booking_id and bi.kind = 'add_on'))::integer)
        from public.visits v
       where v.salon_id = v_salon and v.completed_at >= v_since),

    'top_customers', coalesce((
      select jsonb_agg(x order by x.spend_paise desc, x.name)
        from (select c.id, c.name, count(*)::integer as visits,
                     coalesce(sum(v.final_amount_paise), 0)::bigint as spend_paise
                from public.visits v
                join public.customers c on c.id = v.customer_id
               where v.salon_id = v_salon and v.completed_at >= v_since
                 and c.anonymised_at is null
               group by c.id, c.name
               order by sum(v.final_amount_paise) desc nulls last, c.name
               limit 10) x), '[]'::jsonb),

    -- The number that pays for the plan: win-backs sent in the window, and how
    -- many of those customers have completed a visit since.
    'win_back', (
      select jsonb_build_object(
               'sent', count(*)::integer,
               'returned', count(*) filter (where exists (
                   select 1 from public.visits v
                    where v.customer_id = m.customer_id and v.completed_at > m.sent_at))::integer)
        from public.lifecycle_messages m
       where m.salon_id = v_salon and m.kind = 'win_back' and m.sent_at >= v_since)
  );
end;
$$;

revoke all on function public.owner_insights(integer) from public, anon;
grant execute on function public.owner_insights(integer) to authenticated;

comment on function public.owner_insights(integer) is
  'What earns (0127, Growth and Pro): revenue and tips by stylist, top services and add-ons, add-on take-up, top customers, and win-backs sent vs returned, over 7-365 days.';
