-- 0131: client records - Crayora's side and the owner's side (7 Dec 2026)
--
-- CRAYORA'S CLIENTS (the Super Admin Console):
--   1. Email to staff, owners and Crayora on every major event - one outbox
--      (platform_emails, 0124) that now knows which salon an email is about,
--      and a `staff_` kind. Staff and owners may have an email on their login.
--   2. The salon's bank account, entered in the application form and verified
--      by a Razorpay penny drop (RazorpayX fund-account validation) where that
--      is available, or by an operator by hand - audited either way.
--   3. Every event Razorpay sends about CRAYORA's own account, logged once
--      (deduplicated on Razorpay's event id) with what was done about it.
--   4. Renewal payment links: an operator creates one, the owner pays it, and
--      Razorpay's word - re-fetched from Razorpay, never the webhook body -
--      extends the paid period. A payment NEVER changes salons.status (RULES
--      6.3): only the date the billing state is computed from moves.
--   5. Notes and follow-ups on each client, by operator.
--
-- THE OWNER'S CUSTOMERS (the owner panel):
--   6. Notes and follow-ups on a customer, a record of each WhatsApp message
--      the owner opened, a customer's whole history in one call, and ready-made
--      groups to reach out to (birthdays, due, lapsed, best customers, unused
--      wallet balance). Promotional messages only to customers whose current
--      consent allows it (RULES 11.6).
--
-- What this does NOT add, on purpose (RULES §2): no payout, no refund to a
-- bank, no Crayora-held balance. The bank account is for verifying who the
-- salon is and refunding Crayora's OWN subscription; customer money still
-- settles only into each salon's own Razorpay account.

-- ===========================================================================
-- 1. Email: which salon it is about, and staff as recipients
-- ===========================================================================

alter table public.platform_emails drop constraint platform_emails_kind_check;
alter table public.platform_emails
  add constraint platform_emails_kind_check check (kind ~ '^(admin|owner|staff)_[a-z_]+$');

alter table public.platform_emails
  add column salon_id uuid references public.salons(id) on delete set null;

create index platform_emails_salon_idx on public.platform_emails (salon_id, created_at desc);

comment on column public.platform_emails.salon_id is
  'The salon an email is about (0131), for the client record. Null for an application that has no salon yet.';

-- An email on a login: where a staff member or the owner is told about the
-- events that concern them. Optional; nothing depends on it.
alter table public.users
  add column email text
  check (email is null or (length(email) <= 254 and email ~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$'));

comment on column public.users.email is
  'Optional (0131). Where this login is emailed about events that concern it: added, switched off, the salon going read-only. Set by the owner (panel) or by Crayora (console).';

create or replace function app.mail_salon(
  p_kind   text,
  p_to     text,
  p_params jsonb,
  p_salon  uuid,
  p_dedupe text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(p_to, '') !~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$' then
    return;
  end if;
  insert into public.platform_emails (kind, to_email, params, salon_id, application_id, dedupe_key)
  values (p_kind, lower(btrim(p_to)), coalesce(p_params, '{}'::jsonb), p_salon,
          (select a.id from public.salon_applications a where a.provisioned_salon_id = p_salon),
          p_dedupe)
  on conflict (dedupe_key) do nothing;
end;
$$;

-- The owner's address: their login's, else the one they applied with, else the salon's.
create or replace function app.salon_owner_email(p_salon uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select u.email from public.users u
      where u.salon_id = p_salon and u.role = 'owner' and u.active and u.email is not null
      order by u.created_at limit 1),
    (select app.signup_owner_email(a.data) from public.salon_applications a
      where a.provisioned_salon_id = p_salon),
    (select nullif(btrim(s.email), '') from public.salons s where s.id = p_salon))
$$;

-- The facts every client email carries.
create or replace function app.salon_mail_params(p_salon uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
           'salon_id', s.id,
           'salon_name', s.display_name,
           'join_code', s.join_code,
           'owner_name', (select u.name from public.users u
                           where u.salon_id = s.id and u.role = 'owner'
                           order by u.active desc, u.created_at limit 1),
           'owner_phone', (select u.phone from public.users u
                            where u.salon_id = s.id and u.role = 'owner'
                            order by u.active desc, u.created_at limit 1),
           'plan', sub.plan,
           'renews_at', sub.renews_at)
    from public.salons s
    left join public.subscriptions sub on sub.salon_id = s.id
   where s.id = p_salon
$$;

create or replace function app.mail_owner(p_kind text, p_params jsonb, p_salon uuid, p_dedupe text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app.mail_salon(p_kind, app.salon_owner_email(p_salon),
                         app.salon_mail_params(p_salon) || coalesce(p_params, '{}'::jsonb),
                         p_salon, p_dedupe);
end;
$$;

create or replace function app.mail_admins_salon(p_kind text, p_params jsonb, p_salon uuid, p_dedupe text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
  v_p jsonb := coalesce(app.salon_mail_params(p_salon), '{}'::jsonb) || coalesce(p_params, '{}'::jsonb);
begin
  for r in select id, email from public.platform_admins where active loop
    perform app.mail_salon(p_kind, r.email, v_p, p_salon, p_dedupe || ':' || r.id::text);
  end loop;
end;
$$;

-- Every active manager and stylist with an email.
create or replace function app.mail_staff(p_kind text, p_params jsonb, p_salon uuid, p_dedupe text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
  v_p jsonb := coalesce(app.salon_mail_params(p_salon), '{}'::jsonb) || coalesce(p_params, '{}'::jsonb);
begin
  for r in select id, name, email from public.users
            where salon_id = p_salon and active and role in ('manager', 'staff') and email is not null loop
    perform app.mail_salon(p_kind, r.email, v_p || jsonb_build_object('staff_name', r.name),
                           p_salon, p_dedupe || ':' || r.id::text);
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- Logins: told when they are added and when they are switched off; the owner
-- is told whenever a login is added to their salon (a security notice).
-- ---------------------------------------------------------------------------

create or replace function app.login_mail()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_p jsonb;
begin
  if new.role = 'owner' then
    return null;
  end if;
  v_p := jsonb_build_object('staff_name', new.name, 'role', new.role::text,
                            'phone_last4', right(new.phone, 4));

  if tg_op = 'INSERT' then
    if new.active then
      perform app.mail_owner('owner_login_added', v_p, new.salon_id, 'login_added:' || new.id::text);
      if new.email is not null then
        perform app.mail_salon('staff_welcome', new.email,
          app.salon_mail_params(new.salon_id) || v_p, new.salon_id, 'staff_welcome:' || new.id::text);
      end if;
    end if;
    return null;
  end if;

  -- An email added later: the welcome they missed, once.
  if new.active and new.email is not null and old.email is null then
    perform app.mail_salon('staff_welcome', new.email,
      app.salon_mail_params(new.salon_id) || v_p, new.salon_id, 'staff_welcome:' || new.id::text);
  end if;

  if old.active and not new.active and new.email is not null then
    perform app.mail_salon('staff_access_removed', new.email,
      app.salon_mail_params(new.salon_id) || v_p, new.salon_id,
      'staff_off:' || new.id::text || ':' || floor(extract(epoch from now()))::bigint::text);
  end if;
  return null;
end;
$$;

create trigger users_login_mail
  after insert or update of active, email on public.users
  for each row execute function app.login_mail();

-- The owner panel: the owner sets an email on any login of their salon,
-- their own included. A manager or stylist sets their own.
create or replace function public.set_login_email(p_user_id uuid, p_email text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_role  text := app.current_app_role();
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_row   public.users%rowtype;
begin
  if v_salon is null or v_role not in ('owner', 'manager', 'staff') then
    raise exception 'set_login_email: staff of a salon only' using errcode = '42501';
  end if;
  select * into v_row from public.users where id = p_user_id and salon_id = v_salon;
  if v_row.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_role <> 'owner' and v_row.auth_user_id is distinct from auth.uid() then
    return jsonb_build_object('ok', false, 'reason', 'not_yours');
  end if;
  if v_email is not null and (length(v_email) > 254
       or v_email !~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$') then
    return jsonb_build_object('ok', false, 'reason', 'bad_email');
  end if;
  update public.users set email = v_email, updated_at = now() where id = v_row.id;
  return jsonb_build_object('ok', true);
end;
$$;

revoke all on function public.set_login_email(uuid, text) from public, anon;
grant execute on function public.set_login_email(uuid, text) to authenticated;

-- list_staff_logins (0106) now shows the email. The return type changes, so
-- it is dropped and made again with the same rules.
drop function public.list_staff_logins();
create function public.list_staff_logins()
returns table(id uuid, role text, name text, phone_last4 text, active boolean, signed_in boolean,
              email text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
begin
  if v_salon is null or app.current_app_role() is distinct from 'owner' then
    raise exception 'list_staff_logins: only the salon''s owner manages logins'
      using errcode = '42501';
  end if;
  return query
    select u.id, u.role::text, u.name, right(u.phone, 4), u.active, (u.auth_user_id is not null),
           u.email
      from public.users u
     where u.salon_id = v_salon
     order by (u.role = 'owner') desc, u.active desc, u.name;
end;
$$;

comment on function public.list_staff_logins() is
  'The owner''s view of who can sign in to their salon - numbers by their last four only (0106), and the login''s email (0131).';

revoke all on function public.list_staff_logins() from public, anon;
grant execute on function public.list_staff_logins() to authenticated;

-- ---------------------------------------------------------------------------
-- Billing events, by email: the owner, Crayora, and on a lapse the staff too
-- (their app turns read-only and they should know why).
-- ---------------------------------------------------------------------------

create or replace function app.billing_notice_mail()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_p jsonb := jsonb_build_object('notice', new.kind, 'due_at', new.due_at,
                                  'cycle_renews_at', new.cycle_renews_at,
                                  'pay_url', (select l.short_url from public.subscription_payment_links l
                                               where l.salon_id = new.salon_id and l.status = 'created'
                                                 and (l.expire_by is null or l.expire_by > now())
                                               order by l.created_at desc limit 1));
  v_key text := new.kind || ':' || new.salon_id::text || ':' || new.cycle_renews_at::text;
begin
  perform app.mail_owner('owner_billing_notice', v_p, new.salon_id, 'notice:' || v_key);
  perform app.mail_admins_salon('admin_billing_notice', v_p, new.salon_id, 'notice:' || v_key);
  if new.kind in ('grace_started', 'suspended') then
    perform app.mail_staff('staff_salon_read_only', v_p, new.salon_id, 'notice:' || v_key);
  end if;
  return null;
end;
$$;

create trigger billing_notices_mail
  after insert on public.billing_notices
  for each row execute function app.billing_notice_mail();

-- A payment recorded emails the owner Crayora's invoice for it: 0132.

-- Renewal reminders: seven days and one day before the paid period ends, once
-- each per period. Run with the billing lifecycle (nightly, and after every
-- payment or extension).
create or replace function app.billing_due_reminders()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  r     record;
  v_n   integer := 0;
  v_win text;
  v_p   jsonb;
begin
  for r in
    select s.salon_id, s.renews_at, s.monthly_price_paise
      from public.subscriptions s
      join public.salons sa on sa.id = s.salon_id
     where s.renews_at is not null
       and sa.status = 'active'
       and s.renews_at > now()
       and s.renews_at <= now() + interval '7 days'
  loop
    v_win := case when r.renews_at <= now() + interval '1 day' then '1' else '7' end;
    v_p := jsonb_build_object(
      'renews_at', r.renews_at, 'amount_paise', r.monthly_price_paise, 'window', v_win,
      'pay_url', (select l.short_url from public.subscription_payment_links l
                   where l.salon_id = r.salon_id and l.status = 'created'
                     and (l.expire_by is null or l.expire_by > now())
                   order by l.created_at desc limit 1));
    perform app.mail_owner('owner_renewal_due', v_p, r.salon_id,
                           'due' || v_win || ':' || r.salon_id::text || ':' || r.renews_at::text);
    if v_win = '7' then
      perform app.mail_admins_salon('admin_renewal_due', v_p, r.salon_id,
                                    'due7:' || r.salon_id::text || ':' || r.renews_at::text);
    end if;
    v_n := v_n + 1;
  end loop;
  return v_n;
end;
$$;

do $patch$
declare
  v_def text := pg_get_functiondef('app.run_billing_lifecycle()'::regprocedure);
  v_new text;
begin
  v_new := replace(v_def,
    $old$  return jsonb_build_object('ok', true, 'lapsed'$old$,
    $new$  -- 0131: the renewal reminders, seven days and one day ahead.
  perform app.billing_due_reminders();

  return jsonb_build_object('ok', true, 'lapsed'$new$);
  if v_new = v_def then
    raise exception '0131: run_billing_lifecycle moved - the renewal reminders were not added';
  end if;
  execute v_new;
end;
$patch$;

-- ===========================================================================
-- 2. The salon's bank account
-- ===========================================================================
--
-- One current account per application and, once created, per salon. The
-- number is not a credential - it is printed on every cheque - but it is
-- financial data: never shown whole except to a SUPER admin who asks, with a
-- reason, audited; the last four everywhere else. A platform table with no
-- policies: service_role and the console only.

create table public.salon_bank_accounts (
  id                   uuid primary key default extensions.gen_random_uuid(),
  application_id       uuid unique references public.salon_applications(id) on delete set null,
  salon_id             uuid unique references public.salons(id) on delete restrict,
  holder_name          text not null check (length(btrim(holder_name)) between 2 and 120),
  account_number       text not null check (account_number ~ '^[0-9]{9,18}$'),
  ifsc                 text not null check (ifsc ~ '^[A-Z]{4}0[A-Z0-9]{6}$'),
  account_type         text not null default 'current' check (account_type in ('savings', 'current')),
  bank_name            text check (bank_name is null or length(bank_name) <= 120),
  branch               text check (branch is null or length(branch) <= 160),
  -- unverified: entered, not checked yet (or the automatic check is not
  --   available - failure_reason says why);
  -- pending: a penny drop is on its way;
  -- verified: the bank said the account is active (penny_drop), or an
  --   operator checked it by hand (manual);
  -- failed: the bank said invalid, or the name did not match.
  status               text not null default 'unverified'
                       check (status in ('unverified', 'pending', 'verified', 'failed')),
  method               text check (method in ('penny_drop', 'manual')),
  registered_name      text check (registered_name is null or length(registered_name) <= 160),
  name_match_score     integer check (name_match_score is null or name_match_score between 0 and 100),
  rzp_contact_id       text,
  rzp_fund_account_id  text,
  rzp_validation_id    text unique,
  utr                  text,
  failure_reason       text check (failure_reason is null or length(failure_reason) <= 300),
  verify_attempts      integer not null default 0 check (verify_attempts >= 0),
  verified_at          timestamptz,
  verified_by          uuid references public.platform_admins(id),
  verified_note        text check (verified_note is null or length(verified_note) <= 500),
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  check (application_id is not null or salon_id is not null)
);

alter table public.salon_bank_accounts enable row level security;
alter table public.salon_bank_accounts force row level security;
revoke all on public.salon_bank_accounts from public, anon, authenticated;

comment on table public.salon_bank_accounts is
  'The salon''s bank account (0131): entered by the applicant on the website or by Crayora, verified by a Razorpay penny drop or by hand. For verifying the salon and refunding Crayora''s own subscription - never a payout of customer money (RULES §2). No policies; service_role and the console only. The full number is read back only by app_admin.reveal_bank_account (super admin, audited).';

-- What may be shown: never the number, only its last four.
create or replace function app.bank_public(b public.salon_bank_accounts)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select case when b.id is null then null else jsonb_build_object(
    'holder_name', b.holder_name,
    'last4', right(b.account_number, 4),
    'ifsc', b.ifsc,
    'account_type', b.account_type,
    'bank_name', b.bank_name,
    'branch', b.branch,
    'status', b.status,
    'method', b.method,
    'registered_name', b.registered_name,
    'name_match_score', b.name_match_score,
    'failure_reason', b.failure_reason,
    'verified_at', b.verified_at,
    'updated_at', b.updated_at) end
$$;

-- A new or changed account starts again from unverified.
create or replace function app.bank_reset_on_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE'
     and (new.account_number, new.ifsc, new.holder_name)
         is distinct from (old.account_number, old.ifsc, old.holder_name) then
    new.status := 'unverified';
    new.method := null;
    new.registered_name := null;
    new.name_match_score := null;
    new.rzp_contact_id := null;
    new.rzp_fund_account_id := null;
    new.rzp_validation_id := null;
    new.utr := null;
    new.failure_reason := null;
    new.verified_at := null;
    new.verified_by := null;
    new.verified_note := null;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger salon_bank_accounts_reset
  before update on public.salon_bank_accounts
  for each row execute function app.bank_reset_on_change();

-- When the salon is created, the application's account becomes the salon's.
create or replace function app.bank_follow_salon()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.provisioned_salon_id is not null
     and old.provisioned_salon_id is null
     and not exists (select 1 from public.salon_bank_accounts b
                      where b.salon_id = new.provisioned_salon_id) then
    update public.salon_bank_accounts
       set salon_id = new.provisioned_salon_id
     where application_id = new.id and salon_id is null;
  end if;
  return null;
end;
$$;

create trigger salon_applications_bank_follow
  after update of provisioned_salon_id on public.salon_applications
  for each row execute function app.bank_follow_salon();

-- The website: save the account. Until the salon is live, like the gateway
-- keys (RULES 8.12a); after that, Crayora changes it in the console.
create or replace function public.signup_bank_save(
  p_id          uuid,
  p_token_hash  bytea,
  p_holder      text,
  p_account     text,
  p_ifsc        text,
  p_type        text,
  p_bank_name   text,
  p_branch      text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app     public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_status  public.salon_status;
  v_account text := regexp_replace(coalesce(p_account, ''), '\s+', '', 'g');
  v_ifsc    text := upper(btrim(coalesce(p_ifsc, '')));
  v_holder  text := btrim(coalesce(p_holder, ''));
  v_row     public.salon_bank_accounts%rowtype;
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_account !~ '^[0-9]{9,18}$' then
    return jsonb_build_object('ok', false, 'reason', 'bad_account');
  end if;
  if v_ifsc !~ '^[A-Z]{4}0[A-Z0-9]{6}$' then
    return jsonb_build_object('ok', false, 'reason', 'bad_ifsc');
  end if;
  if length(v_holder) not between 2 and 120 then
    return jsonb_build_object('ok', false, 'reason', 'bad_holder');
  end if;
  if p_type not in ('savings', 'current') then
    return jsonb_build_object('ok', false, 'reason', 'bad_type');
  end if;
  if v_app.provisioned_salon_id is not null then
    select status into v_status from public.salons where id = v_app.provisioned_salon_id;
    if v_status is distinct from 'setup'::public.salon_status then
      return jsonb_build_object('ok', false, 'reason', 'locked');
    end if;
  end if;

  select * into v_row from public.salon_bank_accounts
   where application_id = v_app.id
      or (v_app.provisioned_salon_id is not null and salon_id = v_app.provisioned_salon_id)
   order by (application_id = v_app.id) desc
   limit 1
   for update;

  if v_row.id is null then
    insert into public.salon_bank_accounts
      (application_id, salon_id, holder_name, account_number, ifsc, account_type, bank_name, branch)
    values
      (v_app.id, v_app.provisioned_salon_id, v_holder, v_account, v_ifsc, p_type,
       left(nullif(btrim(coalesce(p_bank_name, '')), ''), 120),
       left(nullif(btrim(coalesce(p_branch, '')), ''), 160))
    returning * into v_row;
  else
    update public.salon_bank_accounts
       set holder_name = v_holder, account_number = v_account, ifsc = v_ifsc,
           account_type = p_type,
           bank_name = left(nullif(btrim(coalesce(p_bank_name, '')), ''), 120),
           branch = left(nullif(btrim(coalesce(p_branch, '')), ''), 160)
     where id = v_row.id
    returning * into v_row;
  end if;

  update public.salon_applications set last_active_at = now(), updated_at = now() where id = v_app.id;

  return jsonb_build_object('ok', true, 'bank_id', v_row.id, 'bank', app.bank_public(v_row));
end;
$$;

create or replace function app.bank_for_application(p_app uuid)
returns public.salon_bank_accounts
language sql
stable
security definer
set search_path = ''
as $$
  select b.* from public.salon_bank_accounts b
   where b.application_id = p_app
      or b.salon_id = (select a.provisioned_salon_id from public.salon_applications a where a.id = p_app)
   order by (b.application_id = p_app) desc
   limit 1
$$;

create or replace function public.signup_bank_status(p_id uuid, p_token_hash bytea)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_app public.salon_applications%rowtype := app.signup_row(p_id, p_token_hash);
  v_row public.salon_bank_accounts%rowtype;
begin
  if v_app.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  v_row := app.bank_for_application(v_app.id);
  return jsonb_build_object('ok', true, 'bank_id', v_row.id,
                            'validation_id', v_row.rzp_validation_id,
                            'bank', app.bank_public(v_row));
end;
$$;

-- The dashboard and the form read it with everything else.
do $patch$
declare
  v_def text := pg_get_functiondef('public.signup_load(uuid,bytea)'::regprocedure);
  v_new text;
begin
  v_new := replace(v_def,
    $old$'emails_off', v_app.emails_off_at is not null);$old$,
    $new$'emails_off', v_app.emails_off_at is not null,
    -- 0131: the bank account, by its last four only.
    'bank', app.bank_public(app.bank_for_application(v_app.id)));$new$);
  if v_new = v_def then
    raise exception '0131: signup_load moved - the bank account was not added';
  end if;
  execute v_new;
end;
$patch$;

-- The penny drop, step 1: what to send to Razorpay. Service role only; five
-- attempts an account, because each costs Crayora a fee.
create or replace function public.bank_validation_begin(p_bank_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.salon_bank_accounts%rowtype;
begin
  select * into v_row from public.salon_bank_accounts where id = p_bank_id for update;
  if v_row.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_row.status = 'verified' then
    return jsonb_build_object('ok', false, 'reason', 'already_verified');
  end if;
  if v_row.status = 'pending' and v_row.updated_at > now() - interval '10 minutes' then
    return jsonb_build_object('ok', false, 'reason', 'in_progress');
  end if;
  if v_row.verify_attempts >= 5 then
    return jsonb_build_object('ok', false, 'reason', 'too_many');
  end if;
  update public.salon_bank_accounts
     set verify_attempts = verify_attempts + 1
   where id = v_row.id;
  return jsonb_build_object('ok', true, 'holder_name', v_row.holder_name,
                            'account_number', v_row.account_number, 'ifsc', v_row.ifsc,
                            'contact_id', v_row.rzp_contact_id,
                            'fund_account_id', v_row.rzp_fund_account_id,
                            'reference', 'bank:' || v_row.id::text);
end;
$$;

-- Step 2: Razorpay took it.
create or replace function public.bank_validation_started(
  p_bank_id         uuid,
  p_contact_id      text,
  p_fund_account_id text,
  p_validation_id   text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.salon_bank_accounts
     set status = 'pending', method = 'penny_drop', rzp_contact_id = p_contact_id,
         rzp_fund_account_id = p_fund_account_id, rzp_validation_id = p_validation_id,
         failure_reason = null
   where id = p_bank_id and status <> 'verified';
end;
$$;

-- Or it could not even be asked: no RazorpayX account configured, the API
-- refused (IP allow-list, no balance). The account stays unverified, with the
-- reason, for an operator to check by hand.
create or replace function public.bank_validation_unavailable(p_bank_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.salon_bank_accounts
     set status = 'unverified', failure_reason = left(coalesce(p_reason, 'unavailable'), 300)
   where id = p_bank_id and status in ('unverified', 'pending');
end;
$$;

-- Step 3: the bank's answer - from the webhook or from polling, whichever
-- comes first; the second is a no-op.
create or replace function public.bank_validation_result(
  p_validation_id   text,
  p_status          text,
  p_account_status  text,
  p_registered_name text,
  p_score           integer,
  p_utr             text,
  p_reason          text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row  public.salon_bank_accounts%rowtype;
  v_ok   boolean;
  v_why  text;
  v_p    jsonb;
begin
  select * into v_row from public.salon_bank_accounts where rzp_validation_id = p_validation_id for update;
  if v_row.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if v_row.status <> 'pending' then
    return jsonb_build_object('ok', true, 'status', v_row.status, 'unchanged', true);
  end if;
  if p_status not in ('completed', 'failed') then
    return jsonb_build_object('ok', true, 'status', 'pending');
  end if;

  -- Verified: the bank says the account is active, and the name on it is
  -- close enough to the holder's. A low score is not proof of fraud - "ASHA
  -- RAO" and "ASHA R" score low - so it fails to a person, not to a refusal.
  v_ok := p_status = 'completed' and p_account_status = 'active'
          and (p_score is null or p_score >= 60);
  v_why := case
             when v_ok then null
             when p_status = 'failed' then coalesce(nullif(p_reason, ''), 'the bank could not be reached')
             when p_account_status is distinct from 'active' then 'the bank says this account is not active'
             else 'the name on the account does not match (' || coalesce(p_registered_name, '?') || ')'
           end;

  update public.salon_bank_accounts
     set status = case when v_ok then 'verified' else 'failed' end,
         registered_name = left(p_registered_name, 160),
         name_match_score = case when p_score between 0 and 100 then p_score end,
         utr = left(p_utr, 60),
         failure_reason = left(v_why, 300),
         verified_at = case when v_ok then now() end
   where id = v_row.id
  returning * into v_row;

  v_p := jsonb_build_object('last4', right(v_row.account_number, 4), 'ifsc', v_row.ifsc,
                            'bank_name', v_row.bank_name, 'holder_name', v_row.holder_name,
                            'registered_name', v_row.registered_name, 'reason', v_why,
                            'verified', v_ok);
  perform app.bank_mail(v_row, v_p);
  return jsonb_build_object('ok', true, 'status', v_row.status);
end;
$$;

-- Owner and Crayora, by application before the salon exists, by salon after.
create or replace function app.bank_mail(b public.salon_bank_accounts, p jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_kind text := case when (p ->> 'verified')::boolean then 'bank_verified' else 'bank_failed' end;
  v_key  text := v_kind || ':' || b.id::text || ':' || coalesce(b.rzp_validation_id, b.updated_at::text);
  a      public.salon_applications%rowtype;
begin
  if b.salon_id is not null then
    perform app.mail_owner('owner_' || v_kind, p, b.salon_id, v_key);
    perform app.mail_admins_salon('admin_' || v_kind, p, b.salon_id, v_key);
  elsif b.application_id is not null then
    select * into a from public.salon_applications where id = b.application_id;
    perform app.mail_enqueue('owner_' || v_kind, app.signup_owner_email(a.data),
      p || jsonb_build_object('owner_name', coalesce(a.owner_name, a.data #>> '{owner,name}'),
                              'salon_name', a.data #>> '{salon,display_name}'),
      a.id, v_key);
    perform app.mail_admins('admin_' || v_kind,
      p || jsonb_build_object('owner_name', coalesce(a.owner_name, a.data #>> '{owner,name}'),
                              'owner_phone', a.owner_phone,
                              'salon_name', a.data #>> '{salon,display_name}',
                              'application_id', a.id),
      a.id, v_key);
  end if;
end;
$$;

-- The renewal links' table comes first: the event handlers below name it.
create table public.subscription_payment_links (
  id                       uuid primary key default extensions.gen_random_uuid(),
  salon_id                 uuid not null references public.salons(id) on delete restrict,
  rzp_link_id              text unique,
  short_url                text check (short_url is null or short_url ~ '^https://'),
  amount_paise             bigint not null check (amount_paise > 0),
  months                   integer not null check (months between 1 and 24),
  description              text check (description is null or length(description) <= 200),
  -- creating: our row exists, Razorpay has not answered; failed: it refused.
  status                   text not null default 'creating'
                           check (status in ('creating', 'created', 'partially_paid', 'paid',
                                             'expired', 'cancelled', 'failed')),
  expire_by                timestamptz,
  created_by               uuid references public.platform_admins(id),
  payment_id               text unique,
  amount_paid_paise        bigint,
  subscription_payment_id  bigint references public.subscription_payments(id),
  failure_reason           text check (failure_reason is null or length(failure_reason) <= 300),
  created_at               timestamptz not null default now(),
  updated_at               timestamptz not null default now()
);

create index subscription_payment_links_salon_idx
  on public.subscription_payment_links (salon_id, created_at desc);

alter table public.subscription_payment_links enable row level security;
alter table public.subscription_payment_links force row level security;
revoke all on public.subscription_payment_links from public, anon, authenticated;

comment on table public.subscription_payment_links is
  'Razorpay payment links for a salon''s subscription, on CRAYORA''s account (0131). Created by an operator in the console; paid by the owner; recorded when Razorpay - asked directly - says captured. No policies.';

-- ===========================================================================
-- 3. Crayora's Razorpay events
-- ===========================================================================

create table public.crayora_razorpay_events (
  id              bigint generated always as identity primary key,
  -- x-razorpay-event-id. Razorpay retries and may send an event twice.
  event_id        text not null unique,
  event           text not null check (length(event) <= 80),
  salon_id        uuid references public.salons(id) on delete set null,
  application_id  uuid references public.salon_applications(id) on delete set null,
  payment_id      text,
  order_id        text,
  link_id         text,
  refund_id       text,
  dispute_id      text,
  amount_paise    bigint,
  entity_status   text,
  -- What was done about it. Null until handled; 'error:...' is retried when
  -- Razorpay sends the event again.
  outcome         text check (outcome is null or length(outcome) <= 300),
  payload         jsonb not null,
  received_at     timestamptz not null default now(),
  handled_at      timestamptz
);

create index crayora_razorpay_events_salon_idx on public.crayora_razorpay_events (salon_id, received_at desc);
create index crayora_razorpay_events_received_idx on public.crayora_razorpay_events (received_at desc);
create index crayora_razorpay_events_payment_idx on public.crayora_razorpay_events (payment_id);

alter table public.crayora_razorpay_events enable row level security;
alter table public.crayora_razorpay_events force row level security;
revoke all on public.crayora_razorpay_events from public, anon, authenticated;

comment on table public.crayora_razorpay_events is
  'Every webhook event from CRAYORA''s own Razorpay account (0131): subscription payments, payment links, refunds, disputes, settlements, downtime, account and fund-account validation. Once per Razorpay event id. No policies; the crayora-rzp-webhook Edge Function writes, the console reads. A salon''s own Razorpay events go to rzp-webhook and webhook_events, never here.';

-- Records the event once. `fresh` is true the first time - and again when an
-- earlier delivery failed half-way (outcome null or error), so a retry from
-- Razorpay finishes the work instead of being dropped as a duplicate.
create or replace function public.crayora_rzp_record(p_event_id text, p_payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_event   text := left(coalesce(p_payload ->> 'event', ''), 80);
  v_pay     jsonb := p_payload #> '{payload,payment,entity}';
  v_link    jsonb := p_payload #> '{payload,payment_link,entity}';
  v_order   jsonb := p_payload #> '{payload,order,entity}';
  v_refund  jsonb := p_payload #> '{payload,refund,entity}';
  v_disp    jsonb := p_payload #> '{payload,dispute,entity}';
  v_notes   jsonb;
  v_salon   uuid;
  v_appl    uuid;
  v_link_id text;
  v_order_id text;
  v_row     public.crayora_razorpay_events%rowtype;
begin
  if coalesce(p_event_id, '') = '' or v_event = '' then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end if;

  v_link_id  := coalesce(v_link ->> 'id', v_pay ->> 'payment_link_id');
  v_order_id := coalesce(v_order ->> 'id', v_pay ->> 'order_id', v_link ->> 'order_id');
  v_notes    := coalesce(v_link -> 'notes', v_pay -> 'notes', v_order -> 'notes', '{}'::jsonb);
  if jsonb_typeof(v_notes) <> 'object' then
    v_notes := '{}'::jsonb;
  end if;

  -- Which client: our own payment link, else the application's order, else
  -- the notes we wrote when we created it. Never trusted for money - only to
  -- file the event under the right client.
  select l.salon_id into v_salon from public.subscription_payment_links l where l.rzp_link_id = v_link_id;
  if v_salon is null then
    select a.provisioned_salon_id, a.id into v_salon, v_appl
      from public.salon_applications a
     where a.razorpay_order_id = v_order_id or a.razorpay_payment_id = v_pay ->> 'id'
     limit 1;
  end if;
  if v_salon is null and coalesce(v_notes ->> 'salon_id', '') ~ '^[0-9a-f-]{36}$' then
    select s.id into v_salon from public.salons s where s.id = (v_notes ->> 'salon_id')::uuid;
  end if;
  if v_appl is null and coalesce(v_notes ->> 'application_id', '') ~ '^[0-9a-f-]{36}$' then
    select a.id, coalesce(v_salon, a.provisioned_salon_id) into v_appl, v_salon
      from public.salon_applications a where a.id = (v_notes ->> 'application_id')::uuid;
  end if;

  insert into public.crayora_razorpay_events
    (event_id, event, salon_id, application_id, payment_id, order_id, link_id, refund_id, dispute_id,
     amount_paise, entity_status, payload)
  values
    (left(p_event_id, 120), v_event, v_salon, v_appl,
     coalesce(v_pay ->> 'id', v_refund ->> 'payment_id', v_disp ->> 'payment_id'),
     v_order_id, v_link_id, v_refund ->> 'id', v_disp ->> 'id',
     case when coalesce(v_refund ->> 'amount', v_disp ->> 'amount', v_pay ->> 'amount',
                        v_link ->> 'amount') ~ '^[0-9]+$'
          then coalesce(v_refund ->> 'amount', v_disp ->> 'amount', v_pay ->> 'amount',
                        v_link ->> 'amount')::bigint end,
     left(coalesce(v_refund ->> 'status', v_disp ->> 'status', v_link ->> 'status',
                   v_pay ->> 'status', v_order ->> 'status'), 40),
     p_payload)
  on conflict (event_id) do nothing
  returning * into v_row;

  if v_row.id is not null then
    return jsonb_build_object('ok', true, 'fresh', true, 'id', v_row.id,
                              'salon_id', v_salon, 'application_id', v_appl);
  end if;

  select * into v_row from public.crayora_razorpay_events where event_id = left(p_event_id, 120);
  return jsonb_build_object('ok', true,
                            'fresh', v_row.outcome is null or v_row.outcome like 'error:%',
                            'id', v_row.id, 'salon_id', v_row.salon_id,
                            'application_id', v_row.application_id);
end;
$$;

create or replace function public.crayora_rzp_outcome(p_id bigint, p_outcome text)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.crayora_razorpay_events
     set outcome = left(p_outcome, 300), handled_at = now()
   where id = p_id
$$;

-- The events that only need someone told: who, and in what words, is decided
-- here, once per event.
create or replace function public.crayora_rzp_notify(p_id bigint)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  e      public.crayora_razorpay_events%rowtype;
  v_p    jsonb;
  v_key  text;
  v_link public.subscription_payment_links%rowtype;
begin
  select * into e from public.crayora_razorpay_events where id = p_id;
  if e.id is null then
    return 'missing';
  end if;
  v_key := 'rzp:' || e.event_id;
  v_p := jsonb_build_object(
    'event', e.event, 'payment_id', e.payment_id, 'order_id', e.order_id, 'link_id', e.link_id,
    'refund_id', e.refund_id, 'dispute_id', e.dispute_id, 'amount_paise', e.amount_paise,
    'status', e.entity_status,
    'reason', coalesce(e.payload #>> '{payload,payment,entity,error_description}',
                       e.payload #>> '{payload,dispute,entity,reason_description}',
                       e.payload #>> '{payload,dispute,entity,reason_code}'),
    'respond_by', e.payload #>> '{payload,dispute,entity,respond_by}',
    'method', coalesce(e.payload #>> '{payload,downtime,entity,method}',
                       e.payload #>> '{payload,payment,entity,method}'),
    'severity', e.payload #>> '{payload,downtime,entity,severity}',
    'settlement_id', e.payload #>> '{payload,settlement,entity,id}',
    'settlement_amount', e.payload #>> '{payload,settlement,entity,amount}',
    'utr', e.payload #>> '{payload,settlement,entity,utr}');

  if e.event = 'payment.failed' then
    if e.salon_id is not null then
      select * into v_link from public.subscription_payment_links
       where rzp_link_id = e.link_id or (salon_id = e.salon_id and status = 'created')
       order by (rzp_link_id = e.link_id) desc, created_at desc limit 1;
      perform app.mail_owner('owner_payment_failed', v_p || jsonb_build_object('pay_url', v_link.short_url),
                             e.salon_id, v_key);
      perform app.mail_admins_salon('admin_razorpay', v_p, e.salon_id, v_key);
    elsif e.application_id is not null then
      perform app.mail_admins('admin_razorpay', v_p || jsonb_build_object('application_id', e.application_id),
                              e.application_id, v_key);
    end if;
    -- A stranger's failed payment on Crayora's account is not news.
    return 'notified:payment_failed';
  end if;

  if e.event like 'refund.%' then
    if e.event = 'refund.processed' and e.salon_id is not null then
      perform app.mail_owner('owner_refund', v_p, e.salon_id, v_key);
    end if;
  elsif e.event like 'payment.dispute.%'
     or e.event like 'payment.downtime.%'
     or e.event = 'settlement.processed'
     or e.event like 'account.%'
     or e.event like 'payment_link.%'
     or e.event like 'invoice.%'
     or e.event like 'subscription.%' then
    null;   -- Crayora only, below
  else
    -- engage.*, agent_studio.*, order.notification.*, payment.authorized ...:
    -- kept in the log, nobody emailed.
    return 'logged';
  end if;

  if e.salon_id is not null then
    perform app.mail_admins_salon('admin_razorpay', v_p, e.salon_id, v_key);
  else
    perform app.mail_admins('admin_razorpay', v_p, e.application_id, v_key);
  end if;
  return 'notified:' || e.event;
end;
$$;

-- ===========================================================================
-- 4. Renewal payment links
-- ===========================================================================

-- THE one path from a paid link to a longer subscription. The amount is the
-- one Razorpay reports for the payment, fetched by the caller from Razorpay's
-- API, and it must cover the link. Never touches salons.status (RULES 6.3).
create or replace function app.subscription_link_paid(p_link_id text, p_payment_id text, p_amount bigint)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_link   public.subscription_payment_links%rowtype;
  v_renews timestamptz;
  v_start  timestamptz;
  v_end    timestamptz;
  v_pay    bigint;
begin
  select * into v_link from public.subscription_payment_links where rzp_link_id = p_link_id for update;
  if v_link.id is null then
    return jsonb_build_object('ok', false, 'reason', 'unknown_link');
  end if;
  if v_link.status = 'paid' then
    if v_link.payment_id = p_payment_id then
      return jsonb_build_object('ok', true, 'already', true, 'salon_id', v_link.salon_id);
    end if;
    return jsonb_build_object('ok', false, 'reason', 'duplicate_payment', 'salon_id', v_link.salon_id);
  end if;
  if coalesce(p_payment_id, '') !~ '^pay_[A-Za-z0-9]+$' then
    return jsonb_build_object('ok', false, 'reason', 'bad_payment');
  end if;
  if p_amount is null or p_amount < v_link.amount_paise then
    return jsonb_build_object('ok', false, 'reason', 'amount_short', 'salon_id', v_link.salon_id);
  end if;
  if exists (select 1 from public.subscription_payments
              where reference = 'razorpay:' || p_payment_id) then
    return jsonb_build_object('ok', false, 'reason', 'payment_already_recorded',
                              'salon_id', v_link.salon_id);
  end if;

  select renews_at into v_renews from public.subscriptions where salon_id = v_link.salon_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'reason', 'no_subscription', 'salon_id', v_link.salon_id);
  end if;
  -- As for an offline payment (0087): the period runs on from where the last
  -- one ended. A salon never billed starts today.
  v_start := coalesce(v_renews, now());
  v_end := v_start + make_interval(months => v_link.months);

  insert into public.subscription_payments
    (salon_id, amount_paise, months, period_start, period_end, reference, paid_on, recorded_by, source)
  values
    (v_link.salon_id, p_amount, v_link.months, v_start, v_end, 'razorpay:' || p_payment_id,
     current_date, null, 'razorpay')
  returning id into v_pay;

  update public.subscriptions set renews_at = v_end, updated_at = now() where salon_id = v_link.salon_id;

  update public.subscription_payment_links
     set status = 'paid', payment_id = p_payment_id, amount_paid_paise = p_amount,
         subscription_payment_id = v_pay, updated_at = now()
   where id = v_link.id;

  perform app.run_billing_lifecycle();

  insert into public.audit_log
    (salon_id, actor_user_id, actor_kind, action, entity, entity_id, reason, before_state, after_state)
  values
    (v_link.salon_id, null, 'razorpay', 'subscription.link_paid', 'subscription_payments', v_pay::text,
     null, jsonb_build_object('renews_at', v_renews),
     jsonb_build_object('renews_at', v_end, 'amount_paise', p_amount, 'months', v_link.months,
                        'payment', 'razorpay:' || p_payment_id, 'link', p_link_id));

  return jsonb_build_object('ok', true, 'salon_id', v_link.salon_id, 'renews_at', v_end);
end;
$$;

create or replace function public.crayora_link_paid(p_link_id text, p_payment_id text, p_amount bigint)
returns jsonb
language sql
security definer
set search_path = ''
as $$ select app.subscription_link_paid(p_link_id, p_payment_id, p_amount) $$;

create or replace function public.crayora_link_status(p_link_id text, p_status text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_link public.subscription_payment_links%rowtype;
begin
  if p_status not in ('partially_paid', 'expired', 'cancelled') then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end if;
  update public.subscription_payment_links
     set status = p_status, updated_at = now()
   where rzp_link_id = p_link_id and status in ('creating', 'created', 'partially_paid')
  returning * into v_link;
  return jsonb_build_object('ok', true, 'changed', v_link.id is not null, 'salon_id', v_link.salon_id);
end;
$$;

-- ===========================================================================
-- 5. Notes on a client, by operator
-- ===========================================================================

create table public.client_notes (
  id            bigint generated always as identity primary key,
  salon_id      uuid not null references public.salons(id) on delete cascade,
  author        uuid not null references public.platform_admins(id),
  kind          text not null default 'note'
                check (kind in ('note', 'call', 'whatsapp', 'email', 'meeting', 'payment_followup')),
  body          text not null check (length(btrim(body)) between 1 and 4000),
  follow_up_on  date,
  done_at       timestamptz,
  created_at    timestamptz not null default now()
);

create index client_notes_salon_idx on public.client_notes (salon_id, created_at desc);
create index client_notes_follow_up_idx on public.client_notes (follow_up_on) where done_at is null;

alter table public.client_notes enable row level security;
alter table public.client_notes force row level security;
revoke all on public.client_notes from public, anon, authenticated;

comment on table public.client_notes is
  'Crayora''s notes on a client salon (0131): calls, WhatsApp messages sent, follow-ups. No policies; console only, through app_admin.';

-- ===========================================================================
-- The console's door to all of it: app_admin, audited (RULES 6.5)
-- ===========================================================================

create or replace function app_admin.add_client_note(
  p_actor_admin_id uuid,
  p_salon_id       uuid,
  p_kind           text,
  p_body           text,
  p_follow_up_on   date default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id bigint;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  insert into public.client_notes (salon_id, author, kind, body, follow_up_on)
  values (p_salon_id, p_actor_admin_id, coalesce(p_kind, 'note'), btrim(p_body), p_follow_up_on)
  returning id into v_id;
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'client.note_added', 'client_notes',
                          v_id::text, null, null,
                          jsonb_build_object('kind', p_kind, 'follow_up_on', p_follow_up_on));
  return v_id;
end;
$$;

create or replace function app_admin.close_client_follow_up(p_actor_admin_id uuid, p_note_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  update public.client_notes set done_at = now()
   where id = p_note_id and done_at is null
  returning salon_id into v_salon;
  if v_salon is not null then
    perform app_admin.audit(v_salon, p_actor_admin_id, 'client.follow_up_done', 'client_notes',
                            p_note_id::text);
  end if;
end;
$$;

create or replace function app_admin.set_login_email(p_actor_admin_id uuid, p_user_id uuid, p_email text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row   public.users%rowtype;
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  select * into v_row from public.users where id = p_user_id;
  if v_row.id is null then
    raise exception 'app_admin: no such login';
  end if;
  if v_email is not null and v_email !~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$' then
    raise exception 'app_admin: that is not an email address';
  end if;
  update public.users set email = v_email, updated_at = now() where id = v_row.id;
  perform app_admin.audit(v_row.salon_id, p_actor_admin_id, 'login.email_set', 'users',
                          v_row.id::text, null, jsonb_build_object('email', v_row.email),
                          jsonb_build_object('email', v_email));
end;
$$;

-- Crayora enters or corrects the salon's bank account (the website is locked
-- once the salon is live).
create or replace function app_admin.set_bank_account(
  p_actor_admin_id uuid,
  p_salon_id       uuid,
  p_holder         text,
  p_account        text,
  p_ifsc           text,
  p_type           text,
  p_bank_name      text,
  p_branch         text,
  p_reason         text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_account text := regexp_replace(coalesce(p_account, ''), '\s+', '', 'g');
  v_ifsc    text := upper(btrim(coalesce(p_ifsc, '')));
  v_before  public.salon_bank_accounts%rowtype;
  v_row     public.salon_bank_accounts%rowtype;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'app_admin: changing a salon''s bank account needs a reason';
  end if;
  if v_account !~ '^[0-9]{9,18}$' then
    raise exception 'app_admin: an account number is 9 to 18 digits';
  end if;
  if v_ifsc !~ '^[A-Z]{4}0[A-Z0-9]{6}$' then
    raise exception 'app_admin: that is not an IFSC';
  end if;
  if p_type not in ('savings', 'current') then
    raise exception 'app_admin: account type is savings or current';
  end if;

  select * into v_before from public.salon_bank_accounts where salon_id = p_salon_id for update;
  if v_before.id is null then
    insert into public.salon_bank_accounts
      (salon_id, holder_name, account_number, ifsc, account_type, bank_name, branch)
    values (p_salon_id, btrim(p_holder), v_account, v_ifsc, p_type,
            nullif(btrim(coalesce(p_bank_name, '')), ''), nullif(btrim(coalesce(p_branch, '')), ''))
    returning * into v_row;
  else
    update public.salon_bank_accounts
       set holder_name = btrim(p_holder), account_number = v_account, ifsc = v_ifsc,
           account_type = p_type, bank_name = nullif(btrim(coalesce(p_bank_name, '')), ''),
           branch = nullif(btrim(coalesce(p_branch, '')), '')
     where id = v_before.id
    returning * into v_row;
  end if;

  -- The audit names the account by its last four, like the console does.
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'bank.account_set', 'salon_bank_accounts',
                          v_row.id::text, p_reason,
                          case when v_before.id is not null then app.bank_public(v_before) end,
                          app.bank_public(v_row));
  return jsonb_build_object('bank_id', v_row.id, 'bank', app.bank_public(v_row));
end;
$$;

-- An operator checked it by hand (a cancelled cheque, a bank statement).
create or replace function app_admin.verify_bank_manually(
  p_actor_admin_id uuid,
  p_salon_id       uuid,
  p_how            text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.salon_bank_accounts%rowtype;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if coalesce(btrim(p_how), '') = '' then
    raise exception 'app_admin: say how the account was checked - it is the audit entry';
  end if;
  update public.salon_bank_accounts
     set status = 'verified', method = 'manual', verified_at = now(),
         verified_by = p_actor_admin_id, verified_note = left(btrim(p_how), 500), failure_reason = null
   where salon_id = p_salon_id
  returning * into v_row;
  if v_row.id is null then
    raise exception 'app_admin: this salon has no bank account yet';
  end if;
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'bank.verified_manually', 'salon_bank_accounts',
                          v_row.id::text, p_how, null, app.bank_public(v_row));
  perform app.bank_mail(v_row, jsonb_build_object('last4', right(v_row.account_number, 4),
                                                  'ifsc', v_row.ifsc, 'bank_name', v_row.bank_name,
                                                  'holder_name', v_row.holder_name, 'verified', true,
                                                  'manual', true));
end;
$$;

-- The penny drop, started from the console: the same three steps as the
-- website, audited because an operator spent a fee on it.
create or replace function app_admin.bank_validation_begin(p_actor_admin_id uuid, p_salon_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id  uuid;
  v_out jsonb;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  select id into v_id from public.salon_bank_accounts where salon_id = p_salon_id;
  if v_id is null then
    raise exception 'app_admin: this salon has no bank account yet';
  end if;
  v_out := public.bank_validation_begin(v_id);
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'bank.validation_started', 'salon_bank_accounts',
                          v_id::text, null, null,
                          jsonb_build_object('ok', v_out -> 'ok', 'reason', v_out -> 'reason'));
  return v_out || jsonb_build_object('bank_id', v_id);
end;
$$;

create or replace function app_admin.bank_validation_record(
  p_actor_admin_id  uuid,
  p_salon_id        uuid,
  p_contact_id      text,
  p_fund_account_id text,
  p_validation_id   text,
  p_unavailable     text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  select id into v_id from public.salon_bank_accounts where salon_id = p_salon_id;
  if v_id is null then
    raise exception 'app_admin: this salon has no bank account yet';
  end if;
  if p_validation_id is not null then
    perform public.bank_validation_started(v_id, p_contact_id, p_fund_account_id, p_validation_id);
  else
    perform public.bank_validation_unavailable(v_id, p_unavailable);
  end if;
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'bank.validation_recorded', 'salon_bank_accounts',
                          v_id::text, p_unavailable, null,
                          jsonb_build_object('validation_id', p_validation_id));
end;
$$;

create or replace function app_admin.bank_validation_result(
  p_actor_admin_id  uuid,
  p_validation_id   text,
  p_status          text,
  p_account_status  text,
  p_registered_name text,
  p_score           integer,
  p_utr             text,
  p_reason          text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_out   jsonb;
  v_salon uuid;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  v_out := public.bank_validation_result(p_validation_id, p_status, p_account_status, p_registered_name,
                                         p_score, p_utr, p_reason);
  select salon_id into v_salon from public.salon_bank_accounts where rzp_validation_id = p_validation_id;
  perform app_admin.audit(v_salon, p_actor_admin_id, 'bank.validation_checked', 'salon_bank_accounts',
                          p_validation_id, null, null, v_out);
  return v_out;
end;
$$;

-- The whole number, to a super admin, with a reason - every time.
create or replace function app_admin.reveal_bank_account(
  p_actor_admin_id uuid,
  p_salon_id       uuid,
  p_reason         text
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.salon_bank_accounts%rowtype;
begin
  perform app_admin.assert_super_admin(p_actor_admin_id);
  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'app_admin: seeing the full account number needs a reason';
  end if;
  select * into v_row from public.salon_bank_accounts where salon_id = p_salon_id;
  if v_row.id is null then
    raise exception 'app_admin: this salon has no bank account';
  end if;
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'bank.number_revealed', 'salon_bank_accounts',
                          v_row.id::text, p_reason);
  return v_row.account_number;
end;
$$;

-- Payment links: the row first (its id is Razorpay's reference), then
-- Razorpay, then the answer. The console makes the Razorpay call in between.
create or replace function app_admin.payment_link_prepare(
  p_actor_admin_id uuid,
  p_salon_id       uuid,
  p_amount_paise   bigint,
  p_months         integer,
  p_description    text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if p_amount_paise is null or p_amount_paise < 100 then
    raise exception 'app_admin: a payment link is for at least ₹1';
  end if;
  if p_months is null or p_months not between 1 and 24 then
    raise exception 'app_admin: a payment covers 1 to 24 months';
  end if;
  if not exists (select 1 from public.subscriptions where salon_id = p_salon_id) then
    raise exception 'app_admin: this salon has no subscription';
  end if;
  insert into public.subscription_payment_links (salon_id, amount_paise, months, description, created_by)
  values (p_salon_id, p_amount_paise, p_months, left(nullif(btrim(coalesce(p_description, '')), ''), 200),
          p_actor_admin_id)
  returning id into v_id;
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'subscription.link_prepared',
                          'subscription_payment_links', v_id::text, null, null,
                          jsonb_build_object('amount_paise', p_amount_paise, 'months', p_months));
  return app.salon_mail_params(p_salon_id)
         || jsonb_build_object('link_row_id', v_id, 'owner_email', app.salon_owner_email(p_salon_id));
end;
$$;

create or replace function app_admin.payment_link_created(
  p_actor_admin_id uuid,
  p_link_row_id    uuid,
  p_rzp_link_id    text,
  p_short_url      text,
  p_expire_by      timestamptz,
  p_failure        text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_link public.subscription_payment_links%rowtype;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if p_rzp_link_id is not null then
    update public.subscription_payment_links
       set status = 'created', rzp_link_id = p_rzp_link_id, short_url = p_short_url,
           expire_by = p_expire_by, updated_at = now()
     where id = p_link_row_id and status = 'creating'
    returning * into v_link;
  else
    update public.subscription_payment_links
       set status = 'failed', failure_reason = left(coalesce(p_failure, 'refused'), 300), updated_at = now()
     where id = p_link_row_id and status = 'creating'
    returning * into v_link;
  end if;
  if v_link.id is null then
    raise exception 'app_admin: no such payment link waiting for Razorpay';
  end if;
  perform app_admin.audit(v_link.salon_id, p_actor_admin_id,
                          case when p_rzp_link_id is not null then 'subscription.link_created'
                               else 'subscription.link_failed' end,
                          'subscription_payment_links', v_link.id::text, p_failure, null,
                          jsonb_build_object('rzp_link_id', p_rzp_link_id, 'short_url', p_short_url));
  if p_rzp_link_id is not null then
    perform app.mail_owner('owner_payment_link',
      jsonb_build_object('pay_url', p_short_url, 'amount_paise', v_link.amount_paise,
                         'months', v_link.months, 'expire_by', p_expire_by,
                         'description', v_link.description),
      v_link.salon_id, 'link:' || v_link.id::text);
  end if;
end;
$$;

create or replace function app_admin.payment_link_cancelled(p_actor_admin_id uuid, p_link_row_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_link public.subscription_payment_links%rowtype;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  update public.subscription_payment_links
     set status = 'cancelled', updated_at = now()
   where id = p_link_row_id and status in ('creating', 'created', 'partially_paid')
  returning * into v_link;
  if v_link.id is null then
    raise exception 'app_admin: that link is not open';
  end if;
  perform app_admin.audit(v_link.salon_id, p_actor_admin_id, 'subscription.link_cancelled',
                          'subscription_payment_links', v_link.id::text);
end;
$$;

-- "Check with Razorpay": the console asked Razorpay, which says this link is
-- paid by this payment, captured, for this amount.
create or replace function app_admin.payment_link_sync(
  p_actor_admin_id uuid,
  p_link_row_id    uuid,
  p_payment_id     text,
  p_amount_paise   bigint
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_link public.subscription_payment_links%rowtype;
  v_out  jsonb;
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  select * into v_link from public.subscription_payment_links where id = p_link_row_id;
  if v_link.rzp_link_id is null then
    raise exception 'app_admin: that link was never created at Razorpay';
  end if;
  v_out := app.subscription_link_paid(v_link.rzp_link_id, p_payment_id, p_amount_paise);
  perform app_admin.audit(v_link.salon_id, p_actor_admin_id, 'subscription.link_synced',
                          'subscription_payment_links', v_link.id::text, null, null, v_out);
  return v_out;
end;
$$;

-- Read-only and STABLE: the client list, with the money and the risk in one row.
create or replace function app_admin.client_list(p_actor_admin_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', s.id, 'display_name', s.display_name, 'legal_name', s.legal_name,
             'join_code', s.join_code, 'status', s.status, 'city',
             coalesce((select coalesce(a.city, a.data #>> '{salon,address,city}')
                         from public.salon_applications a where a.provisioned_salon_id = s.id),
                      s.address),
             'owner_name', o.name, 'owner_phone', o.phone,
             'owner_email', app.salon_owner_email(s.id),
             'plan', sub.plan, 'monthly_price_paise', sub.monthly_price_paise,
             'billing', app.billing_state(s.id), 'renews_at', sub.renews_at,
             'paid_total_paise', coalesce((select sum(p.amount_paise) from public.subscription_payments p
                                            where p.salon_id = s.id), 0),
             'last_paid_on', (select max(p.paid_on) from public.subscription_payments p
                               where p.salon_id = s.id and p.amount_paise > 0),
             'open_link', (select l.short_url from public.subscription_payment_links l
                            where l.salon_id = s.id and l.status = 'created'
                              and (l.expire_by is null or l.expire_by > now())
                            order by l.created_at desc limit 1),
             'bank_status', (select b.status from public.salon_bank_accounts b where b.salon_id = s.id),
             'customers', (select count(*) from public.customers c
                            where c.salon_id = s.id and c.deleted_at is null),
             'logins', (select count(*) from public.users u where u.salon_id = s.id and u.active),
             'next_follow_up', (select min(n.follow_up_on) from public.client_notes n
                                 where n.salon_id = s.id and n.done_at is null),
             'last_contact_at', (select max(n.created_at) from public.client_notes n where n.salon_id = s.id),
             'created_at', s.created_at)
           order by s.created_at desc)
      from public.salons s
      left join public.subscriptions sub on sub.salon_id = s.id
      left join lateral (select u.name, u.phone from public.users u
                          where u.salon_id = s.id and u.role = 'owner'
                          order by u.active desc, u.created_at limit 1) o on true),
    '[]'::jsonb);
end;
$$;

-- ===========================================================================
-- 6. The owner's customers: notes, follow-ups, the contact log, the 360 view
--    and the groups to reach out to
-- ===========================================================================

create table public.customer_notes (
  id            uuid primary key default extensions.gen_random_uuid(),
  salon_id      uuid not null references public.salons(id) on delete cascade,
  customer_id   uuid not null references public.customers(id) on delete cascade,
  author_id     uuid references public.users(id) on delete set null,
  -- note: written by the owner or a manager. whatsapp: a message the owner
  -- opened in WhatsApp from the panel (which one, not its words).
  kind          text not null default 'note' check (kind in ('note', 'whatsapp', 'call')),
  body          text not null check (length(btrim(body)) between 1 and 2000),
  template      text check (template is null or template ~ '^[a-z_]{2,40}$'),
  follow_up_on  date,
  done_at       timestamptz,
  created_at    timestamptz not null default now()
);

create index customer_notes_customer_idx on public.customer_notes (salon_id, customer_id, created_at desc);
create index customer_notes_follow_up_idx on public.customer_notes (salon_id, follow_up_on)
  where done_at is null and follow_up_on is not null;

alter table public.customer_notes enable row level security;
alter table public.customer_notes force row level security;

-- Read by the salon's owner and managers; written only by the functions
-- below. A customer never sees what the salon wrote about them in the app -
-- it is theirs on request, in their copy of their data.
create policy customer_notes_read on public.customer_notes
  for select to authenticated
  using (salon_id = app.current_salon_id() and app.current_app_role() in ('owner', 'manager'));
create policy customer_scope on public.customer_notes as restrictive
  using ((app.current_app_role() <> 'customer') or (customer_id = app.current_customer_id()))
  with check ((app.current_app_role() <> 'customer') or (customer_id = app.current_customer_id()));

revoke all on public.customer_notes from public, anon, authenticated;
grant select on public.customer_notes to authenticated;

comment on table public.customer_notes is
  'The owner''s and managers'' notes on a customer, their follow-ups, and a log of WhatsApp messages opened from the panel (0131). Written only by add_customer_note / log_customer_message / close_customer_follow_up. Erased with the customer''s identity.';

-- Erasure is anonymisation (RULES 11): what the salon wrote about a person is
-- identity, not books, so it goes with them.
create or replace function app.customer_notes_erase()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.customer_notes where customer_id = new.id;
  return null;
end;
$$;

create trigger customers_notes_erase
  after update of anonymised_at on public.customers
  for each row when (old.anonymised_at is null and new.anonymised_at is not null)
  execute function app.customer_notes_erase();

create or replace function app.assert_owner_or_manager(p_fn text)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
begin
  if v_salon is null or app.current_app_role() not in ('owner', 'manager') then
    raise exception '%: owners and managers only', p_fn using errcode = '42501';
  end if;
  return v_salon;
end;
$$;

create or replace function app.current_user_row_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select u.id from public.users u
   where u.auth_user_id = auth.uid() and u.salon_id = app.current_salon_id() and u.active
   limit 1
$$;

-- What the salon may say to this customer, from the CURRENT state of their
-- consent (consent_state: the last row per purpose). Service messages need
-- service_communication; anything promotional needs promotional too.
create or replace function app.customer_reach(p_salon uuid, p_customer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'service', coalesce((select cs.granted from public.consent_state cs
                          where cs.salon_id = p_salon and cs.customer_id = p_customer
                            and cs.purpose = 'service_communication'), false),
    'promotional', coalesce((select cs.granted from public.consent_state cs
                              where cs.salon_id = p_salon and cs.customer_id = p_customer
                                and cs.purpose = 'promotional'), false),
    'whatsapp', coalesce((select cs.granted from public.consent_state cs
                           where cs.salon_id = p_salon and cs.customer_id = p_customer
                             and cs.purpose = 'whatsapp'), false))
$$;

create or replace function public.add_customer_note(p_customer uuid, p_body text, p_follow_up_on date default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.assert_owner_or_manager('add_customer_note');
  v_id    uuid;
begin
  if not exists (select 1 from public.customers c
                  where c.id = p_customer and c.salon_id = v_salon and c.anonymised_at is null) then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  if length(btrim(coalesce(p_body, ''))) not between 1 and 2000 then
    return jsonb_build_object('ok', false, 'reason', 'bad_note');
  end if;
  if p_follow_up_on is not null and p_follow_up_on < current_date - 1 then
    return jsonb_build_object('ok', false, 'reason', 'past_date');
  end if;
  insert into public.customer_notes (salon_id, customer_id, author_id, kind, body, follow_up_on)
  values (v_salon, p_customer, app.current_user_row_id(), 'note', btrim(p_body), p_follow_up_on)
  returning id into v_id;
  return jsonb_build_object('ok', true, 'id', v_id);
end;
$$;

create or replace function public.close_customer_follow_up(p_note uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.assert_owner_or_manager('close_customer_follow_up');
begin
  update public.customer_notes set done_at = now()
   where id = p_note and salon_id = v_salon and done_at is null;
  return jsonb_build_object('ok', found);
end;
$$;

-- The owner opened a WhatsApp message to this customer. Recorded so the
-- panel can show "last messaged 3 days ago" and nobody is messaged twice in
-- a morning. Refused when consent does not allow that kind of message.
create or replace function public.log_customer_message(p_customer uuid, p_template text, p_promotional boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.assert_owner_or_manager('log_customer_message');
  v_reach jsonb;
begin
  if coalesce(p_template, '') !~ '^[a-z_]{2,40}$' then
    return jsonb_build_object('ok', false, 'reason', 'bad_template');
  end if;
  if not exists (select 1 from public.customers c
                  where c.id = p_customer and c.salon_id = v_salon
                    and c.anonymised_at is null and c.deleted_at is null) then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  v_reach := app.customer_reach(v_salon, p_customer);
  if coalesce(p_promotional, true) and not (v_reach ->> 'promotional')::boolean then
    return jsonb_build_object('ok', false, 'reason', 'no_consent');
  end if;
  if not coalesce(p_promotional, true) and not (v_reach ->> 'service')::boolean
     and not (v_reach ->> 'promotional')::boolean then
    return jsonb_build_object('ok', false, 'reason', 'no_consent');
  end if;
  insert into public.customer_notes (salon_id, customer_id, author_id, kind, body, template)
  values (v_salon, p_customer, app.current_user_row_id(), 'whatsapp',
          'WhatsApp message: ' || replace(p_template, '_', ' '), p_template);
  return jsonb_build_object('ok', true);
end;
$$;

-- One customer, everything the salon knows: who, how they visit and spend,
-- their wallet and points, what they like, what they agreed to, and the notes.
create or replace function public.customer_360(p_customer uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.assert_owner_or_manager('customer_360');
  c       public.customers%rowtype;
begin
  select * into c from public.customers
   where id = p_customer and salon_id = v_salon and anonymised_at is null and deleted_at is null;
  if c.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;

  return jsonb_build_object(
    'ok', true,
    'customer', jsonb_build_object(
      'id', c.id, 'name', c.name, 'phone', c.phone, 'birthday', c.birthday,
      'anniversary', c.anniversary, 'language', c.language, 'tier', c.tier,
      'loyalty_points', c.loyalty_points, 'joined_at', c.created_at,
      'last_visit_at', c.last_visit_at, 'is_minor', c.is_minor),
    'wallet_paise', coalesce((select w.balance_paise from public.wallet_accounts w
                               where w.customer_id = c.id), 0),
    'stats', (select jsonb_build_object(
                'visits', count(*),
                'spent_paise', coalesce(sum(v.final_amount_paise), 0),
                'avg_paise', coalesce(round(avg(v.final_amount_paise))::bigint, 0),
                'first_visit_at', min(v.completed_at))
                from public.visits v where v.customer_id = c.id and v.salon_id = v_salon),
    'favourites', coalesce((
        select jsonb_agg(jsonb_build_object('name', f.name, 'times', f.n) order by f.n desc)
          from (select bi.name_snapshot as name, count(*) as n
                  from public.booking_items bi
                  join public.bookings b on b.id = bi.booking_id
                 where b.salon_id = v_salon and b.customer_id = c.id and b.status = 'completed'
                   and bi.kind = 'service'
                 group by bi.name_snapshot
                 order by count(*) desc limit 5) f), '[]'::jsonb),
    'recent', coalesce((
        select jsonb_agg(jsonb_build_object('at', b.starts_at, 'status', b.status,
                                            'total_paise', b.total_paise,
                                            'services', (select string_agg(bi.name_snapshot, ', ')
                                                           from public.booking_items bi
                                                          where bi.booking_id = b.id),
                                            'staff', (select st.name from public.staff st
                                                       where st.id = b.staff_id))
                         order by b.starts_at desc)
          from (select * from public.bookings b0
                 where b0.salon_id = v_salon and b0.customer_id = c.id
                 order by b0.starts_at desc limit 10) b), '[]'::jsonb),
    'upcoming', (select jsonb_build_object('at', b.starts_at, 'status', b.status)
                   from public.bookings b
                  where b.salon_id = v_salon and b.customer_id = c.id
                    and b.status in ('pending', 'confirmed') and b.starts_at > now()
                  order by b.starts_at limit 1),
    'ratings', (select jsonb_build_object('count', count(*), 'avg', round(avg(r.stars), 1))
                  from public.visit_ratings r where r.salon_id = v_salon and r.customer_id = c.id),
    'reach', app.customer_reach(v_salon, c.id),
    'last_messaged_at', (select max(n.created_at) from public.customer_notes n
                          where n.salon_id = v_salon and n.customer_id = c.id and n.kind = 'whatsapp'),
    'notes', coalesce((
        select jsonb_agg(jsonb_build_object('id', n.id, 'kind', n.kind, 'body', n.body,
                                            'template', n.template, 'follow_up_on', n.follow_up_on,
                                            'done_at', n.done_at, 'created_at', n.created_at,
                                            'author', (select u.name from public.users u where u.id = n.author_id))
                         order by n.created_at desc)
          from (select * from public.customer_notes n0
                 where n0.salon_id = v_salon and n0.customer_id = c.id
                 order by n0.created_at desc limit 50) n), '[]'::jsonb));
end;
$$;

-- Ready-made groups to reach out to. Each row says whether a promotional
-- message is allowed, so the panel can offer only what consent permits.
create or replace function public.customer_segment(p_kind text, p_limit integer default 100)
returns table (
  id uuid, name text, phone text, last_visit_at timestamptz, visits integer, spent_paise bigint,
  wallet_paise bigint, birthday date, detail text, can_promote boolean, can_service boolean,
  last_messaged_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.assert_owner_or_manager('customer_segment');
  v_lim   integer := least(greatest(coalesce(p_limit, 100), 1), 500);
  v_today date := app.salon_day(v_salon, now());
begin
  if p_kind not in ('birthdays', 'vip', 'new', 'wallet', 'lapsed', 'follow_ups') then
    raise exception 'customer_segment: unknown group %', p_kind using errcode = '22023';
  end if;

  return query
  with base as (
    select c.id, c.name, c.phone, c.last_visit_at, c.birthday, c.created_at,
           (select count(*)::integer from public.visits v where v.customer_id = c.id) as visits,
           coalesce((select sum(v.final_amount_paise) from public.visits v
                      where v.customer_id = c.id
                        and v.completed_at > now() - interval '180 days'), 0)::bigint as spent,
           coalesce((select w.balance_paise from public.wallet_accounts w where w.customer_id = c.id), 0)
             as wallet,
           app.customer_reach(v_salon, c.id) as reach,
           (select max(n.created_at) from public.customer_notes n
             where n.salon_id = v_salon and n.customer_id = c.id and n.kind = 'whatsapp') as messaged,
           -- The next birthday, this year or next, as days from today.
           case when c.birthday is not null then
             (make_date(extract(year from v_today)::int
                        + case when (extract(month from c.birthday), extract(day from c.birthday))
                                    < (extract(month from v_today), extract(day from v_today))
                               then 1 else 0 end,
                        extract(month from c.birthday)::int,
                        least(extract(day from c.birthday)::int,
                              case when extract(month from c.birthday) = 2 then 28 else 31 end))
              - v_today)
           end as bday_in
      from public.customers c
     where c.salon_id = v_salon and c.status = 'active'
       and c.anonymised_at is null and c.deleted_at is null
  )
  select b.id, b.name, b.phone, b.last_visit_at, b.visits, b.spent, b.wallet, b.birthday,
         case p_kind
           when 'birthdays' then case when b.bday_in = 0 then 'Birthday today'
                                      else 'Birthday in ' || b.bday_in || ' days' end
           when 'vip' then 'Spent in the last 6 months'
           when 'new' then 'Joined ' || to_char(b.created_at, 'DD Mon')
           when 'wallet' then 'Unused wallet balance'
           when 'lapsed' then 'Not seen for ' || (v_today - app.salon_day(v_salon, b.last_visit_at)) || ' days'
           else (select 'Follow up: ' || left(n.body, 80) from public.customer_notes n
                  where n.salon_id = v_salon and n.customer_id = b.id and n.done_at is null
                    and n.follow_up_on is not null
                  order by n.follow_up_on limit 1)
         end,
         (b.reach ->> 'promotional')::boolean,
         (b.reach ->> 'service')::boolean or (b.reach ->> 'promotional')::boolean,
         b.messaged
    from base b
   where case p_kind
           when 'birthdays' then b.bday_in between 0 and 7
           when 'vip' then b.spent > 0
           when 'new' then b.created_at > now() - interval '30 days'
           when 'wallet' then b.wallet > 0 and (b.last_visit_at is null
                                                or b.last_visit_at < now() - interval '30 days')
           when 'lapsed' then b.last_visit_at is not null
                          and b.last_visit_at < now() - make_interval(days =>
                                coalesce((select s.win_back_days from public.salons s where s.id = v_salon), 60))
           else exists (select 1 from public.customer_notes n
                         where n.salon_id = v_salon and n.customer_id = b.id and n.done_at is null
                           and n.follow_up_on is not null and n.follow_up_on <= v_today + 1)
         end
   order by case p_kind
              when 'birthdays' then b.bday_in::bigint
              when 'vip' then -b.spent
              when 'wallet' then -b.wallet
              when 'new' then -extract(epoch from b.created_at)::bigint
              else extract(epoch from coalesce(b.last_visit_at, b.created_at))::bigint
            end
   limit v_lim;
end;
$$;

-- ===========================================================================
-- 7. Message templates: the blueprint's words, Zomato-style, and the owner's own
-- ===========================================================================
--
-- The defaults follow the message templates of the salon blueprint (service-due
-- reminder, wallet receipt, booking confirmation, referral success): short,
-- useful, permission-based - now with the values they name (the service, the
-- last visit, the stylist, the balance) and an emoji up front, the way a food
-- app's notifications read.
--
-- An OWNER may now write their salon's own version of any customer message
-- (message_templates already let a salon row override Crayora's default,
-- 0010). The rules a default keeps, theirs keeps too: {{salon}} in every
-- message, never the product's name (the white-label trigger, 0064), only the
-- placeholders that message is given, and no links - a push that opens a URL
-- is how a stolen owner login would phish a salon's customers.

-- 7a. The renderer, given more to say. Values are read at SEND time, never
-- stored in the params: an erased customer leaves no name, no balance in the
-- notification log (0108's rule).
create or replace function app.render_template(
  p_salon_id     uuid,
  p_template_key text,
  p_locale       text,
  p_channel      public.message_channel,
  p_params       jsonb default '{}'::jsonb
)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_body     text;
  v_salon    text;
  v_tz       text;
  v_params   jsonb;
  v_key      text;
  v_val      text;
  v_name     text;
  v_cust     uuid;
  v_booking  uuid;
  v_starts   timestamptz;
  v_n        bigint;
  v_lang     text := case when p_locale in ('hi', 'hi_Latn') then p_locale else 'en' end;
begin
  select t.body into v_body
    from public.message_templates t
   where t.template_key = p_template_key
     and (t.channel = p_channel or (p_channel = 'sms' and t.channel = 'push'))
     and t.locale in (p_locale, 'en')
     and (t.salon_id = p_salon_id or t.salon_id is null)
   order by (t.channel = p_channel) desc, (t.salon_id is not null) desc, (t.locale = p_locale) desc
   limit 1;

  if v_body is null then
    return null;
  end if;

  select s.display_name, coalesce(s.timezone, 'Asia/Kolkata') into v_salon, v_tz
    from public.salons s where s.id = p_salon_id;
  v_body := replace(v_body, '{{salon}}', coalesce(v_salon, ''));

  v_params := case when jsonb_typeof(p_params) = 'object' then p_params else '{}'::jsonb end;
  v_params := jsonb_strip_nulls(v_params);

  if coalesce(v_params ->> 'customer_id', '') ~ '^[0-9a-f-]{36}$' then
    select c.id into v_cust from public.customers c
     where c.id = (v_params ->> 'customer_id')::uuid and c.salon_id = p_salon_id
       and c.anonymised_at is null;
  end if;
  if coalesce(v_params ->> 'booking_id', '') ~ '^[0-9a-f-]{36}$' then
    select b.id, b.starts_at into v_booking, v_starts from public.bookings b
     where b.id = (v_params ->> 'booking_id')::uuid and b.salon_id = p_salon_id;
  end if;
  if v_params ? 'starts_at' then
    v_starts := (v_params ->> 'starts_at')::timestamptz;
  end if;

  -- Derived values (0108, 0131): the callers pass data, the template asks for words.
  if strpos(v_body, '{{when}}') > 0 and v_starts is not null and not v_params ? 'when' then
    v_params := v_params || jsonb_build_object('when',
      to_char(v_starts at time zone v_tz, 'Dy FMDD Mon, FMHH12:MI AM'));
  end if;
  if strpos(v_body, '{{date}}') > 0 and v_starts is not null and not v_params ? 'date' then
    v_params := v_params || jsonb_build_object('date', to_char(v_starts at time zone v_tz, 'Dy FMDD Mon'));
  end if;
  if strpos(v_body, '{{time}}') > 0 and v_starts is not null and not v_params ? 'time' then
    v_params := v_params || jsonb_build_object('time', to_char(v_starts at time zone v_tz, 'FMHH12:MI AM'));
  end if;
  if strpos(v_body, '{{amount}}') > 0 and not v_params ? 'amount' then
    if v_params ? 'amount_paise' then
      v_params := v_params || jsonb_build_object('amount', app.format_rupees((v_params ->> 'amount_paise')::bigint));
    elsif v_params ? 'total_paise' then
      v_params := v_params || jsonb_build_object('amount', app.format_rupees((v_params ->> 'total_paise')::bigint));
    elsif coalesce(v_params ->> 'visit_id', '') ~ '^[0-9a-f-]{36}$' then
      select v.final_amount_paise into v_n from public.visits v
       where v.id = (v_params ->> 'visit_id')::uuid and v.salon_id = p_salon_id;
      if v_n is not null then
        v_params := v_params || jsonb_build_object('amount', app.format_rupees(v_n));
      end if;
    end if;
  end if;
  if strpos(v_body, '{{total}}') > 0 and not v_params ? 'total' then
    v_n := coalesce((v_params ->> 'total_paise')::bigint,
                    (select b.total_paise from public.bookings b where b.id = v_booking));
    if v_n is not null then
      v_params := v_params || jsonb_build_object('total', app.format_rupees(v_n));
    end if;
  end if;
  if strpos(v_body, '{{reward}}') > 0 and v_params ? 'amount_paise' and not v_params ? 'reward' then
    v_params := v_params || jsonb_build_object('reward', app.format_rupees((v_params ->> 'amount_paise')::bigint));
  end if;
  if strpos(v_body, '{{service}}') > 0 and coalesce(v_params ->> 'service', '') = '' then
    v_params := v_params || jsonb_build_object('service', coalesce(
      (select string_agg(bi.name_snapshot, ' + ' order by bi.created_at) from public.booking_items bi
        where bi.booking_id = v_booking and bi.kind = 'service'),
      (select bi.name_snapshot from public.booking_items bi
         join public.bookings b on b.id = bi.booking_id
        where b.customer_id = v_cust and b.salon_id = p_salon_id and b.status = 'completed'
          and bi.kind = 'service'
        order by b.starts_at desc limit 1),
      case v_lang when 'hi' then 'सर्विस' when 'hi_Latn' then 'service' else 'visit' end));
  end if;
  if strpos(v_body, '{{staff}}') > 0 and not v_params ? 'staff' then
    v_params := v_params || jsonb_build_object('staff', coalesce(
      (select st.name from public.staff st join public.bookings b on b.staff_id = st.id where b.id = v_booking),
      case v_lang when 'hi' then 'हमारी टीम' when 'hi_Latn' then 'hamari team' else 'our team' end));
  end if;
  if strpos(v_body, '{{balance}}') > 0 and not v_params ? 'balance' and v_cust is not null then
    v_params := v_params || jsonb_build_object('balance', app.format_rupees(
      coalesce((select w.balance_paise from public.wallet_accounts w where w.customer_id = v_cust), 0)));
  end if;
  if (strpos(v_body, '{{bonus}}') > 0 or strpos(v_body, '{{bonus_note}}') > 0)
     and coalesce(v_params ->> 'payment_id', '') ~ '^[0-9a-f-]{36}$' then
    select coalesce(sum(wt.amount_paise), 0) into v_n from public.wallet_transactions wt
     where wt.payment_id = (v_params ->> 'payment_id')::uuid and wt.kind = 'credit_bonus';
    if v_n > 0 then
      v_params := v_params || jsonb_build_object('bonus', app.format_rupees(v_n),
        'bonus_note', case v_lang when 'hi' then ' + 🎁 ' || app.format_rupees(v_n) || ' बोनस'
                                  else ' + 🎁 ' || app.format_rupees(v_n) || ' bonus' end);
    end if;
  end if;
  if strpos(v_body, '{{last_visit}}') > 0 and not v_params ? 'last_visit' and v_cust is not null then
    v_params := v_params || jsonb_build_object('last_visit',
      (select to_char(c.last_visit_at at time zone v_tz, 'FMDD Mon') from public.customers c where c.id = v_cust));
  end if;
  if strpos(v_body, '{{gift}}') > 0 and coalesce(v_params ->> 'gift', '') = '' then
    v_params := v_params || jsonb_build_object('gift',
      case v_lang when 'hi' then 'एक ख़ास तोहफ़ा' when 'hi_Latn' then 'ek khaas tohfa' else 'a special treat' end);
  end if;
  -- The customer's name is read NOW, never stored in the params: an erased
  -- customer leaves no name in the notification log (0108).
  if (strpos(v_body, '{{customer}}') > 0 or strpos(v_body, '{{name}}') > 0) and v_cust is not null then
    select coalesce(nullif(btrim(c.name), ''), '****' || right(coalesce(c.phone, ''), 4))
      into v_name
      from public.customers c
     where c.id = v_cust;
    if not v_params ? 'customer' then
      v_params := v_params || jsonb_build_object('customer', coalesce(v_name, ''));
    end if;
    if not v_params ? 'name' then
      v_params := v_params || jsonb_build_object('name', coalesce(split_part(btrim(v_name), ' ', 1), ''));
    end if;
  end if;
  if strpos(v_body, '{{name}}') > 0 and not v_params ? 'name' then
    v_params := v_params || jsonb_build_object('name',
      case v_lang when 'hi' then 'जी' when 'hi_Latn' then 'ji' else 'there' end);
  end if;

  for v_key, v_val in select key, value #>> '{}' from jsonb_each(v_params)
  loop
    v_body := replace(v_body, '{{' || v_key || '}}', coalesce(v_val, ''));
  end loop;

  -- Anything still in braces had no value: drop it rather than show it.
  v_body := regexp_replace(v_body, '\{\{[a-z_]+\}\}', '', 'g');
  return btrim(regexp_replace(v_body, '\s{2,}', ' ', 'g'));
end;
$$;

-- 7b. The customer the message is for, handed to the renderer, so {{name}},
-- {{balance}} and {{last_visit}} can be read at send time.
do $patch$
declare
  v_def text := pg_get_functiondef('app.claim_notification_batch(uuid,integer)'::regprocedure);
  v_new text;
begin
  v_new := replace(v_def,
    $old$app.render_template(n.salon_id, n.template_key, n.locale, c.channel, n.params)$old$,
    $new$app.render_template(n.salon_id, n.template_key, n.locale, c.channel,
             jsonb_strip_nulls(jsonb_build_object('customer_id', n.customer_id))
             || coalesce(n.params, '{}'::jsonb))$new$);
  if v_new = v_def then
    raise exception '0131: claim_notification_batch moved - the customer was not passed to the renderer';
  end if;
  execute v_new;
end;
$patch$;

-- 7c. The defaults.
create or replace function app.set_default_template(p_key text, p_locale text, p_body text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.message_templates (salon_id, template_key, locale, channel, body)
  values (null, p_key, p_locale, 'push', p_body)
  on conflict (template_key, locale, channel) where salon_id is null
  do update set body = excluded.body, updated_at = now()
$$;

select app.set_default_template(k, l, b) from (values
  -- Blueprint: service-due reminder
  ('service_due', 'en', '✂️ {{name}}, time for a fresh look! Your last {{service}} at {{salon}} was on {{last_visit}}. Book your next slot in a tap 💇'),
  ('service_due', 'hi_Latn', '✂️ {{name}}, baal set karwa lijiye! {{salon}} mein aapki pichhli {{service}} {{last_visit}} ko hui thi. Agla slot ek tap mein book karein 💇'),
  ('service_due', 'hi', '✂️ {{name}}, नए लुक का समय! {{salon}} में आपकी पिछली {{service}} {{last_visit}} को हुई थी। अगला स्लॉट एक टैप में बुक करें 💇'),
  -- Blueprint: wallet receipt
  ('wallet_receipt', 'en', '💰 {{amount}} received{{bonus_note}}! Your {{salon}} wallet now has {{balance}} ✨'),
  ('wallet_receipt', 'hi_Latn', '💰 {{amount}} mil gaye{{bonus_note}}! Aapke {{salon}} wallet mein ab {{balance}} hai ✨'),
  ('wallet_receipt', 'hi', '💰 {{amount}} मिल गए{{bonus_note}}! आपके {{salon}} वॉलेट में अब {{balance}} हैं ✨'),
  -- Blueprint: booking confirmation
  ('booking_confirmed', 'en', '✅ You''re booked, {{name}}! {{service}} at {{salon}} on {{date}} at {{time}} with {{staff}}. Total: {{total}} 🗓️'),
  ('booking_confirmed', 'hi_Latn', '✅ Booking pakki, {{name}}! {{salon}} mein {{service}}: {{date}}, {{time}} baje, {{staff}} ke saath. Total: {{total}} 🗓️'),
  ('booking_confirmed', 'hi', '✅ बुकिंग पक्की, {{name}}! {{salon}} में {{service}}: {{date}}, {{time}} बजे, {{staff}} के साथ। कुल: {{total}} 🗓️'),
  -- Blueprint: referral success
  ('referral_rewarded', 'en', '🎉 Your friend just finished their first visit at {{salon}}! {{reward}} credit is yours. New balance: {{balance}} 💸'),
  ('referral_rewarded', 'hi_Latn', '🎉 Aapke dost ki {{salon}} mein pehli visit poori hui! {{reward}} credit aapka. Naya balance: {{balance}} 💸'),
  ('referral_rewarded', 'hi', '🎉 आपके दोस्त की {{salon}} में पहली विज़िट पूरी हुई! {{reward}} क्रेडिट आपका। नया बैलेंस: {{balance}} 💸'),
  -- The rest, in the same voice
  ('birthday_offer', 'en', '🎂 Happy birthday, {{name}}! 🎉 {{salon}} has {{gift}} waiting for you this month 🎁'),
  ('birthday_offer', 'hi_Latn', '🎂 Janamdin mubarak, {{name}}! 🎉 Is mahine {{salon}} mein aapke liye {{gift}} rakha hai 🎁'),
  ('birthday_offer', 'hi', '🎂 जन्मदिन मुबारक, {{name}}! 🎉 इस महीने {{salon}} में आपके लिए {{gift}} रखा है 🎁'),
  ('win_back', 'en', '💜 We miss you, {{name}}! Come back to {{salon}}: {{gift}} on your next visit. Book in the app ✨'),
  ('win_back', 'hi_Latn', '💜 {{name}}, humein aapki yaad aa rahi hai! {{salon}} mein agli visit par {{gift}}. App mein book karein ✨'),
  ('win_back', 'hi', '💜 {{name}}, हमें आपकी याद आ रही है! {{salon}} में अगली विज़िट पर {{gift}}। ऐप में बुक करें ✨'),
  ('rate_visit', 'en', '⭐ How was your visit to {{salon}}, {{name}}? Tap to rate, it takes 2 seconds 🙏'),
  ('rate_visit', 'hi_Latn', '⭐ {{name}}, {{salon}} mein aapki visit kaisi rahi? Rating dene ke liye tap karein, bas 2 second 🙏'),
  ('rate_visit', 'hi', '⭐ {{name}}, {{salon}} में आपकी विज़िट कैसी रही? रेटिंग देने के लिए टैप करें, बस 2 सेकंड 🙏'),
  ('visit_completed', 'en', '🧾 All done at {{salon}}, looking great {{name}} ✨ Your bill of {{amount}} is ready: pay in the app or at the counter.'),
  ('visit_completed', 'hi_Latn', '🧾 {{salon}} mein service poori hui, {{name}} ✨ Aapka {{amount}} ka bill taiyaar hai: app se ya counter par payment karein.'),
  ('visit_completed', 'hi', '🧾 {{salon}} में सर्विस पूरी हुई, {{name}} ✨ आपका {{amount}} का बिल तैयार है: ऐप से या काउंटर पर भुगतान करें।'),
  -- WhatsApp messages the owner sends from the panel (never pushed)
  ('wa_thank_you', 'en', '🙏 Thank you for visiting {{salon}}, {{name}}! Hope you loved your {{service}} ✨ See you again soon 💇'),
  ('wa_thank_you', 'hi_Latn', '🙏 {{salon}} aane ke liye shukriya, {{name}}! Umeed hai aapko {{service}} pasand aayi ✨ Phir milte hain 💇'),
  ('wa_thank_you', 'hi', '🙏 {{salon}} आने के लिए शुक्रिया, {{name}}! उम्मीद है आपको {{service}} पसंद आई ✨ फिर मिलते हैं 💇'),
  ('wa_wallet_balance', 'en', '👛 Hi {{name}}, you have {{balance}} waiting in your {{salon}} wallet. Use it on your next visit, book in the app 💇'),
  ('wa_wallet_balance', 'hi_Latn', '👛 {{name}}, aapke {{salon}} wallet mein {{balance}} rakhe hain. Agli visit par use karein, app mein book karein 💇'),
  ('wa_wallet_balance', 'hi', '👛 {{name}}, आपके {{salon}} वॉलेट में {{balance}} रखे हैं। अगली विज़िट पर इस्तेमाल करें, ऐप में बुक करें 💇'),
  ('wa_booking_reminder', 'en', '⏰ Hi {{name}}, a reminder from {{salon}}: your {{service}} is on {{date}} at {{time}}. See you soon ✨'),
  ('wa_booking_reminder', 'hi_Latn', '⏰ {{name}}, {{salon}} se yaad dilaana: aapki {{service}} {{date}} ko {{time}} baje hai. Jaldi milte hain ✨'),
  ('wa_booking_reminder', 'hi', '⏰ {{name}}, {{salon}} की ओर से याद दिलाना: आपकी {{service}} {{date}} को {{time}} बजे है। जल्दी मिलते हैं ✨')
) as t(k, l, b);

-- The staff's pushes keep their words and gain a marker you can read at a glance.
update public.message_templates
   set body = e.emoji || ' ' || body, updated_at = now()
  from (values ('staff_new_booking', '📅'), ('staff_booking_cancelled', '❌'),
               ('staff_bill_paid', '💸'), ('staff_counter_payment', '🧾'),
               ('staff_daily_summary', '📊'), ('staff_low_rating', '⚠️'),
               ('staff_billing_grace_started', '⚠️'), ('staff_billing_suspended', '⛔'),
               ('staff_billing_retention_60', '⚠️'), ('staff_billing_retention_80', '🚨'),
               ('staff_billing_purge_due', '🚨')) as e(k, emoji)
 where message_templates.salon_id is null and message_templates.channel = 'push'
   and message_templates.template_key = e.k
   and message_templates.body not like e.emoji || '%';

-- 7d. What an owner may edit, and with which placeholders.
create or replace function app.template_catalogue()
returns table (template_key text, label text, promotional boolean, placeholders text[], whatsapp_only boolean)
language sql
immutable
set search_path = ''
as $$
  values
    ('service_due', 'Service due reminder', true, array['salon','name','customer','service','last_visit'], false),
    ('booking_confirmed', 'Booking confirmation', false, array['salon','name','customer','service','date','time','when','staff','total'], false),
    ('wallet_receipt', 'Wallet top-up receipt', false, array['salon','name','customer','amount','bonus','bonus_note','balance'], false),
    ('referral_rewarded', 'Referral reward', false, array['salon','name','customer','reward','balance'], false),
    ('birthday_offer', 'Birthday wish', true, array['salon','name','customer','gift'], false),
    ('win_back', 'We miss you', true, array['salon','name','customer','gift','last_visit'], false),
    ('rate_visit', 'Rate your visit', false, array['salon','name','customer'], false),
    ('visit_completed', 'Bill ready', false, array['salon','name','customer','amount'], false),
    ('wa_thank_you', 'Thank you (WhatsApp)', false, array['salon','name','customer','service'], true),
    ('wa_wallet_balance', 'Wallet balance (WhatsApp)', true, array['salon','name','customer','balance'], true),
    ('wa_booking_reminder', 'Appointment reminder (WhatsApp)', false, array['salon','name','customer','service','date','time','staff'], true)
$$;

create or replace function public.list_message_templates()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.assert_owner_or_manager('list_message_templates');
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'key', c.template_key, 'label', c.label, 'promotional', c.promotional,
             'placeholders', to_jsonb(c.placeholders), 'whatsapp_only', c.whatsapp_only,
             'locales', (select jsonb_object_agg(l, jsonb_build_object(
                            'default', (select t.body from public.message_templates t
                                         where t.salon_id is null and t.channel = 'push'
                                           and t.template_key = c.template_key and t.locale = l),
                            'custom', (select t.body from public.message_templates t
                                        where t.salon_id = v_salon and t.channel = 'push'
                                          and t.template_key = c.template_key and t.locale = l)))
                           from unnest(array['en', 'hi', 'hi_Latn']) l))
           order by c.whatsapp_only, c.label)
      from app.template_catalogue() c), '[]'::jsonb);
end;
$$;

-- The owner's own words for one message in one language. An empty body puts
-- the default back.
create or replace function public.set_message_template(p_key text, p_locale text, p_body text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.current_salon_id();
  v_cat   record;
  v_body  text := nullif(btrim(coalesce(p_body, '')), '');
  v_bad   text;
  v_old   text;
begin
  if v_salon is null or app.current_app_role() is distinct from 'owner' then
    raise exception 'set_message_template: only the salon''s owner edits its messages' using errcode = '42501';
  end if;
  select * into v_cat from app.template_catalogue() c where c.template_key = p_key;
  if v_cat.template_key is null then
    return jsonb_build_object('ok', false, 'reason', 'unknown_message');
  end if;
  if p_locale not in ('en', 'hi', 'hi_Latn') then
    return jsonb_build_object('ok', false, 'reason', 'bad_language');
  end if;
  if not app.salon_writable(v_salon) then
    return jsonb_build_object('ok', false, 'reason', 'salon_unavailable');
  end if;

  select t.body into v_old from public.message_templates t
   where t.salon_id = v_salon and t.template_key = p_key and t.locale = p_locale and t.channel = 'push';

  if v_body is null then
    delete from public.message_templates
     where salon_id = v_salon and template_key = p_key and locale = p_locale and channel = 'push';
  else
    if length(v_body) > 320 then
      return jsonb_build_object('ok', false, 'reason', 'too_long');
    end if;
    if strpos(v_body, '{{salon}}') = 0 then
      return jsonb_build_object('ok', false, 'reason', 'needs_salon');
    end if;
    if v_body ~* '(https?://|www\.|\.(com|in|net|org|app|link|ly)\M)' then
      return jsonb_build_object('ok', false, 'reason', 'no_links');
    end if;
    if v_body ~* '(cray[ -]?salon|crayora)' then
      return jsonb_build_object('ok', false, 'reason', 'no_product_name');
    end if;
    select string_agg(distinct m[1], ', ') into v_bad
      from regexp_matches(v_body, '\{\{([^}]*)\}\}', 'g') m
     where not (m[1] = any(v_cat.placeholders));
    if v_bad is not null then
      return jsonb_build_object('ok', false, 'reason', 'unknown_placeholder', 'placeholders', v_bad);
    end if;
    insert into public.message_templates (salon_id, template_key, locale, channel, body)
    values (v_salon, p_key, p_locale, 'push', v_body)
    on conflict (salon_id, template_key, locale, channel) where salon_id is not null
    do update set body = excluded.body, updated_at = now();
  end if;

  insert into public.audit_log
    (salon_id, actor_user_id, actor_kind, action, entity, entity_id, reason, before_state, after_state)
  values
    (v_salon, auth.uid(), 'owner', 'message_template.set', 'message_templates', p_key || ':' || p_locale,
     null, jsonb_build_object('body', v_old), jsonb_build_object('body', v_body));

  return jsonb_build_object('ok', true, 'reset', v_body is null);
end;
$$;

-- A message for one customer, filled in, for the owner to send on WhatsApp.
-- Says whether consent allows it; the panel offers only what it does.
create or replace function public.customer_message(p_customer uuid, p_key text, p_locale text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_salon   uuid := app.assert_owner_or_manager('customer_message');
  v_cat     record;
  c         public.customers%rowtype;
  v_reach   jsonb;
  v_booking uuid;
  v_gift    text;
  v_locale  text;
begin
  select * into v_cat from app.template_catalogue() t where t.template_key = p_key;
  if v_cat.template_key is null then
    return jsonb_build_object('ok', false, 'reason', 'unknown_message');
  end if;
  select * into c from public.customers
   where id = p_customer and salon_id = v_salon and anonymised_at is null and deleted_at is null;
  if c.id is null then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  v_reach := app.customer_reach(v_salon, c.id);
  v_locale := coalesce(nullif(p_locale, ''), c.language, 'en');

  select b.id into v_booking from public.bookings b
   where b.salon_id = v_salon and b.customer_id = c.id
     and b.status in ('pending', 'confirmed') and b.starts_at > now()
   order by b.starts_at limit 1;
  select case p_key when 'birthday_offer' then s.birthday_offer when 'win_back' then s.win_back_offer end
    into v_gift from public.salons s where s.id = v_salon;

  return jsonb_build_object(
    'ok', true,
    'phone', c.phone,
    'promotional', v_cat.promotional,
    'allowed', case when v_cat.promotional then (v_reach ->> 'promotional')::boolean
                    else (v_reach ->> 'service')::boolean or (v_reach ->> 'promotional')::boolean end,
    'text', app.render_template(v_salon, p_key, v_locale, 'push',
              jsonb_strip_nulls(jsonb_build_object('customer_id', c.id, 'booking_id', v_booking,
                                                   'gift', v_gift))));
end;
$$;

-- ===========================================================================
-- Grants
-- ===========================================================================

do $$
declare
  f text;
begin
  -- The Edge Functions' (service_role only), like every signup_* function.
  foreach f in array array[
    'public.signup_bank_save(uuid, bytea, text, text, text, text, text, text)',
    'public.signup_bank_status(uuid, bytea)',
    'public.bank_validation_begin(uuid)',
    'public.bank_validation_started(uuid, text, text, text)',
    'public.bank_validation_unavailable(uuid, text)',
    'public.bank_validation_result(text, text, text, text, integer, text, text)',
    'public.crayora_rzp_record(text, jsonb)',
    'public.crayora_rzp_outcome(bigint, text)',
    'public.crayora_rzp_notify(bigint)',
    'public.crayora_link_paid(text, text, bigint)',
    'public.crayora_link_status(text, text)'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;

  -- The owner panel and the app (owners and managers; each checks the role).
  foreach f in array array[
    'public.add_customer_note(uuid, text, date)',
    'public.close_customer_follow_up(uuid)',
    'public.log_customer_message(uuid, text, boolean)',
    'public.customer_360(uuid)',
    'public.customer_segment(text, integer)',
    'public.list_message_templates()',
    'public.set_message_template(text, text, text)',
    'public.customer_message(uuid, text, text)'
  ] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;

  -- Internal helpers: nobody calls these directly.
  foreach f in array array[
    'app.mail_salon(text, text, jsonb, uuid, text)',
    'app.salon_owner_email(uuid)',
    'app.salon_mail_params(uuid)',
    'app.mail_owner(text, jsonb, uuid, text)',
    'app.mail_admins_salon(text, jsonb, uuid, text)',
    'app.mail_staff(text, jsonb, uuid, text)',
    'app.login_mail()',
    'app.billing_notice_mail()',
    'app.billing_due_reminders()',
    'app.bank_public(public.salon_bank_accounts)',
    'app.bank_reset_on_change()',
    'app.bank_follow_salon()',
    'app.bank_for_application(uuid)',
    'app.bank_mail(public.salon_bank_accounts, jsonb)',
    'app.subscription_link_paid(text, text, bigint)',
    'app.customer_notes_erase()',
    'app.customer_reach(uuid, uuid)',
    'app.set_default_template(text, text, text)',
    'app.template_catalogue()'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
  end loop;
end;
$$;

-- These two are called from inside the owner's definer functions only, but
-- they run as the caller's role in a policy-free context; keep them callable
-- by authenticated (they reveal nothing beyond the caller's own salon id).
revoke all on function app.assert_owner_or_manager(text) from public, anon;
revoke all on function app.current_user_row_id() from public, anon;

select app_admin.close_privileges();
