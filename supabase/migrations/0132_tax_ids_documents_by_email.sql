-- 0132: the salon's tax identity, documents by email, and Crayora's invoices
-- (7 Dec 2026)
--
-- 1. A registered business gives its PAN, TAN and Udyam (MSME) number with its
--    GSTIN, in the application form - all optional: an unregistered salon
--    leaves them empty and is asked nothing more. Checked by format here and in
--    the form; copied onto the salon when it is created.
-- 2. A customer may add an email. When they do, their documents reach it: the
--    SERVICE document for every paid visit (a GST tax invoice when the salon
--    is GST-registered, a bill of supply when it is not - 0094), and the
--    RECEIPT for every wallet top-up. A top-up stays a receipt, never a tax
--    invoice: salon credit is a voucher, and the top-up is not the taxable
--    event (0094, gated by the documents test). Sent in the SALON's name.
-- 3. Crayora invoices the salon for every subscription payment - the first
--    month at signup, and every renewal - from its own numbered series, with
--    GST when Crayora's GSTIN is set (super admin, in the console).

-- ===========================================================================
-- 1. PAN, TAN, Udyam
-- ===========================================================================

alter table public.salons
  add column pan_number   text check (pan_number is null or pan_number ~ '^[A-Z]{5}[0-9]{4}[A-Z]$'),
  add column tan_number   text check (tan_number is null or tan_number ~ '^[A-Z]{4}[0-9]{5}[A-Z]$'),
  add column udyam_number text check (udyam_number is null or udyam_number ~ '^UDYAM-[A-Z]{2}-[0-9]{2}-[0-9]{7}$');

comment on column public.salons.pan_number is 'The business''s PAN, if registered (0132). Optional.';
comment on column public.salons.tan_number is 'TAN, for a business that deducts tax at source (0132). Optional.';
comment on column public.salons.udyam_number is 'Udyam (MSME) registration number, UDYAM-XX-00-0000000 (0132). Optional.';

-- The application's answers, copied when the salon is created - only the ones
-- that are well formed, so a typo can never stop a paid salon being created.
create or replace function app.application_tax_ids_follow()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pan   text := upper(btrim(coalesce(new.data #>> '{salon,pan_number}', '')));
  v_tan   text := upper(btrim(coalesce(new.data #>> '{salon,tan_number}', '')));
  v_udyam text := upper(btrim(coalesce(new.data #>> '{salon,udyam_number}', '')));
begin
  if new.provisioned_salon_id is not null and old.provisioned_salon_id is null then
    update public.salons
       set pan_number   = case when v_pan ~ '^[A-Z]{5}[0-9]{4}[A-Z]$' then v_pan end,
           tan_number   = case when v_tan ~ '^[A-Z]{4}[0-9]{5}[A-Z]$' then v_tan end,
           udyam_number = case when v_udyam ~ '^UDYAM-[A-Z]{2}-[0-9]{2}-[0-9]{7}$' then v_udyam end
     where id = new.provisioned_salon_id;
  end if;
  return null;
end;
$$;

create trigger salon_applications_tax_ids_follow
  after update of provisioned_salon_id on public.salon_applications
  for each row execute function app.application_tax_ids_follow();

create or replace function app_admin.set_salon_tax_ids(
  p_actor_admin_id uuid,
  p_salon_id       uuid,
  p_pan            text,
  p_tan            text,
  p_udyam          text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_before jsonb;
  v_pan    text := nullif(upper(btrim(coalesce(p_pan, ''))), '');
  v_tan    text := nullif(upper(btrim(coalesce(p_tan, ''))), '');
  v_udyam  text := nullif(upper(btrim(coalesce(p_udyam, ''))), '');
begin
  perform app_admin.assert_admin(p_actor_admin_id);
  if v_pan is not null and v_pan !~ '^[A-Z]{5}[0-9]{4}[A-Z]$' then
    raise exception 'app_admin: a PAN is five letters, four digits, a letter (ABCDE1234F)';
  end if;
  if v_tan is not null and v_tan !~ '^[A-Z]{4}[0-9]{5}[A-Z]$' then
    raise exception 'app_admin: a TAN is four letters, five digits, a letter (ABCD12345E)';
  end if;
  if v_udyam is not null and v_udyam !~ '^UDYAM-[A-Z]{2}-[0-9]{2}-[0-9]{7}$' then
    raise exception 'app_admin: an Udyam number reads UDYAM-XX-00-0000000';
  end if;
  select jsonb_build_object('pan', pan_number, 'tan', tan_number, 'udyam', udyam_number)
    into v_before from public.salons where id = p_salon_id;
  update public.salons set pan_number = v_pan, tan_number = v_tan, udyam_number = v_udyam
   where id = p_salon_id;
  perform app_admin.audit(p_salon_id, p_actor_admin_id, 'salon.tax_ids_set', 'salons',
                          p_salon_id::text, null, v_before,
                          jsonb_build_object('pan', v_pan, 'tan', v_tan, 'udyam', v_udyam));
end;
$$;

-- ===========================================================================
-- 2. A customer's email, and their documents by it
-- ===========================================================================

alter table public.platform_emails drop constraint platform_emails_kind_check;
alter table public.platform_emails
  add constraint platform_emails_kind_check check (kind ~ '^(admin|owner|staff|customer)_[a-z_]+$');

alter table public.customers
  add column email text
  check (email is null or (length(email) <= 254 and email ~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$'));

comment on column public.customers.email is
  'Optional (0132). Where the customer''s receipts and invoices are emailed, in the salon''s name. Erased with their identity.';

-- The customer, from the app.
create or replace function public.set_my_email(p_email text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_customer uuid := app.current_customer_id();
  v_email    text := nullif(lower(btrim(coalesce(p_email, ''))), '');
begin
  if v_customer is null then
    raise exception 'set_my_email: customers only' using errcode = '42501';
  end if;
  if v_email is not null and (length(v_email) > 254
       or v_email !~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$') then
    return jsonb_build_object('ok', false, 'reason', 'bad_email');
  end if;
  update public.customers set email = v_email, updated_at = now() where id = v_customer;
  return jsonb_build_object('ok', true);
end;
$$;

-- The owner or a manager, at the counter, when the customer asks for it.
create or replace function public.set_customer_email(p_customer uuid, p_email text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_salon uuid := app.assert_owner_or_manager('set_customer_email');
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
begin
  if v_email is not null and (length(v_email) > 254
       or v_email !~* '^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$') then
    return jsonb_build_object('ok', false, 'reason', 'bad_email');
  end if;
  update public.customers set email = v_email, updated_at = now()
   where id = p_customer and salon_id = v_salon and anonymised_at is null;
  if not found then
    return jsonb_build_object('ok', false, 'reason', 'not_found');
  end if;
  return jsonb_build_object('ok', true);
end;
$$;

-- Erasure: the address goes with the identity, and so do the copies of it in
-- the outbox.
create or replace function app.customer_email_erase()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.email is not null then
    delete from public.platform_emails
     where kind like 'customer\_%' and salon_id = old.salon_id and to_email = lower(old.email);
  end if;
  new.email := null;
  return new;
end;
$$;

create trigger customers_email_erase
  before update of anonymised_at on public.customers
  for each row when (old.anonymised_at is null and new.anonymised_at is not null)
  execute function app.customer_email_erase();

-- Everything the document's header needs about the salon that issued it.
create or replace function app.salon_document_params(p_salon uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'salon_id', s.id, 'salon_name', s.display_name, 'legal_name', s.legal_name,
    'address', s.address, 'phone', s.phone, 'salon_email', s.email,
    'gstin', s.gst_number, 'pan', s.pan_number,
    'logo_url', (select b.tokens #>> '{logo,url}' from public.salon_branding b where b.salon_id = s.id))
    from public.salons s where s.id = p_salon
$$;

-- No name is put in the email's params: the documents carry none (0094), and
-- the outbox must not become the place a name survives erasure.
create or replace function app.receipt_mail()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text;
begin
  select c.email into v_email from public.customers c
   where c.id = new.customer_id and c.anonymised_at is null;
  if v_email is null then
    return null;
  end if;
  perform app.mail_salon('customer_receipt', v_email,
    app.salon_document_params(new.salon_id)
      || jsonb_build_object('number', new.number, 'paid_paise', new.paid_paise,
                            'bonus_paise', new.bonus_paise, 'issued_at', new.issued_at,
                            'balance_paise', (select w.balance_paise from public.wallet_accounts w
                                               where w.customer_id = new.customer_id)),
    new.salon_id, 'receipt:' || new.id::text);
  return null;
end;
$$;

create or replace function app.invoice_mail()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text;
begin
  select c.email into v_email from public.customers c
   where c.id = new.customer_id and c.anonymised_at is null;
  if v_email is null then
    return null;
  end if;
  perform app.mail_salon('customer_invoice', v_email,
    app.salon_document_params(new.salon_id)
      || jsonb_build_object('number', new.number, 'kind', new.kind, 'lines', new.lines,
                            'total_paise', new.total_paise, 'taxable_paise', new.taxable_paise,
                            'cgst_paise', new.cgst_paise, 'sgst_paise', new.sgst_paise,
                            'gst_rate_bp', new.gst_rate_bp, 'gstin', new.gstin, 'sac', new.sac,
                            'wallet_paid_paise', new.wallet_paid_paise, 'bonus_paise', new.bonus_paise,
                            'other_paise', new.other_paise, 'issued_at', new.issued_at),
    new.salon_id, 'invoice:' || new.id::text);
  return null;
end;
$$;

create trigger receipts_mail after insert on public.receipts
  for each row execute function app.receipt_mail();
create trigger invoices_mail after insert on public.invoices
  for each row execute function app.invoice_mail();

-- ===========================================================================
-- 3. Crayora's invoices to its salons
-- ===========================================================================

-- Crayora's own particulars, for its invoices. Set by a super admin in the
-- console. A platform table: no salon, no policies.
create table public.platform_settings (
  key         text primary key check (key in (
                'crayora_legal_name', 'crayora_address', 'crayora_state', 'crayora_state_code',
                'crayora_gstin', 'crayora_pan', 'crayora_email', 'crayora_phone',
                'crayora_gst_rate_bp', 'crayora_sac')),
  value       text check (value is null or length(value) <= 500),
  updated_by  uuid references public.platform_admins(id),
  updated_at  timestamptz not null default now()
);

alter table public.platform_settings enable row level security;
alter table public.platform_settings force row level security;
revoke all on public.platform_settings from public, anon, authenticated;

insert into public.platform_settings (key, value) values
  ('crayora_legal_name', 'Crayora Technologies'),
  ('crayora_email', 'hello@craysalon.app'),
  ('crayora_gst_rate_bp', '1800'),
  ('crayora_sac', '998314');

comment on table public.platform_settings is
  'Crayora''s own particulars for its invoices to salons (0132): legal name, address, state, GSTIN, PAN, the GST rate and SAC. Super admin only, audited. No policies.';

create or replace function app.platform_setting(p_key text)
returns text
language sql
stable
security definer
set search_path = ''
as $$ select nullif(btrim(value), '') from public.platform_settings where key = p_key $$;

create or replace function app_admin.set_platform_setting(p_actor_admin_id uuid, p_key text, p_value text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old text;
  v_val text := nullif(btrim(coalesce(p_value, '')), '');
begin
  perform app_admin.assert_super_admin(p_actor_admin_id);
  if p_key = 'crayora_gstin' and v_val is not null
     and upper(v_val) !~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$' then
    raise exception 'app_admin: that is not a GSTIN';
  end if;
  if p_key = 'crayora_pan' and v_val is not null and upper(v_val) !~ '^[A-Z]{5}[0-9]{4}[A-Z]$' then
    raise exception 'app_admin: that is not a PAN';
  end if;
  if p_key = 'crayora_state_code' and v_val is not null and v_val !~ '^[0-9]{2}$' then
    raise exception 'app_admin: the state code is two digits (Odisha is 21)';
  end if;
  if p_key = 'crayora_gst_rate_bp' and coalesce(v_val, '') not in ('500', '1200', '1800', '2800') then
    raise exception 'app_admin: the GST rate is 500, 1200, 1800 or 2800 basis points';
  end if;
  if p_key in ('crayora_gstin', 'crayora_pan') then
    v_val := upper(v_val);
  end if;
  select value into v_old from public.platform_settings where key = p_key;
  insert into public.platform_settings (key, value, updated_by, updated_at)
  values (p_key, v_val, p_actor_admin_id, now())
  on conflict (key) do update set value = excluded.value, updated_by = excluded.updated_by,
                                  updated_at = now();
  perform app_admin.audit(null, p_actor_admin_id, 'platform.setting_set', 'platform_settings', p_key,
                          null, jsonb_build_object('value', v_old), jsonb_build_object('value', v_val));
end;
$$;

-- One series for every Crayora invoice, per Indian financial year, gapless:
-- the counter moves in the same transaction as the invoice.
create table public.crayora_invoice_series (
  fy        text primary key,
  last_seq  integer not null default 0
);

alter table public.crayora_invoice_series enable row level security;
alter table public.crayora_invoice_series force row level security;
revoke all on public.crayora_invoice_series from public, anon, authenticated;

create table public.crayora_invoices (
  id                       uuid primary key default extensions.gen_random_uuid(),
  salon_id                 uuid not null references public.salons(id) on delete restrict,
  subscription_payment_id  bigint not null unique references public.subscription_payments(id),
  -- tax_invoice when Crayora's GSTIN is set when it is issued; invoice otherwise.
  kind                     text not null check (kind in ('tax_invoice', 'invoice')),
  number                   text not null unique,
  fy                       text not null,
  seq                      integer not null,
  supplier                 jsonb not null,
  bill_to                  jsonb not null,
  description              text not null,
  sac                      text,
  total_paise              bigint not null check (total_paise > 0),
  taxable_paise            bigint not null check (taxable_paise > 0),
  cgst_paise               bigint not null default 0 check (cgst_paise >= 0),
  sgst_paise               bigint not null default 0 check (sgst_paise >= 0),
  igst_paise               bigint not null default 0 check (igst_paise >= 0),
  gst_rate_bp              integer,
  issued_at                timestamptz not null default now(),
  unique (fy, seq),
  check (taxable_paise + cgst_paise + sgst_paise + igst_paise = total_paise),
  check (kind = 'tax_invoice' or (cgst_paise = 0 and sgst_paise = 0 and igst_paise = 0))
);

create index crayora_invoices_salon_idx on public.crayora_invoices (salon_id, issued_at desc);

alter table public.crayora_invoices enable row level security;
alter table public.crayora_invoices force row level security;
revoke all on public.crayora_invoices from public, anon, authenticated;

create trigger crayora_invoices_append_only
  before update or delete on public.crayora_invoices
  for each row execute function app.block_ledger_mutation();

comment on table public.crayora_invoices is
  'Crayora''s invoices to its salons, one per subscription payment (0132). Supplier and buyer snapshotted at issue. The price is GST-inclusive: the tax is carved out, never added. Append-only; no policies.';

create or replace function app.issue_crayora_invoice(p_payment_id bigint)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  p          public.subscription_payments%rowtype;
  s          public.salons%rowtype;
  a          public.salon_applications%rowtype;
  v_fy       text;
  v_seq      integer;
  v_gstin    text := app.platform_setting('crayora_gstin');
  v_rate     integer := coalesce(app.platform_setting('crayora_gst_rate_bp')::integer, 1800);
  v_home     text := coalesce(app.platform_setting('crayora_state_code'), left(v_gstin, 2));
  v_state    text;
  v_buyer_st text;
  v_taxable  bigint;
  v_tax      bigint;
  v_cgst     bigint := 0;
  v_sgst     bigint := 0;
  v_igst     bigint := 0;
  v_id       uuid;
  v_plan     text;
begin
  select id into v_id from public.crayora_invoices where subscription_payment_id = p_payment_id;
  if v_id is not null then
    return v_id;
  end if;
  select * into p from public.subscription_payments where id = p_payment_id;
  if p.id is null or p.amount_paise <= 0 or p.reverses_id is not null then
    return null;
  end if;
  select * into s from public.salons where id = p.salon_id;
  select * into a from public.salon_applications where provisioned_salon_id = s.id;
  select coalesce(pl.name, sub.plan) into v_plan
    from public.subscriptions sub left join public.plans pl on pl.code = sub.plan
   where sub.salon_id = s.id;

  v_state := coalesce(a.data #>> '{salon,address,state}', '');
  -- The buyer's state code: from their GSTIN when they have one.
  v_buyer_st := case when s.gst_number ~ '^[0-9]{2}' then left(s.gst_number, 2) end;

  v_fy := app.financial_year(p.created_at);
  insert into public.crayora_invoice_series (fy, last_seq) values (v_fy, 1)
  on conflict (fy) do update set last_seq = public.crayora_invoice_series.last_seq + 1
  returning last_seq into v_seq;

  if v_gstin is not null then
    -- GST-inclusive: taxable = total * 10000 / (10000 + rate), rounded.
    v_taxable := round(p.amount_paise * 10000.0 / (10000 + v_rate));
    v_tax := p.amount_paise - v_taxable;
    if v_home is not null and (v_buyer_st = v_home
         or (v_buyer_st is null and lower(v_state) = lower(coalesce(app.platform_setting('crayora_state'), '')))) then
      v_cgst := v_tax / 2;
      v_sgst := v_tax - v_cgst;
    else
      v_igst := v_tax;
    end if;
  else
    v_taxable := p.amount_paise;
  end if;

  insert into public.crayora_invoices
    (salon_id, subscription_payment_id, kind, number, fy, seq, supplier, bill_to, description, sac,
     total_paise, taxable_paise, cgst_paise, sgst_paise, igst_paise, gst_rate_bp, issued_at)
  values
    (s.id, p.id, case when v_gstin is not null then 'tax_invoice' else 'invoice' end,
     'CRY/' || v_fy || '/' || lpad(v_seq::text, 5, '0'), v_fy, v_seq,
     jsonb_build_object('name', coalesce(app.platform_setting('crayora_legal_name'), 'Crayora Technologies'),
                        'address', app.platform_setting('crayora_address'),
                        'state', app.platform_setting('crayora_state'),
                        'state_code', v_home,
                        'gstin', v_gstin, 'pan', app.platform_setting('crayora_pan'),
                        'email', app.platform_setting('crayora_email'),
                        'phone', app.platform_setting('crayora_phone')),
     jsonb_build_object('name', s.legal_name, 'trade_name', s.display_name, 'address', s.address,
                        'state', nullif(v_state, ''), 'state_code', v_buyer_st,
                        'gstin', s.gst_number, 'pan', s.pan_number, 'email', s.email, 'phone', s.phone),
     'Cray Salon ' || coalesce(v_plan, 'subscription') || ' plan - ' || p.months || ' month'
       || case when p.months > 1 then 's' else '' end || ', '
       || to_char(p.period_start at time zone 'Asia/Kolkata', 'FMDD Mon YYYY') || ' to '
       || to_char(p.period_end at time zone 'Asia/Kolkata', 'FMDD Mon YYYY'),
     app.platform_setting('crayora_sac'),
     p.amount_paise, v_taxable, v_cgst, v_sgst, v_igst,
     case when v_gstin is not null then v_rate end, p.created_at)
  returning id into v_id;
  return v_id;
end;
$$;

-- Every subscription payment: Crayora's invoice, emailed to the owner; and
-- Crayora told of the online ones. At COMMIT, so a salon created in the same
-- transaction has its owner and its application linked by then.
create or replace function app.subscription_payment_mail()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_inv   public.crayora_invoices%rowtype;
  v_first boolean;
  v_p     jsonb;
begin
  if new.amount_paise <= 0 or new.reverses_id is not null then
    return null;
  end if;
  select * into v_inv from public.crayora_invoices where id = app.issue_crayora_invoice(new.id);
  v_first := exists (select 1 from public.salon_applications a
                      where a.razorpay_payment_id is not null
                        and new.reference = 'razorpay:' || a.razorpay_payment_id);
  v_p := jsonb_build_object('amount_paise', new.amount_paise, 'months', new.months,
                            'period_start', new.period_start, 'period_end', new.period_end,
                            'reference', new.reference, 'source', new.source, 'first', v_first,
                            'invoice', to_jsonb(v_inv) - 'id' - 'salon_id');
  perform app.mail_owner('owner_invoice', v_p, new.salon_id, 'invoice:' || new.id::text);
  if new.source = 'razorpay' and not v_first then
    perform app.mail_admins_salon('admin_payment_received', v_p, new.salon_id, 'paid:' || new.id::text);
  end if;
  return null;
end;
$$;

create constraint trigger subscription_payments_mail
  after insert on public.subscription_payments
  deferrable initially deferred
  for each row execute function app.subscription_payment_mail();

-- ===========================================================================
-- Grants
-- ===========================================================================

revoke all on function public.set_my_email(text) from public, anon;
grant execute on function public.set_my_email(text) to authenticated;
revoke all on function public.set_customer_email(uuid, text) from public, anon;
grant execute on function public.set_customer_email(uuid, text) to authenticated;

do $$
declare
  f text;
begin
  foreach f in array array[
    'app.application_tax_ids_follow()',
    'app.customer_email_erase()',
    'app.salon_document_params(uuid)',
    'app.receipt_mail()',
    'app.invoice_mail()',
    'app.platform_setting(text)',
    'app.issue_crayora_invoice(bigint)',
    'app.subscription_payment_mail()'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
  end loop;
end;
$$;

select app_admin.close_privileges();
