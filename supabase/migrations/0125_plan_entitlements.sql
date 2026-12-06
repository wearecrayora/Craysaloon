-- 0125 The plan decides the features (6 Dec 2026).
--
-- The website has sold three tiers since 0123 (Starter, Growth, Pro), and
-- public.plans lists what each carries. Nothing enforced it: 0087's
-- app.plan_features gave EVERY plan every gated feature and knew only two
-- ("dashboard", "referrals"), and the staff-login cap was checked nowhere. A
-- Starter salon at Rs 4,999 got everything Pro sells at Rs 9,999.
--
-- Now, from the price list itself (one list, read by the website, the console
-- and the database alike):
--
--   Starter  2 staff logins. Branded app, bookings, wallet, reminders,
--            receipts, offline mark-complete, today's dashboard.
--   Growth   5 staff logins, + add-ons at booking, birthday offers, banners.
--   Pro      unlimited logins, + refer & earn, the retention dashboard,
--            announcements, the salon's own font.
--
-- The server is the control (ARCHITECTURE 13: "the UI gate is a courtesy").
-- Where a feature is a WRITE, the write is refused; where it is something a
-- CUSTOMER sees, the customer stops seeing it. A salon that moves DOWN a plan
-- keeps its data - nothing is deleted - but cannot add to, or switch back on,
-- what its plan no longer carries, and its customers stop being offered it.
-- Anything that only removes (deactivate, clear, delete) stays open on every
-- plan. Rewards already promised (a referral claimed while on Pro) are still
-- honoured: a customer is never the one who pays for a salon's downgrade.
--
-- A salon with no subscription row is treated as Starter (0087's default). In
-- production every salon has one: the console and the website both create it
-- in the same transaction as the salon.

-- ---------------------------------------------------------------------------
-- 1. Where the features come from
-- ---------------------------------------------------------------------------

-- Every feature the database gates, in one place. my_features() reports these
-- to the app, the console's billing page shows them, and a per-salon override
-- (app_admin.set_feature_flag) may name only these.
create or replace function app.gated_features()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['dashboard', 'referrals', 'add_ons', 'birthday', 'banners',
               'retention', 'announcements', 'custom_font']
$$;

comment on function app.gated_features() is
  'The features the database gates (0125). Plan lists come from public.plans; this is the vocabulary my_features, billing_overview and set_feature_flag share.';

-- The plan's features, from public.plans. Two names predate the price list and
-- are still what the gates and the app ask for: "dashboard" (every plan's
-- today screen, the price list's dashboard_today) and "referrals" (the price
-- list's referral).
create or replace function app.plan_features(p_plan text)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select p.features
           || case when 'dashboard_today' = any(p.features) then array['dashboard'] else array[]::text[] end
           || case when 'referral' = any(p.features) then array['referrals'] else array[]::text[] end
      from public.plans p
     where p.code = p_plan), array[]::text[])
$$;

revoke all on function app.plan_features(text) from public, anon, authenticated;

comment on function app.plan_features(text) is
  'A plan''s features, read from public.plans (0125; 0087 hard-coded every feature on every plan). dashboard and referrals are aliases of dashboard_today and referral.';

create or replace function public.my_features()
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(array_agg(f order by f), array[]::text[])
    from unnest(app.gated_features()) as f
   where app.current_salon_id() is not null
     and app.salon_has_feature(app.current_salon_id(), f)
$$;

-- For RLS policies, which run as the caller: whether the caller's OWN salon has
-- a feature. app.salon_has_feature stays closed (0087) - it answers for any
-- salon, and which salon is on which plan is nobody else's business.
create or replace function app.current_salon_has(p_feature text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app.current_salon_id() is not null
     and app.salon_has_feature(app.current_salon_id(), p_feature)
$$;

comment on function app.current_salon_has(text) is
  'Does the caller''s own salon have this feature (0125)? For RLS policies; never answers for another salon.';

-- ---------------------------------------------------------------------------
-- 2. Staff logins: 2, 5 or unlimited
-- ---------------------------------------------------------------------------
-- Counted: ACTIVE manager and staff logins. The owner is not a staff login.
-- Enforced by a trigger, so the app, the console and anything written later
-- all meet the same limit; the owner's screen asks first (section 8) so it can
-- say why. A salon over its new limit after a downgrade keeps the logins it
-- has; it cannot add or switch one back on until it is under.

create or replace function app.salon_login_cap(p_salon uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select p.staff_logins
    from public.plans p
   where p.code = coalesce((select s.plan from public.subscriptions s where s.salon_id = p_salon),
                           'starter')
$$;

comment on function app.salon_login_cap(uuid) is
  'How many active manager/staff logins the salon''s plan allows; null = unlimited (0125).';

-- Would one more active login break the cap? p_except: the login being
-- switched on, so it is not counted against itself.
create or replace function app.login_cap_reached(p_salon uuid, p_except uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select count(*) from public.users u
      where u.salon_id = p_salon and u.active and u.role::text in ('manager', 'staff')
        and u.id is distinct from p_except) >= app.salon_login_cap(p_salon),
    false)
$$;

create or replace function app.enforce_login_cap()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not new.active or new.role::text not in ('manager', 'staff') then
    return new;
  end if;
  -- Already an active staff login here: an edit, not one more.
  if tg_op = 'UPDATE' and old.active and old.role::text in ('manager', 'staff')
     and old.salon_id = new.salon_id then
    return new;
  end if;
  -- Two owners adding logins at the same moment must not both see room for one.
  perform pg_advisory_xact_lock(hashtext('cray:login_cap'), hashtext(new.salon_id::text));
  if app.login_cap_reached(new.salon_id, new.id) then
    raise exception 'plan_limit: this salon''s plan allows % staff logins',
      app.salon_login_cap(new.salon_id)
      using errcode = '22023';
  end if;
  return new;
end;
$$;

revoke all on function app.enforce_login_cap() from public, anon, authenticated;

drop trigger if exists users_login_cap on public.users;
create trigger users_login_cap
  before insert or update of active, role, salon_id on public.users
  for each row execute function app.enforce_login_cap();

-- ---------------------------------------------------------------------------
-- 3. Add-ons (Growth and Pro)
-- ---------------------------------------------------------------------------
-- Three places: an add-on cannot be created or switched on without the plan
-- (the owner writes add_ons directly under RLS, the console through
-- upsert_add_on - a trigger meets both); a customer does not see them; and a
-- booking cannot carry one (booking_items is written only by the server).

create or replace function app.enforce_add_on_plan()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.active and (tg_op = 'INSERT' or not old.active)
     and not app.salon_has_feature(new.salon_id, 'add_ons') then
    raise exception 'plan_feature: add-ons are not in this salon''s plan (Growth and Pro)'
      using errcode = '22023';
  end if;
  return new;
end;
$$;

revoke all on function app.enforce_add_on_plan() from public, anon, authenticated;

drop trigger if exists add_ons_plan on public.add_ons;
create trigger add_ons_plan
  before insert or update of active on public.add_ons
  for each row execute function app.enforce_add_on_plan();

create or replace function app.enforce_add_on_item_plan()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.kind = 'add_on' and not app.salon_has_feature(new.salon_id, 'add_ons') then
    raise exception 'plan_feature: add-ons are not in this salon''s plan (Growth and Pro)'
      using errcode = '22023';
  end if;
  return new;
end;
$$;

revoke all on function app.enforce_add_on_item_plan() from public, anon, authenticated;

drop trigger if exists booking_items_add_on_plan on public.booking_items;
create trigger booking_items_add_on_plan
  before insert on public.booking_items
  for each row execute function app.enforce_add_on_item_plan();

drop policy if exists add_ons_in_plan on public.add_ons;
create policy add_ons_in_plan on public.add_ons
  as restrictive for select to authenticated
  using (app.current_app_role() is distinct from 'customer'
         or app.current_salon_has('add_ons'));

-- ---------------------------------------------------------------------------
-- 4. Banners: what a customer sees, and the backstop under section 5
-- ---------------------------------------------------------------------------

create or replace function app.enforce_banner_plan()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.active and (tg_op = 'INSERT' or not old.active)
     and not app.salon_has_feature(new.salon_id, 'banners') then
    raise exception 'plan_feature: banners are not in this salon''s plan (Growth and Pro)'
      using errcode = '22023';
  end if;
  return new;
end;
$$;

revoke all on function app.enforce_banner_plan() from public, anon, authenticated;

drop trigger if exists salon_banners_plan on public.salon_banners;
create trigger salon_banners_plan
  before insert or update of active on public.salon_banners
  for each row execute function app.enforce_banner_plan();

-- The owner and managers still see their banners (to take them down); nobody
-- else does unless the plan carries them.
drop policy if exists salon_banners_in_plan on public.salon_banners;
create policy salon_banners_in_plan on public.salon_banners
  as restrictive for select to authenticated
  using (app.current_app_role() in ('owner', 'manager')
         or app.current_salon_has('banners'));

-- The console: an override may name any gated feature, and the billing page
-- shows every one of them.

CREATE OR REPLACE FUNCTION app_admin.set_feature_flag(p_actor_admin_id uuid, p_salon_id uuid, p_flag text, p_enabled boolean, p_reason text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_before boolean;
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  if not (p_flag = any(app.gated_features())) then
    raise exception 'app_admin: unknown feature %', p_flag;
  end if;
  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'app_admin: a feature override needs a reason';
  end if;

  select enabled into v_before from public.feature_flags
   where salon_id = p_salon_id and flag = p_flag;

  if p_enabled is null then
    delete from public.feature_flags where salon_id = p_salon_id and flag = p_flag;
  else
    insert into public.feature_flags (salon_id, flag, enabled, updated_at)
    values (p_salon_id, p_flag, p_enabled, now())
    on conflict (salon_id, flag) do update set enabled = excluded.enabled, updated_at = now();
  end if;

  perform app_admin.audit(
    p_salon_id, p_actor_admin_id, 'salon.feature_flag_set', 'feature_flags',
    p_salon_id::text || ':' || p_flag, p_reason,
    jsonb_build_object('enabled', v_before), jsonb_build_object('enabled', p_enabled));
end;
$function$;

CREATE OR REPLACE FUNCTION app_admin.billing_overview(p_actor_admin_id uuid, p_salon_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  return (
    select jsonb_build_object(
      'subscription', jsonb_build_object(
          'plan', s.plan,
          'monthly_price_paise', s.monthly_price_paise,
          'billing_starts_on', s.billing_starts_on,
          'setup_fee_status', s.setup_fee_status,
          'setup_fee_paise', s.setup_fee_paise,
          'setup_fee_reference', s.setup_fee_reference,
          'setup_fee_paid_on', s.setup_fee_paid_on),
      'dates', app.billing_dates(p_salon_id),
      'writable', app.salon_writable(p_salon_id),
      'payments', coalesce((
          select jsonb_agg(jsonb_build_object(
                   'id', p.id, 'amount_paise', p.amount_paise, 'months', p.months,
                   'period_start', p.period_start, 'period_end', p.period_end,
                   'reference', p.reference, 'paid_on', p.paid_on,
                   'recorded_by', a.name, 'reverses_id', p.reverses_id, 'reason', p.reason,
                   'reversed', exists (select 1 from public.subscription_payments r
                                        where r.reverses_id = p.id)) order by p.created_at desc)
            from public.subscription_payments p
            left join public.platform_admins a on a.id = p.recorded_by
           where p.salon_id = p_salon_id), '[]'::jsonb),
      'notices', coalesce((
          select jsonb_agg(jsonb_build_object('kind', n.kind, 'due_at', n.due_at,
                                              'cycle_renews_at', n.cycle_renews_at)
                           order by n.due_at desc)
            from public.billing_notices n where n.salon_id = p_salon_id), '[]'::jsonb),
      'features', (
          select jsonb_object_agg(f, jsonb_build_object(
                   'plan', f = any(app.plan_features(s.plan)),
                   'override', (select ff.enabled from public.feature_flags ff
                                 where ff.salon_id = p_salon_id and ff.flag = f),
                   'effective', app.salon_has_feature(p_salon_id, f)))
            from unnest(app.gated_features()) as f))
      from public.subscriptions s
     where s.salon_id = p_salon_id);
end;
$function$;


-- ---------------------------------------------------------------------------
-- 5. Banners (Growth and Pro)
-- ---------------------------------------------------------------------------
-- A salon whose plan has no banners cannot put one up, or switch one back on.
-- Taking one down, reordering or deleting stays open: those only ever remove.

CREATE OR REPLACE FUNCTION public.save_salon_banner(p_id uuid, p_image_url text, p_title text, p_action text, p_active boolean, p_starts_at timestamp with time zone, p_ends_at timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_salon uuid := app.current_salon_id();
  v_user  uuid;
  v_id    uuid;
  v_live  integer;
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception 'save_salon_banner: only the owner or a manager' using errcode = '42501';
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'read_only');
  end if;
  if coalesce(p_active, true) and not app.salon_has_feature(v_salon, 'banners') then
    return jsonb_build_object('ok', false, 'reason', 'not_in_plan');
  end if;
  if not app.banner_url_ok(v_salon, p_image_url) then
    return jsonb_build_object('ok', false, 'reason', 'image');
  end if;
  if p_ends_at is not null and p_starts_at is not null and p_ends_at <= p_starts_at then
    return jsonb_build_object('ok', false, 'reason', 'dates');
  end if;

  select u.id into v_user from public.users u
   where u.auth_user_id = (select auth.uid()) and u.salon_id = v_salon;

  if p_id is null then
    -- Five at most: a carousel nobody swipes to the end of is clutter.
    select count(*) into v_live from public.salon_banners where salon_id = v_salon;
    if v_live >= 5 then
      return jsonb_build_object('ok', false, 'reason', 'too_many');
    end if;
    insert into public.salon_banners
      (salon_id, image_url, title, action, active, starts_at, ends_at, sort, created_by)
    values
      (v_salon, p_image_url, nullif(btrim(coalesce(p_title, '')), ''), coalesce(p_action, 'none'),
       coalesce(p_active, true), p_starts_at, p_ends_at,
       (select coalesce(max(sort), 0) + 1 from public.salon_banners where salon_id = v_salon),
       v_user)
    returning id into v_id;
  else
    update public.salon_banners
       set image_url = p_image_url,
           title     = nullif(btrim(coalesce(p_title, '')), ''),
           action    = coalesce(p_action, 'none'),
           active    = coalesce(p_active, true),
           starts_at = p_starts_at,
           ends_at   = p_ends_at,
           updated_at = now()
     where id = p_id and salon_id = v_salon
    returning id into v_id;
    if v_id is null then
      return jsonb_build_object('ok', false, 'reason', 'not_found');
    end if;
  end if;
  return jsonb_build_object('ok', true, 'id', v_id);
end;
$function$;


-- ---------------------------------------------------------------------------
-- 6. Birthday offers (Growth and Pro)
-- ---------------------------------------------------------------------------
-- Setting one needs the plan; clearing one never does. The daily scan sends
-- nothing for a salon without it, and the customer's card shows nothing - so a
-- downgrade stops the offer without anyone having to remember to clear it.

CREATE OR REPLACE FUNCTION public.set_birthday_offer(p_offer text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_salon  uuid := app.current_salon_id();
  v_before text;
  v_offer  text := nullif(btrim(coalesce(p_offer, '')), '');
begin
  if v_salon is null or app.current_app_role() is distinct from 'owner' then
    raise exception 'set_birthday_offer: only the salon''s owner words the birthday offer'
      using errcode = '42501';
  end if;
  if v_offer is not null and length(v_offer) not between 2 and 120 then
    return jsonb_build_object('ok', false, 'reason', 'length');
  end if;
  if v_offer is not null and not app.salon_has_feature(v_salon, 'birthday') then
    return jsonb_build_object('ok', false, 'reason', 'not_in_plan');
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  select s.birthday_offer into v_before from public.salons s where s.id = v_salon for update;
  update public.salons set birthday_offer = v_offer, updated_at = now() where id = v_salon;

  insert into public.audit_log (salon_id, actor_user_id, actor_kind, action, entity,
                                entity_id, before_state, after_state)
  values (v_salon, auth.uid(), 'owner', 'salon.birthday_offer_set', 'salons', v_salon::text,
          jsonb_build_object('birthday_offer', v_before),
          jsonb_build_object('birthday_offer', v_offer));

  return jsonb_build_object('ok', true, 'birthday_offer', v_offer);
end;
$function$;

CREATE OR REPLACE FUNCTION public.my_birthday_offer()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object('offer', s.birthday_offer,
                            'month', extract(month from c.birthday)::int,
                            'day', extract(day from c.birthday)::int)
    from public.customers c
    join public.salons s on s.id = c.salon_id
   where c.id = app.current_customer_id()
     and not c.is_minor
     and c.birthday is not null
     and s.birthday_offer is not null
     and app.salon_has_feature(s.id, 'birthday')
     and extract(month from c.birthday)
         = extract(month from (now() at time zone coalesce(s.timezone, 'Asia/Kolkata')))
$function$;

CREATE OR REPLACE FUNCTION app.queue_birthday_offers(p_salon_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_salon  record;
  v_local  timestamp;
  v_today  date;
  v_leap   boolean;
  v_row    record;
  v_queued integer := 0;
begin
  select s.birthday_offer, coalesce(s.timezone, 'Asia/Kolkata') as tz into v_salon
    from public.salons s where s.id = p_salon_id;
  if v_salon.birthday_offer is null or not app.salon_has_feature(p_salon_id, 'birthday') then
    return jsonb_build_object('ok', true, 'queued', 0);
  end if;

  v_local := now() at time zone v_salon.tz;
  -- From 10 am: a birthday wish at dawn is an alarm, not a gift.
  if extract(hour from v_local) < 10 then
    return jsonb_build_object('ok', true, 'queued', 0);
  end if;
  v_today := v_local::date;
  v_leap := extract(year from v_today)::int % 4 = 0
            and (extract(year from v_today)::int % 100 <> 0
                 or extract(year from v_today)::int % 400 = 0);

  for v_row in
    select c.id
      from public.customers c
     where c.salon_id = p_salon_id
       and c.anonymised_at is null
       and not c.is_minor
       and c.birthday is not null
       and (
         (extract(month from c.birthday) = extract(month from v_today)
          and extract(day from c.birthday) = extract(day from v_today))
         -- 29 February, in a year without one: the 28th.
         or (not v_leap and extract(month from v_today) = 2 and extract(day from v_today) = 28
             and extract(month from c.birthday) = 2 and extract(day from c.birthday) = 29)
       )
  loop
    insert into public.lifecycle_messages (salon_id, customer_id, kind, period)
    values (p_salon_id, v_row.id, 'birthday', extract(year from v_today)::text)
    on conflict (salon_id, customer_id, kind, period) do nothing;
    if found then
      -- Marketing: app.notify suppresses it without the offers consent.
      perform app.notify(p_salon_id, v_row.id, 'birthday_offer', 'marketing', 'birthday_offer',
        jsonb_build_object('customer_id', v_row.id, 'gift', v_salon.birthday_offer));
      v_queued := v_queued + 1;
    end if;
  end loop;

  return jsonb_build_object('ok', true, 'queued', v_queued);
end;
$function$;


-- ---------------------------------------------------------------------------
-- 7. The retention dashboard (Pro)
-- ---------------------------------------------------------------------------
-- Today's numbers stay on every plan; the cohort table is Pro's.

CREATE OR REPLACE FUNCTION public.owner_dashboard()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_salon  uuid := app.current_salon_id();
  v_role   text := app.current_app_role();
  v_today  date;
  v_month  date;
  v_out    jsonb;
begin
  if v_salon is null or v_role not in ('owner', 'manager') then
    raise exception 'owner_dashboard: owners and managers only' using errcode = '42501';
  end if;

  -- 0087: a plan feature, checked here - the hidden button is only a courtesy.
  if not app.salon_has_feature(v_salon, 'dashboard') then
    raise exception 'not_in_plan: dashboard';
  end if;

  v_today := app.salon_day(v_salon, now());
  v_month := date_trunc('month', v_today)::date;

  select jsonb_build_object(
    'day', v_today,

    -- TODAY IS COMPUTED FROM SOURCE, not read from the metrics table. The card
    -- then equals the completed transactions by construction (PRD 9.5 AC), and
    -- the incremental table is only ever needed for history.
    'today', (
      select jsonb_build_object(
        'revenue_paise', coalesce(sum(v.final_amount_paise), 0),
        'completed', count(*),
        'avg_bill_paise', case when count(*) > 0
                               then (sum(v.final_amount_paise) / count(*))::bigint end)
        from public.visits v
       where v.salon_id = v_salon and v.completed_at is not null
         and app.salon_day(v_salon, v.completed_at) = v_today),

    'bookings_today', (
      select jsonb_build_object(
        'live', count(*) filter (where b.status in ('pending', 'confirmed', 'completed')),
        'cancelled', count(*) filter (where b.status = 'cancelled'),
        'no_show', count(*) filter (where b.status = 'no_show'))
        from public.bookings b
       where b.salon_id = v_salon and app.salon_day(v_salon, b.starts_at) = v_today),

    'month', (
      select jsonb_build_object(
        'new_customers', coalesce(sum(m.new_customers), 0),
        'repeat_customers', coalesce(sum(m.repeat_customers), 0),
        'wallet_collected_paise', coalesce(sum(m.wallet_collected_paise), 0),
        'reminder_bookings', coalesce(sum(m.reminder_bookings), 0),
        'binds', coalesce(sum(m.binds), 0))
        from public.daily_salon_metrics m
       where m.salon_id = v_salon and m.day >= v_month and m.day < v_today),

    -- A balance the owner can SEE and cannot move (PRD 9.5: the adjust-wallet
    -- action was removed in v4.1, and no control, API or permission grants it).
    'outstanding_credit_paise', (
      select coalesce(sum(w.balance_paise), 0) from public.wallet_accounts w
       where w.salon_id = v_salon),

    -- Spend and conversion TOGETHER, never apart (PRD 9.5): cost alone invites
    -- switching reminders off, conversion alone invites paying Rs 1.28 a
    -- message without noticing.
    'messaging', jsonb_build_object(
      'spend_by_channel', coalesce((
        select jsonb_object_agg(x.channel, x.paise) from (
          select d.channel::text as channel, sum(d.cost_paise) as paise
            from public.notification_deliveries d
           where d.salon_id = v_salon and d.sent_at is not null
             and app.salon_day(v_salon, d.sent_at) >= v_month
           group by d.channel) x), '{}'::jsonb),
      'acked_pushes', (
        select count(*) from public.notification_deliveries d
         where d.salon_id = v_salon and d.channel = 'push' and d.acked_at is not null
           and app.salon_day(v_salon, d.sent_at) >= v_month),
      'reminders_sent', (
        select count(*) from public.reminders r
         where r.salon_id = v_salon and r.status in ('sent', 'delivered', 'converted')
           and app.salon_day(v_salon, r.scheduled_for) >= v_month),
      'reminder_bookings', (
        select count(distinct r.booking_id) from public.reminders r
         where r.salon_id = v_salon and r.status = 'converted' and r.booking_id is not null
           and app.salon_day(v_salon, r.scheduled_for) >= v_month)),

    'cohorts', case when not app.salon_has_feature(v_salon, 'retention') then '[]'::jsonb
               else coalesce((
      select jsonb_agg(jsonb_build_object(
               'month', c.cohort_month, 'segment', c.wallet_segment,
               'n', c.cohort_size, 'd30', c.d30, 'd60', c.d60, 'd90', c.d90)
             order by c.cohort_month, c.wallet_segment)
        from public.retention_cohorts c
       where c.salon_id = v_salon
         and c.cohort_month >= (v_month - interval '11 months')::date), '[]'::jsonb) end,

    -- Drift is SHOWN, not hidden. An owner looking at a number the system has
    -- flagged as disagreeing with the money deserves to know which one.
    -- Starts WITHOUT the customer's code, and why (0084). "Required when
    -- possible" is a control only because this is visible.
    'start_exceptions', jsonb_build_object(
      'today', (select count(*) from public.bookings b
                 where b.salon_id = v_salon and b.start_method = 'without_code'
                   and app.salon_day(v_salon, b.started_at) = v_today),
      'month', (select count(*) from public.bookings b
                 where b.salon_id = v_salon and b.start_method = 'without_code'
                   and app.salon_day(v_salon, b.started_at) >= v_month),
      'with_code_month', (select count(*) from public.bookings b
                 where b.salon_id = v_salon and b.start_method = 'code'
                   and app.salon_day(v_salon, b.started_at) >= v_month),
      'by_reason', coalesce((
        select jsonb_object_agg(x.start_note, x.n) from (
          select b.start_note, count(*) as n from public.bookings b
           where b.salon_id = v_salon and b.start_method = 'without_code'
             and app.salon_day(v_salon, b.started_at) >= v_month
           group by b.start_note) x), '{}'::jsonb)),

    'drift_days', coalesce((
      select jsonb_agg(e.payload order by (e.payload ->> 'day') desc)
        from public.domain_events e
       where e.salon_id = v_salon and e.type = 'metrics.drift'
         and (e.payload ->> 'day')::date >= v_today - 30), '[]'::jsonb)
  ) into v_out;

  return v_out;
end;
$function$;


-- ---------------------------------------------------------------------------
-- 8. The owner's login screen says WHY, before the trigger has to
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.add_staff_login(p_name text, p_phone text, p_role text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_salon uuid := app.current_salon_id();
  v_name  text := nullif(btrim(coalesce(p_name, '')), '');
  v_hash  bytea;
  v_phone text;
  v_id    uuid := extensions.gen_random_uuid();
begin
  if v_salon is null or app.current_app_role() is distinct from 'owner' then
    raise exception 'add_staff_login: only the salon''s owner adds logins'
      using errcode = '42501';
  end if;
  if p_role not in ('manager', 'staff') then
    return jsonb_build_object('ok', false, 'reason', 'bad_role');
  end if;
  if v_name is null then
    return jsonb_build_object('ok', false, 'reason', 'name_required');
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  begin
    v_hash := app.phone_hash(p_phone);
    v_phone := app.canonical_phone(p_phone);
  exception when others then
    return jsonb_build_object('ok', false, 'reason', 'bad_phone');
  end;

  if app.login_cap_reached(v_salon, null) then
    return jsonb_build_object('ok', false, 'reason', 'plan_limit',
                              'limit', app.salon_login_cap(v_salon));
  end if;

  if exists (select 1 from public.users u where u.phone_hash = v_hash and u.active) then
    -- Says THAT the number is taken, never where: the other salon is not this
    -- owner's to know about (RULES 4.4).
    return jsonb_build_object('ok', false, 'reason', 'number_in_use');
  end if;

  insert into public.users (id, salon_id, role, name, phone, phone_hash, active)
  values (v_id, v_salon, p_role::public.user_role, v_name, v_phone, v_hash, true);

  insert into public.audit_log (salon_id, actor_user_id, actor_kind, action, entity,
                                entity_id, before_state, after_state)
  values (v_salon, auth.uid(), 'owner', 'login.added', 'users', v_id::text, null,
          jsonb_build_object('name', v_name, 'role', p_role, 'phone_last4', right(v_phone, 4)));

  return jsonb_build_object('ok', true, 'id', v_id);
end;
$function$;

CREATE OR REPLACE FUNCTION public.set_staff_login_active(p_user_id uuid, p_active boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_salon uuid := app.current_salon_id();
  v_user  record;
begin
  if v_salon is null or app.current_app_role() is distinct from 'owner' then
    raise exception 'set_staff_login_active: only the salon''s owner manages logins'
      using errcode = '42501';
  end if;

  select u.id, u.role::text as role, u.active, u.phone_hash into v_user
    from public.users u
   where u.id = p_user_id and u.salon_id = v_salon;
  if not found then
    -- Another salon's login and no login at all look the same.
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_user.role = 'owner' then
    return jsonb_build_object('ok', false, 'reason', 'owner_login');
  end if;
  if p_active and exists (
    select 1 from public.users u
     where u.phone_hash = v_user.phone_hash and u.active and u.id <> p_user_id) then
    return jsonb_build_object('ok', false, 'reason', 'number_in_use');
  end if;
  if p_active and not v_user.active and app.login_cap_reached(v_salon, p_user_id) then
    return jsonb_build_object('ok', false, 'reason', 'plan_limit',
                              'limit', app.salon_login_cap(v_salon));
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  update public.users set active = p_active, updated_at = now() where id = p_user_id;

  insert into public.audit_log (salon_id, actor_user_id, actor_kind, action, entity,
                                entity_id, before_state, after_state)
  values (v_salon, auth.uid(), 'owner',
          case when p_active then 'login.activated' else 'login.deactivated' end,
          'users', p_user_id::text,
          jsonb_build_object('active', v_user.active), jsonb_build_object('active', p_active));

  return jsonb_build_object('ok', true);
end;
$function$;


-- ---------------------------------------------------------------------------
-- 9. Announcements (Pro)
-- ---------------------------------------------------------------------------
-- An announcement for a NAMED salon needs that salon's plan to carry it. A
-- super-admin broadcast to every salon (p_salon_ids null) is Crayora's own
-- notice - an app update, an outage - and goes to every plan. Existing
-- announcements carry an end date, so a downgrade lets them run out.

CREATE OR REPLACE FUNCTION app_admin.publish_announcement(p_actor_admin_id uuid, p_salon_ids uuid[], p_title text, p_body text, p_title_hi text, p_body_hi text, p_icon text, p_starts_at timestamp with time zone, p_ends_at timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_salon uuid;
  v_id    uuid;
  v_count integer := 0;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if p_salon_ids is null then
    perform app_admin.assert_super_admin(p_actor_admin_id);
  end if;

  for v_salon in
    select s.id from public.salons s
     where (p_salon_ids is null and s.status in ('active', 'setup'))
        or s.id = any (p_salon_ids)
  loop
    if p_salon_ids is not null and not app.salon_has_feature(v_salon, 'announcements') then
      raise exception 'app_admin: announcements are not in this salon''s plan (Pro)'
        using errcode = '22023';
    end if;
    insert into public.salon_announcements
      (salon_id, title, body, title_hi, body_hi, icon, starts_at, ends_at, created_by)
    values
      (v_salon, btrim(p_title), nullif(btrim(coalesce(p_body, '')), ''),
       nullif(btrim(coalesce(p_title_hi, '')), ''), nullif(btrim(coalesce(p_body_hi, '')), ''),
       coalesce(p_icon, 'campaign'), coalesce(p_starts_at, now()), p_ends_at, p_actor_admin_id)
    returning id into v_id;

    perform app_admin.audit(
      v_salon, p_actor_admin_id, 'announcement.published', 'salon_announcements', v_id::text,
      null, null,
      jsonb_build_object('title', btrim(p_title), 'starts_at', coalesce(p_starts_at, now()),
                         'ends_at', p_ends_at));
    v_count := v_count + 1;
  end loop;

  return jsonb_build_object('ok', true, 'salons', v_count);
end;
$function$;


-- ---------------------------------------------------------------------------
-- 10. Your own font (Pro)
-- ---------------------------------------------------------------------------
-- Every plan gets the brand's colours, logo and corners. The FONT is Pro's:
-- below it, heading and body are Inter (the console's default; Devanagari is
-- covered by the app's fallback either way, DESIGN 5.3). A salon that loses Pro
-- keeps the branding it has; the next publish must come back to Inter.

CREATE OR REPLACE FUNCTION app_admin.publish_branding(p_actor_admin_id uuid, p_salon_id uuid, p_tokens jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_before  jsonb;
  v_version integer;
  v_mode    text;
  v_set     jsonb;
  v_key     text;
begin
  perform app_admin.assert_admin(p_actor_admin_id);

  if p_tokens is null or jsonb_typeof(p_tokens) <> 'object' then
    raise exception 'app_admin: branding tokens must be a JSON object';
  end if;

  -- The two fields the app cannot render without. Everything else is the
  -- token package's business, not this function's.
  if coalesce(p_tokens ->> 'displayName', '') = '' then
    raise exception 'app_admin: branding must carry displayName';
  end if;
  if p_tokens -> 'brand' is null then
    raise exception 'app_admin: branding must carry a brand palette';
  end if;

  -- Resolved, both modes. The app theming itself from an unresolved document
  -- would have to derive these colours, and a second implementation of the
  -- derivation is how the preview starts lying (ADR-22).
  foreach v_mode in array array['light', 'dark'] loop
    v_set := p_tokens -> 'resolved' -> v_mode;
    if v_set is null or jsonb_typeof(v_set) <> 'object' then
      raise exception
        'app_admin: branding must carry resolved.% - the console derives it at publish, the app never computes it', v_mode;
    end if;
    foreach v_key in array array['primary', 'onPrimary', 'surface', 'textPrimary'] loop
      if coalesce(v_set -> 'color' ->> v_key, '') = '' then
        raise exception 'app_admin: resolved.%.color.% is missing', v_mode, v_key;
      end if;
    end loop;
    if v_set -> 'radius' ->> 'base' is null then
      raise exception 'app_admin: resolved.%.radius.base is missing', v_mode;
    end if;
  end loop;

  if not exists (select 1 from public.salons where id = p_salon_id) then
    raise exception 'app_admin: no salon %', p_salon_id;
  end if;

  if not app.salon_has_feature(p_salon_id, 'custom_font')
     and (coalesce(p_tokens #>> '{typography,heading,family}', 'Inter') <> 'Inter'
          or coalesce(p_tokens #>> '{typography,body,family}', 'Inter') <> 'Inter') then
    raise exception 'app_admin: a font other than Inter is in the Pro plan only'
      using errcode = '22023';
  end if;

  select tokens, version into v_before, v_version
    from public.salon_branding
   where salon_id = p_salon_id
   for update;

  if v_version is null then
    v_version := 1;
    insert into public.salon_branding (salon_id, version, tokens)
    values (p_salon_id, v_version, p_tokens);
  else
    -- Monotonic. An app that has seen version 7 must never be handed a
    -- different version 7.
    v_version := v_version + 1;
    update public.salon_branding
       set version = v_version, tokens = p_tokens, updated_at = now()
     where salon_id = p_salon_id;
  end if;

  perform app_admin.audit(
    p_salon_id, p_actor_admin_id, 'branding.published', 'salon_branding',
    p_salon_id::text, null,
    jsonb_build_object('version', v_version - 1, 'tokens', v_before),
    jsonb_build_object('version', v_version, 'tokens', p_tokens)
  );

  return v_version;
end;
$function$;


-- New app_admin bodies: CREATE OR REPLACE keeps grants, but the plane is
-- closed by an action, not a property (0020).
select app_admin.close_privileges();
