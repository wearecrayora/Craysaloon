import 'server-only';
import postgres from 'postgres';
import type { ClientRow } from '@/lib/attention';

/**
 * Client records - Crayora's ERP over its salons (0131-0132).
 *
 * Same rules as admin-db.ts: reads are plain SQL on the admin connection;
 * every change goes through an audited app_admin function with the operator's
 * id. The bank account number is NEVER read here except through
 * app_admin.reveal_bank_account, which a super admin calls with a reason.
 */

function client() {
  const url = process.env.ADMIN_DATABASE_URL;
  if (!url) throw new Error('ADMIN_DATABASE_URL is not set.');
  return postgres(url, { max: 1, idle_timeout: 5, connect_timeout: 15, prepare: false, onnotice: () => {}, debug: false });
}

export type { ClientRow };

/** Every client, with what is owed and what is wrong, for the list and the reminders. */
export async function listClients(actorAdminId: string): Promise<ClientRow[]> {
  const sql = client();
  const [row] = await sql<{ list: ClientRow[] }[]>`select app_admin.client_list(${actorAdminId}::uuid) as list`;
  const list = row?.list ?? [];
  const failed = await sql<{ salon_id: string; at: string }[]>`
    select salon_id, max(received_at) as at from public.crayora_razorpay_events
     where event = 'payment.failed' and salon_id is not null and received_at > now() - interval '14 days'
     group by salon_id`;
  const paidSince = await sql<{ salon_id: string; at: string }[]>`
    select salon_id, max(created_at) as at from public.subscription_payments
     where amount_paise > 0 group by salon_id`;
  const f = new Map(failed.map((r) => [r.salon_id, r.at]));
  const p = new Map(paidSince.map((r) => [r.salon_id, r.at]));
  // A failure followed by a payment is not news any more.
  return list.map((c) => {
    const at = f.get(c.id);
    const paid = p.get(c.id);
    return { ...c, failed_payment_at: at && (!paid || new Date(paid) < new Date(at)) ? at : null };
  });
}

export type ClientProfile = {
  id: string;
  display_name: string;
  legal_name: string | null;
  status: string;
  join_code: string | null;
  address: string | null;
  phone: string | null;
  email: string | null;
  gst_number: string | null;
  pan_number: string | null;
  tan_number: string | null;
  udyam_number: string | null;
  created_at: string;
  activated_at: string | null;
  application_id: string | null;
  plan: string | null;
  monthly_price_paise: string | null;
  /** 0138: monthly or yearly, and what the next period costs for it. */
  billing_cycle: 'monthly' | 'yearly' | null;
  renewal_paise: string | null;
  renews_at: string | null;
  billing: string;
};

export type BankPublic = {
  holder_name: string;
  last4: string;
  ifsc: string;
  account_type: string;
  bank_name: string | null;
  branch: string | null;
  status: 'unverified' | 'pending' | 'verified' | 'failed';
  method: string | null;
  registered_name: string | null;
  name_match_score: number | null;
  failure_reason: string | null;
  verified_at: string | null;
  updated_at: string;
} | null;

export type PaymentRow = {
  id: string;
  amount_paise: string;
  months: number;
  period_start: string;
  period_end: string;
  reference: string;
  paid_on: string | null;
  source: string;
  created_at: string;
  reverses_id: string | null;
  invoice_number: string | null;
};

export type InvoiceRow = {
  id: string;
  number: string;
  kind: string;
  total_paise: string;
  taxable_paise: string;
  cgst_paise: string;
  sgst_paise: string;
  igst_paise: string;
  issued_at: string;
  description: string;
};

export type LinkRow = {
  id: string;
  short_url: string | null;
  amount_paise: string;
  months: number;
  description: string | null;
  status: string;
  expire_by: string | null;
  payment_id: string | null;
  failure_reason: string | null;
  created_at: string;
};

export type NoteRow = {
  id: string;
  kind: string;
  body: string;
  follow_up_on: string | null;
  done_at: string | null;
  created_at: string;
  author: string | null;
};

export type EventRow = {
  id: string;
  event: string;
  amount_paise: string | null;
  entity_status: string | null;
  payment_id: string | null;
  outcome: string | null;
  received_at: string;
  salon_id: string | null;
  salon_name: string | null;
};

export type LoginRow = {
  id: string;
  role: string;
  name: string;
  phone: string;
  email: string | null;
  active: boolean;
};

export type ClientDetail = {
  profile: ClientProfile;
  owner: { name: string | null; phone: string | null; email: string | null };
  bank: BankPublic | null;
  payments: PaymentRow[];
  invoices: InvoiceRow[];
  links: LinkRow[];
  notes: NoteRow[];
  events: EventRow[];
  logins: LoginRow[];
  counts: { customers: number; visits_30d: number; revenue_30d_paise: string };
};

export async function getClient(salonId: string): Promise<ClientDetail | null> {
  const sql = client();
  const [profile] = await sql<ClientProfile[]>`
    select s.id, s.display_name, s.legal_name, s.status::text, s.join_code, s.address, s.phone, s.email,
           s.gst_number, s.pan_number, s.tan_number, s.udyam_number, s.created_at, s.activated_at,
           (select a.id from public.salon_applications a where a.provisioned_salon_id = s.id) as application_id,
           sub.plan, sub.monthly_price_paise::text, sub.billing_cycle,
           app.renewal_paise(s.id)::text as renewal_paise, sub.renews_at, app.billing_state(s.id) as billing
      from public.salons s left join public.subscriptions sub on sub.salon_id = s.id
     where s.id = ${salonId}::uuid`;
  if (!profile) return null;

  const [owner] = await sql<{ name: string | null; phone: string | null; email: string | null }[]>`
    select u.name, u.phone, app.salon_owner_email(${salonId}::uuid) as email
      from public.users u where u.salon_id = ${salonId}::uuid and u.role = 'owner'
     order by u.active desc, u.created_at limit 1`;
  const [bank] = await sql<{ b: BankPublic }[]>`
    select app.bank_public(b) as b from public.salon_bank_accounts b where b.salon_id = ${salonId}::uuid`;
  const payments = await sql<PaymentRow[]>`
    select p.id::text, p.amount_paise::text, p.months, p.period_start, p.period_end, p.reference, p.paid_on,
           p.source, p.created_at, p.reverses_id::text, i.number as invoice_number
      from public.subscription_payments p
      left join public.crayora_invoices i on i.subscription_payment_id = p.id
     where p.salon_id = ${salonId}::uuid order by p.created_at desc limit 100`;
  const invoices = await sql<InvoiceRow[]>`
    select id::text, number, kind, total_paise::text, taxable_paise::text, cgst_paise::text, sgst_paise::text,
           igst_paise::text, issued_at, description
      from public.crayora_invoices where salon_id = ${salonId}::uuid order by issued_at desc limit 100`;
  const links = await sql<LinkRow[]>`
    select id::text, short_url, amount_paise::text, months, description, status,
           case when status = 'created' and expire_by < now() then null else expire_by end as expire_by,
           payment_id, failure_reason, created_at
      from public.subscription_payment_links where salon_id = ${salonId}::uuid order by created_at desc limit 50`;
  const notes = await sql<NoteRow[]>`
    select n.id::text, n.kind, n.body, n.follow_up_on, n.done_at, n.created_at, a.name as author
      from public.client_notes n left join public.platform_admins a on a.id = n.author
     where n.salon_id = ${salonId}::uuid order by n.created_at desc limit 200`;
  const events = await sql<EventRow[]>`
    select e.id::text, e.event, e.amount_paise::text, e.entity_status, e.payment_id, e.outcome, e.received_at,
           e.salon_id, null::text as salon_name
      from public.crayora_razorpay_events e where e.salon_id = ${salonId}::uuid
     order by e.received_at desc limit 50`;
  const logins = await sql<LoginRow[]>`
    select id, role::text, name, phone, email, active from public.users
     where salon_id = ${salonId}::uuid order by (role = 'owner') desc, active desc, name`;
  const [counts] = await sql<{ customers: number; visits_30d: number; revenue_30d_paise: string }[]>`
    select (select count(*)::int from public.customers c where c.salon_id = ${salonId}::uuid and c.deleted_at is null) as customers,
           (select count(*)::int from public.visits v where v.salon_id = ${salonId}::uuid
              and v.completed_at > now() - interval '30 days') as visits_30d,
           (select coalesce(sum(v.final_amount_paise), 0)::text from public.visits v where v.salon_id = ${salonId}::uuid
              and v.completed_at > now() - interval '30 days') as revenue_30d_paise`;

  return {
    profile,
    owner: owner ?? { name: null, phone: null, email: null },
    bank: bank?.b ?? null,
    payments,
    invoices,
    links,
    notes,
    events,
    logins,
    counts: counts ?? { customers: 0, visits_30d: 0, revenue_30d_paise: '0' },
  };
}

export type CrayoraInvoice = InvoiceRow & {
  supplier: Record<string, string | null>;
  bill_to: Record<string, string | null>;
  sac: string | null;
  gst_rate_bp: number | null;
  salon_id: string;
};

export async function getInvoice(salonId: string, invoiceId: string): Promise<CrayoraInvoice | null> {
  const sql = client();
  const [row] = await sql<CrayoraInvoice[]>`
    select id::text, salon_id, number, kind, total_paise::text, taxable_paise::text, cgst_paise::text,
           sgst_paise::text, igst_paise::text, issued_at, description, supplier, bill_to, sac, gst_rate_bp
      from public.crayora_invoices where id = ${invoiceId}::uuid and salon_id = ${salonId}::uuid`;
  return row ?? null;
}

export async function listRazorpayEvents(limit = 200): Promise<EventRow[]> {
  const sql = client();
  return sql<EventRow[]>`
    select e.id::text, e.event, e.amount_paise::text, e.entity_status, e.payment_id, e.outcome, e.received_at,
           e.salon_id, s.display_name as salon_name
      from public.crayora_razorpay_events e left join public.salons s on s.id = e.salon_id
     order by e.received_at desc limit ${limit}`;
}

export type PlatformSettings = Record<string, string | null>;

export async function getPlatformSettings(): Promise<PlatformSettings> {
  const sql = client();
  const rows = await sql<{ key: string; value: string | null }[]>`select key, value from public.platform_settings`;
  return Object.fromEntries(rows.map((r) => [r.key, r.value]));
}

// ---- changes: each an audited app_admin call ------------------------------

export async function addClientNote(actor: string, salonId: string, kind: string, body: string, followUpOn: string | null) {
  const sql = client();
  await sql`select app_admin.add_client_note(${actor}::uuid, ${salonId}::uuid, ${kind}, ${body}, ${followUpOn}::date)`;
}

export async function closeClientFollowUp(actor: string, noteId: string) {
  const sql = client();
  await sql`select app_admin.close_client_follow_up(${actor}::uuid, ${noteId}::bigint)`;
}

export async function setLoginEmail(actor: string, userId: string, email: string) {
  const sql = client();
  await sql`select app_admin.set_login_email(${actor}::uuid, ${userId}::uuid, ${email})`;
}

export async function setBankAccount(
  actor: string,
  salonId: string,
  b: { holder: string; account: string; ifsc: string; type: string; bankName: string; branch: string; reason: string },
) {
  const sql = client();
  await sql`select app_admin.set_bank_account(${actor}::uuid, ${salonId}::uuid, ${b.holder}, ${b.account},
    ${b.ifsc}, ${b.type}, ${b.bankName}, ${b.branch}, ${b.reason})`;
}

export async function verifyBankManually(actor: string, salonId: string, how: string) {
  const sql = client();
  await sql`select app_admin.verify_bank_manually(${actor}::uuid, ${salonId}::uuid, ${how})`;
}

export async function revealBankAccount(actor: string, salonId: string, reason: string): Promise<string> {
  const sql = client();
  const [row] = await sql<{ n: string }[]>`select app_admin.reveal_bank_account(${actor}::uuid, ${salonId}::uuid, ${reason}) as n`;
  return row?.n ?? '';
}

export type BankBegin = {
  ok: boolean;
  reason?: string;
  holder_name: string;
  account_number: string;
  ifsc: string;
  contact_id: string | null;
  fund_account_id: string | null;
  reference: string;
};

export async function bankValidationBegin(actor: string, salonId: string): Promise<BankBegin> {
  const sql = client();
  const [row] = await sql<{ r: BankBegin }[]>`select app_admin.bank_validation_begin(${actor}::uuid, ${salonId}::uuid) as r`;
  return row!.r;
}

export async function bankValidationRecord(
  actor: string,
  salonId: string,
  r: { contactId?: string; fundAccountId?: string; validationId?: string; unavailable?: string },
) {
  const sql = client();
  await sql`select app_admin.bank_validation_record(${actor}::uuid, ${salonId}::uuid, ${r.contactId ?? null},
    ${r.fundAccountId ?? null}, ${r.validationId ?? null}, ${r.unavailable ?? null})`;
}

export async function bankValidationResult(
  actor: string,
  validationId: string,
  v: { status: string; accountStatus: string | null; registeredName: string | null; score: number | null; utr: string | null; reason: string | null },
) {
  const sql = client();
  await sql`select app_admin.bank_validation_result(${actor}::uuid, ${validationId}, ${v.status}, ${v.accountStatus},
    ${v.registeredName}, ${v.score}::int, ${v.utr}, ${v.reason})`;
}

export async function bankValidationId(salonId: string): Promise<string | null> {
  const sql = client();
  const [row] = await sql<{ id: string | null }[]>`
    select rzp_validation_id as id from public.salon_bank_accounts where salon_id = ${salonId}::uuid and status = 'pending'`;
  return row?.id ?? null;
}

export async function setSalonTaxIds(actor: string, salonId: string, pan: string, tan: string, udyam: string) {
  const sql = client();
  await sql`select app_admin.set_salon_tax_ids(${actor}::uuid, ${salonId}::uuid, ${pan}, ${tan}, ${udyam})`;
}

export async function setPlatformSetting(actor: string, key: string, value: string) {
  const sql = client();
  await sql`select app_admin.set_platform_setting(${actor}::uuid, ${key}, ${value})`;
}

export type LinkPrepared = {
  link_row_id: string;
  salon_name: string;
  owner_name: string | null;
  owner_phone: string | null;
  owner_email: string | null;
};

export async function paymentLinkPrepare(actor: string, salonId: string, amountPaise: number, months: number, description: string) {
  const sql = client();
  const [row] = await sql<{ r: LinkPrepared }[]>`
    select app_admin.payment_link_prepare(${actor}::uuid, ${salonId}::uuid, ${amountPaise}::bigint, ${months}::int, ${description}) as r`;
  return row!.r;
}

export async function paymentLinkCreated(
  actor: string,
  linkRowId: string,
  r: { rzpLinkId: string | null; shortUrl: string | null; expireBy: string | null; failure: string | null },
) {
  const sql = client();
  await sql`select app_admin.payment_link_created(${actor}::uuid, ${linkRowId}::uuid, ${r.rzpLinkId}, ${r.shortUrl},
    ${r.expireBy}::timestamptz, ${r.failure})`;
}

export async function paymentLinkCancelled(actor: string, linkRowId: string) {
  const sql = client();
  await sql`select app_admin.payment_link_cancelled(${actor}::uuid, ${linkRowId}::uuid)`;
}

export async function paymentLinkSync(actor: string, linkRowId: string, paymentId: string, amountPaise: number) {
  const sql = client();
  const [row] = await sql<{ r: { ok: boolean; reason?: string; already?: boolean } }[]>`
    select app_admin.payment_link_sync(${actor}::uuid, ${linkRowId}::uuid, ${paymentId}, ${amountPaise}::bigint) as r`;
  return row!.r;
}

export async function getLink(linkRowId: string) {
  const sql = client();
  const [row] = await sql<{ id: string; salon_id: string; rzp_link_id: string | null; status: string }[]>`
    select id::text, salon_id, rzp_link_id, status from public.subscription_payment_links where id = ${linkRowId}::uuid`;
  return row ?? null;
}
