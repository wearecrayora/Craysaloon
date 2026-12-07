-- 0128 Referral cap, add-ons that fit, and ratings without gating (7 Dec 2026).
--
-- 1. REFERRAL MONTHLY CAP. A referrer earns at most N rewards a month
--    (reward_rule.referrer_monthly_cap, default 10, 0 = no cap). Decided when
--    the friend CLAIMS the code - the moment the reward is promised and fixed
--    onto the referral (0071) - so nothing promised is ever taken back. Past
--    the cap the friend still gets their welcome credit; the referrer's share of
--    that one referral is 0. This is what stops one customer farming a salon's
--    bonus budget with a stack of SIM cards.
--
-- 2. ADD-ONS THAT FIT. service_addons (0007) already says which services an
--    add-on goes with, and booking already refuses any other pairing; the app
--    now offers only those (a head massage beside a pedicure is noise), and the
--    owner sets the links in the app (set_add_on_services) as Crayora does in
--    the console. Never pre-selected (RULES 9), as before.
--
-- 3. RATINGS (PRD 10.6, as amended 7 Dec 2026). After a visit the customer is
--    asked how it was: once per visit (a constraint), 10 am-9 pm salon time, as
--    marketing - so only with the offers consent; everyone else sees the same
--    question on their home screen. EVERY rating is answered with the salon's
--    public review link, whatever the stars: no review gating (Google's policy;
--    BIS IS 19000:2022). A rating of 3 or less ALSO reaches the owner and
--    managers privately, so they can put it right. A comment is the customer's
--    own words: it goes when their identity goes (erasure), and it is in the
--    copy of their data.

-- ---------------------------------------------------------------------------
-- 1. Referral monthly cap
-- ---------------------------------------------------------------------------

alter table public.referrals add column if not exists claimed_at timestamptz;

comment on column public.referrals.claimed_at is
  'When the friend claimed the code (0128). The monthly cap counts the referrer''s rewarded claims by this.';

create or replace function public.claim_referral(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon    uuid := app.current_salon_id();
  v_customer uuid := app.current_customer_id();
  v_code     text := upper(btrim(coalesce(p_code, '')));
  v_referral record;
  v_rule     jsonb;
  v_cap      integer;
  v_tz       text;
  v_month    timestamptz;
  v_capped   boolean := false;
  v_reward   bigint;
begin
  if v_salon is null or v_customer is null then
    raise exception 'claim_referral: no customer in this session' using errcode = '42501';
  end if;

  if not app.salon_has_feature(v_salon, 'referrals') then
    return jsonb_build_object('ok', false, 'reason', 'not_in_plan');
  end if;

  if exists (select 1 from public.referrals r
              where r.salon_id = v_salon and r.referred_customer_id = v_customer) then
    -- The unique index would refuse it anyway. Answering plainly is kinder than
    -- a constraint violation, and the answer is the same either way.
    return jsonb_build_object('ok', false, 'reason', 'already_referred');
  end if;

  -- A referral is for a NEW customer. Someone who has already been in and paid
  -- cannot be referred afterwards by a friend who wants the reward.
  if exists (select 1 from public.visits v
              where v.customer_id = v_customer and v.payment_status = 'paid') then
    return jsonb_build_object('ok', false, 'reason', 'not_a_new_customer');
  end if;

  select r.id, r.referrer_id, r.status into v_referral
    from public.referrals r
   where r.salon_id = v_salon and r.code = v_code
     and r.referred_customer_id is null
   order by r.created_at
   limit 1
   for update;

  if v_referral.id is null then
    return jsonb_build_object('ok', false, 'reason', 'unknown_code');
  end if;

  if v_referral.referrer_id = v_customer then
    -- The table's check constraint refuses this too. Two refusals, on purpose:
    -- self-referral is the first thing anybody tries.
    return jsonb_build_object('ok', false, 'reason', 'self_referral');
  end if;

  select s.reward_rule, coalesce(s.timezone, 'Asia/Kolkata') into v_rule, v_tz
    from public.salons s where s.id = v_salon;
  v_rule := coalesce(v_rule, '{}'::jsonb);
  v_reward := coalesce((v_rule ->> 'referrer_paise')::bigint, 0);

  -- 0128: the referrer's monthly cap, in the salon's own calendar month.
  v_cap := coalesce((v_rule ->> 'referrer_monthly_cap')::integer, 10);
  if v_cap > 0 and v_reward > 0 then
    v_month := date_trunc('month', now() at time zone v_tz) at time zone v_tz;
    if (select count(*) from public.referrals r
         where r.salon_id = v_salon and r.referrer_id = v_referral.referrer_id
           and r.claimed_at >= v_month and r.reward_paise > 0) >= v_cap then
      v_capped := true;
      v_reward := 0;
    end if;
  end if;

  update public.referrals
     set referred_customer_id = v_customer,
         status = 'pending_visit',
         claimed_at = now(),
         -- Captured at CLAIM time, like bonus terms on a lot: changing the rule
         -- tomorrow cannot change what somebody was already promised.
         reward_paise = v_reward
   where id = v_referral.id;

  return jsonb_build_object('ok', true, 'status', 'pending_visit',
                            'referred_paise',
                            coalesce((v_rule ->> 'referred_paise')::bigint, 0),
                            'referrer_capped', v_capped);
end;
$$;

revoke all on function public.claim_referral(text) from public, anon;
grant execute on function public.claim_referral(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Add-ons that fit the service
-- ---------------------------------------------------------------------------

-- The mechanism already exists: public.service_addons (0007) links an add-on
-- to the services it is offered with, and create_booking accepts an add-on
-- only through that link (0045, 0075). What was missing is the owner's way to
-- set it: the console could, the app could not, so an add-on created in the
-- app was linked to nothing and could never be booked. One source of truth,
-- now with both doors.

-- A link names this salon's own service and add-on, however it is written.
create or replace function app.service_addon_same_salon()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.services s
                  where s.id = new.service_id and s.salon_id = new.salon_id)
     or not exists (select 1 from public.add_ons a
                     where a.id = new.add_on_id and a.salon_id = new.salon_id) then
    raise exception 'service_addons: a link must name this salon''s own service and add-on'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

revoke all on function app.service_addon_same_salon() from public, anon, authenticated;

drop trigger if exists service_addons_same_salon on public.service_addons;
create trigger service_addons_same_salon
  before insert or update on public.service_addons
  for each row execute function app.service_addon_same_salon();

-- The owner or a manager sets which services an add-on goes with, as a whole
-- set. Ids that are not this salon's own services are dropped, not linked.
create or replace function public.set_add_on_services(p_add_on_id uuid, p_service_ids uuid[])
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon  uuid := app.current_salon_id();
  v_before uuid[];
  v_after  uuid[];
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception 'set_add_on_services: owners and managers only' using errcode = '42501';
  end if;
  perform 1 from public.add_ons a where a.id = p_add_on_id and a.salon_id = v_salon for update;
  if not found then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  select coalesce(array_agg(sa.service_id order by sa.service_id), '{}') into v_before
    from public.service_addons sa where sa.add_on_id = p_add_on_id and sa.salon_id = v_salon;
  select coalesce(array_agg(s.id order by s.id), '{}') into v_after
    from public.services s
   where s.salon_id = v_salon and s.id = any(coalesce(p_service_ids, '{}'));

  delete from public.service_addons sa
   where sa.add_on_id = p_add_on_id and sa.salon_id = v_salon
     and not (sa.service_id = any(v_after));
  insert into public.service_addons (salon_id, service_id, add_on_id)
  select v_salon, x, p_add_on_id from unnest(v_after) as x
  on conflict do nothing;

  if v_before is distinct from v_after then
    insert into public.audit_log (salon_id, actor_user_id, actor_kind, action, entity,
                                  entity_id, before_state, after_state)
    values (v_salon, auth.uid(), app.current_app_role(), 'add_on.services_set', 'add_ons',
            p_add_on_id::text, jsonb_build_object('service_ids', v_before),
            jsonb_build_object('service_ids', v_after));
  end if;
  return jsonb_build_object('ok', true, 'service_ids', to_jsonb(v_after));
end;
$$;
revoke all on function public.set_add_on_services(uuid, uuid[]) from public, anon;
grant execute on function public.set_add_on_services(uuid, uuid[]) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Ratings
-- ---------------------------------------------------------------------------

alter table public.salons
  add column if not exists review_url text
    check (review_url is null or (review_url ~ '^https://[^\s<>"]+$' and length(review_url) <= 300));

comment on column public.salons.review_url is
  'The salon''s public review page, e.g. its Google review link (0128). Offered to EVERY customer who rates a visit - never only the happy ones.';

grant select (review_url) on public.salons to authenticated;

create table if not exists public.visit_ratings (
  id          uuid primary key default gen_random_uuid(),
  salon_id    uuid not null references public.salons(id) on delete cascade,
  visit_id    uuid not null references public.visits(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  stars       smallint not null check (stars between 1 and 5),
  comment     text check (comment is null or length(comment) <= 500),
  created_at  timestamptz not null default now(),
  constraint visit_ratings_once unique (visit_id)
);

comment on table public.visit_ratings is
  'One rating per visit, by the customer who had it (0128). Written only by rate_visit. The comment is erased with the customer''s identity.';

create index if not exists visit_ratings_salon_created on public.visit_ratings (salon_id, created_at desc);

alter table public.visit_ratings enable row level security;
alter table public.visit_ratings force row level security;
create policy visit_ratings_salon on public.visit_ratings
  for select using (salon_id = app.current_salon_id());
create policy customer_scope on public.visit_ratings as restrictive
  using ((app.current_app_role() <> 'customer') or (customer_id = app.current_customer_id()))
  with check ((app.current_app_role() <> 'customer') or (customer_id = app.current_customer_id()));
revoke all on public.visit_ratings from public, anon, authenticated;
grant select on public.visit_ratings to authenticated;

alter table public.lifecycle_messages drop constraint if exists lifecycle_messages_kind_check;
alter table public.lifecycle_messages
  add constraint lifecycle_messages_kind_check check (kind in ('birthday', 'win_back', 'rate_visit'));

-- The customer rates their own visit.
create or replace function public.rate_visit(p_visit_id uuid, p_stars integer, p_comment text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_customer uuid := app.current_customer_id();
  v_visit    record;
  v_comment  text := nullif(btrim(coalesce(p_comment, '')), '');
  v_url      text;
begin
  if v_customer is null then
    raise exception 'rate_visit: only the customer rates their visit' using errcode = '42501';
  end if;
  if p_stars is null or p_stars not between 1 and 5 then
    return jsonb_build_object('ok', false, 'reason', 'stars');
  end if;
  if v_comment is not null and length(v_comment) > 500 then
    return jsonb_build_object('ok', false, 'reason', 'length');
  end if;

  select v.id, v.salon_id, v.completed_at into v_visit
    from public.visits v
   where v.id = p_visit_id and v.customer_id = v_customer;
  -- Another customer's visit reads exactly like one that does not exist.
  if v_visit.id is null or v_visit.completed_at is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_visit.completed_at < now() - interval '30 days' then
    return jsonb_build_object('ok', false, 'reason', 'too_late');
  end if;

  insert into public.visit_ratings (salon_id, visit_id, customer_id, stars, comment)
  values (v_visit.salon_id, v_visit.id, v_customer, p_stars, v_comment)
  on conflict (visit_id) do nothing;
  if not found then
    return jsonb_build_object('ok', false, 'reason', 'already_rated');
  end if;

  -- Low: the owner and managers hear it privately, as well. Never instead.
  if p_stars <= 3 then
    perform app.notify_staff(v_visit.salon_id, 'staff_low_rating', 'staff_low_rating',
      jsonb_build_object('customer_id', v_customer, 'visit_id', v_visit.id, 'stars', p_stars),
      array['owner', 'manager']);
  end if;

  -- EVERY rater is offered the public review link, whatever they rated.
  select s.review_url into v_url from public.salons s where s.id = v_visit.salon_id;
  return jsonb_build_object('ok', true, 'review_url', v_url);
end;
$$;

revoke all on function public.rate_visit(uuid, integer, text) from public, anon;
grant execute on function public.rate_visit(uuid, integer, text) to authenticated;

-- What the customer's home asks: their latest visit of the last 14 days that
-- they have not rated. Null when there is none.
create or replace function public.my_rating_prompt()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
           'visit_id', v.id,
           'completed_at', v.completed_at,
           'services', (select string_agg(i.name_snapshot, ', ' order by i.created_at)
                          from public.booking_items i
                         where i.booking_id = v.booking_id and i.kind = 'service'),
           'staff', (select st.name from public.staff st where st.id = v.staff_id))
    from public.visits v
   where v.customer_id = app.current_customer_id()
     and v.completed_at > now() - interval '14 days'
     and not exists (select 1 from public.visit_ratings r where r.visit_id = v.id)
   order by v.completed_at desc
   limit 1
$$;

revoke all on function public.my_rating_prompt() from public, anon;
grant execute on function public.my_rating_prompt() to authenticated;

-- The owner sets their public review link (and Crayora can, in the console).
create or replace function public.set_review_url(p_url text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon  uuid := app.current_salon_id();
  v_url    text := nullif(btrim(coalesce(p_url, '')), '');
  v_before text;
begin
  if v_salon is null or app.current_app_role() is distinct from 'owner' then
    raise exception 'set_review_url: only the salon''s owner sets the review link' using errcode = '42501';
  end if;
  if v_url is not null and (v_url !~ '^https://[^\s<>"]+$' or length(v_url) > 300) then
    return jsonb_build_object('ok', false, 'reason', 'bad_url');
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;
  select s.review_url into v_before from public.salons s where s.id = v_salon for update;
  update public.salons set review_url = v_url, updated_at = now() where id = v_salon;
  insert into public.audit_log (salon_id, actor_user_id, actor_kind, action, entity,
                                entity_id, before_state, after_state)
  values (v_salon, auth.uid(), 'owner', 'salon.review_url_set', 'salons', v_salon::text,
          jsonb_build_object('review_url', v_before), jsonb_build_object('review_url', v_url));
  return jsonb_build_object('ok', true, 'review_url', v_url);
end;
$$;

revoke all on function public.set_review_url(text) from public, anon;
grant execute on function public.set_review_url(text) to authenticated;

create or replace function app_admin.set_review_url(p_actor_admin_id uuid, p_salon_id uuid, p_url text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url    text := nullif(btrim(coalesce(p_url, '')), '');
  v_before text;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if v_url is not null and (v_url !~ '^https://[^\s<>"]+$' or length(v_url) > 300) then
    raise exception 'app_admin: the review link must be an https:// address';
  end if;
  select s.review_url into v_before from public.salons s where s.id = p_salon_id for update;
  update public.salons set review_url = v_url, updated_at = now() where id = p_salon_id;
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'salon.review_url_set', 'salons',
    p_salon_id::text, null, jsonb_build_object('review_url', v_before),
    jsonb_build_object('review_url', v_url));
end;
$$;

-- How the salon is rated, for its owner and managers. Every plan: a salon's
-- reputation is not an upsell.
create or replace function public.rating_summary(p_days integer default 90)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_since timestamptz := now() - make_interval(days => least(greatest(coalesce(p_days, 90), 7), 365));
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception 'rating_summary: owners and managers only' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'count', (select count(*) from public.visit_ratings r
               where r.salon_id = v_salon and r.created_at >= v_since),
    'average', (select round(avg(r.stars)::numeric, 1) from public.visit_ratings r
                 where r.salon_id = v_salon and r.created_at >= v_since),
    'low', (select count(*) from public.visit_ratings r
             where r.salon_id = v_salon and r.created_at >= v_since and r.stars <= 3),
    'review_url', (select s.review_url from public.salons s where s.id = v_salon),
    'recent', coalesce((
      select jsonb_agg(x order by x.at desc)
        from (select coalesce(nullif(btrim(c.name), ''), '****' || right(coalesce(c.phone, ''), 4)) as name,
                     r.stars, r.comment, r.created_at as at
                from public.visit_ratings r
                join public.customers c on c.id = r.customer_id
               where r.salon_id = v_salon and r.created_at >= v_since
               order by r.created_at desc
               limit 20) x), '[]'::jsonb));
end;
$$;

revoke all on function public.rating_summary(integer) from public, anon;
grant execute on function public.rating_summary(integer) to authenticated;

-- The ask, once per visit, by constraint.
create or replace function app.queue_rating_prompts(p_salon_id uuid, p_limit integer default 200)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_local  timestamp;
  v_row    record;
  v_queued integer := 0;
begin
  select now() at time zone coalesce(s.timezone, 'Asia/Kolkata') into v_local
    from public.salons s where s.id = p_salon_id;
  -- 10 am to 9 pm salon time.
  if v_local is null or extract(hour from v_local) < 10 or extract(hour from v_local) >= 21 then
    return jsonb_build_object('ok', true, 'queued', 0);
  end if;

  for v_row in
    select v.id, v.customer_id
      from public.visits v
      join public.customers c on c.id = v.customer_id
     where v.salon_id = p_salon_id
       -- An hour after: long enough to be home, soon enough to remember.
       and v.completed_at between now() - interval '26 hours' and now() - interval '1 hour'
       and c.anonymised_at is null
       and c.deleted_at is null
       and not exists (select 1 from public.visit_ratings r where r.visit_id = v.id)
     order by v.completed_at
     limit greatest(coalesce(p_limit, 200), 1)
  loop
    insert into public.lifecycle_messages (salon_id, customer_id, kind, period)
    values (p_salon_id, v_row.customer_id, 'rate_visit', v_row.id::text)
    on conflict (salon_id, customer_id, kind, period) do nothing;
    if found then
      -- Asked as marketing: only with the offers consent. Everyone else sees
      -- the same question on their home screen (my_rating_prompt).
      perform app.notify(p_salon_id, v_row.customer_id, 'rate_visit', 'marketing', 'rate_visit',
        jsonb_build_object('customer_id', v_row.customer_id, 'visit_id', v_row.id));
      v_queued := v_queued + 1;
    end if;
  end loop;

  return jsonb_build_object('ok', true, 'queued', v_queued);
end;
$$;

revoke all on function app.queue_rating_prompts(uuid, integer) from public, anon, authenticated;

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
  v_ratings   integer := 0;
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

      -- 0128: how was your visit, once per visit.
      v_result := app.queue_rating_prompts(v_salon.id);
      v_ratings := v_ratings + coalesce((v_result ->> 'queued')::integer, 0);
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
    'rating_prompts', v_ratings, 'salons_failed', v_failed);
end;
$$;

insert into public.message_templates (salon_id, template_key, locale, channel, body) values
  (null, 'rate_visit', 'en', 'push', '{{salon}}: how was your visit, {{customer}}? Tap to rate it - it takes a second.'),
  (null, 'rate_visit', 'hi', 'push', '{{salon}}: {{customer}}, आपकी विज़िट कैसी रही? रेटिंग देने के लिए टैप करें - बस एक पल लगेगा।'),
  (null, 'rate_visit', 'hi_Latn', 'push', '{{salon}}: {{customer}}, aapki visit kaisi rahi? Rating dene ke liye tap karein - bas ek pal lagega.'),
  (null, 'staff_low_rating', 'en', 'push', '{{salon}}: {{customer}} rated a visit {{stars}} of 5. Worth a call.'),
  (null, 'staff_low_rating', 'hi', 'push', '{{salon}}: {{customer}} ने एक विज़िट को 5 में से {{stars}} दिए। एक कॉल कर लें।'),
  (null, 'staff_low_rating', 'hi_Latn', 'push', '{{salon}}: {{customer}} ne ek visit ko 5 mein se {{stars}} diye. Ek call kar lein.');

-- Erasure: the comment is the customer's own words, and goes with their name.
create or replace function app.erase_rating_comments_with_identity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.anonymised_at is not null and old.anonymised_at is null then
    update public.visit_ratings set comment = null where customer_id = new.id;
  end if;
  return null;
end;
$$;

revoke all on function app.erase_rating_comments_with_identity() from public, anon, authenticated;

drop trigger if exists customers_erase_rating_comments on public.customers;
create trigger customers_erase_rating_comments
  after update of anonymised_at on public.customers
  for each row execute function app.erase_rating_comments_with_identity();

-- The copy of their data includes their ratings.
do $patch$
declare
  v_def text := pg_get_functiondef('app_admin.access_request_export(uuid,uuid)'::regprocedure);
  v_new text;
begin
  v_new := replace(v_def,
    $old$    'payments', coalesce((select jsonb_agg(jsonb_build_object($old$,
    $new$    'ratings', coalesce((select jsonb_agg(jsonb_build_object(
                  'stars', rt.stars, 'comment', rt.comment, 'at', rt.created_at)
                  order by rt.created_at)
                  from public.visit_ratings rt where rt.customer_id = v_req.customer_id), '[]'),
    'payments', coalesce((select jsonb_agg(jsonb_build_object($new$);
  if v_new = v_def then
    raise exception '0128: access_request_export changed shape; add ratings by hand';
  end if;
  execute v_new;
end;
$patch$;

select app_admin.close_privileges();
