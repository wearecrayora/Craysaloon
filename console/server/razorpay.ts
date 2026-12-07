import 'server-only';

/**
 * Crayora's OWN Razorpay account, from the console: renewal payment links and
 * the Re 1 bank check (0131). Never a salon's account - customer money is never
 * touched here.
 *
 * Keys are Worker secrets (CRAYORA_RAZORPAY_KEY_ID / _SECRET), the same keys
 * the website's checkout uses; RAZORPAYX_ACCOUNT_NUMBER turns the bank check on.
 * Nothing here logs a key, an account number or a name.
 */

type Creds = { keyId: string; keySecret: string };

export function crayoraCreds(): Creds | null {
  const keyId = process.env.CRAYORA_RAZORPAY_KEY_ID;
  const keySecret = process.env.CRAYORA_RAZORPAY_KEY_SECRET;
  return keyId && keySecret ? { keyId, keySecret } : null;
}

type Result<T> = { ok: true; body: T } | { ok: false; status: number; code: string; description: string };

async function call<T = Record<string, unknown>>(c: Creds, method: 'GET' | 'POST', path: string, body?: unknown): Promise<Result<T>> {
  let r: Response;
  try {
    r = await fetch(`https://api.razorpay.com/v1${path}`, {
      method,
      headers: { Authorization: `Basic ${btoa(`${c.keyId}:${c.keySecret}`)}`, 'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(15000),
    });
  } catch {
    return { ok: false, status: 0, code: 'unreachable', description: 'Razorpay could not be reached' };
  }
  const json = (await r.json().catch(() => ({}))) as Record<string, unknown>;
  if (!r.ok) {
    const e = (json.error ?? {}) as Record<string, unknown>;
    return {
      ok: false,
      status: r.status,
      code: typeof e.code === 'string' ? e.code : `http_${r.status}`,
      description: typeof e.description === 'string' ? e.description.slice(0, 200) : `Razorpay said ${r.status}`,
    };
  }
  return { ok: true, body: json as T };
}

export type CreatedLink = { id: string; short_url: string; expire_by: number | null };

export async function createPaymentLink(
  c: Creds,
  a: {
    amountPaise: number;
    description: string;
    referenceId: string;
    salonId: string;
    customer: { name?: string | null; contact?: string | null; email?: string | null };
    expireDays: number;
    callbackUrl?: string;
  },
): Promise<Result<CreatedLink>> {
  const contact = String(a.customer.contact ?? '').replace(/\D+/g, '').slice(-10);
  return call<CreatedLink>(c, 'POST', '/payment_links', {
    amount: a.amountPaise,
    currency: 'INR',
    accept_partial: false,
    description: a.description.slice(0, 2048),
    reference_id: a.referenceId.slice(0, 40),
    expire_by: Math.floor(Date.now() / 1000) + a.expireDays * 86400,
    customer: {
      ...(a.customer.name ? { name: a.customer.name.slice(0, 100) } : {}),
      ...(contact.length === 10 ? { contact: `+91${contact}` } : {}),
      ...(a.customer.email ? { email: a.customer.email } : {}),
    },
    // We send it ourselves - by email, and by WhatsApp from the operator's phone.
    notify: { sms: false, email: false },
    reminder_enable: true,
    notes: { kind: 'cray_salon_renewal', salon_id: a.salonId, link_row_id: a.referenceId },
    ...(a.callbackUrl ? { callback_url: a.callbackUrl, callback_method: 'get' } : {}),
  });
}

export async function cancelPaymentLink(c: Creds, id: string) {
  return call(c, 'POST', `/payment_links/${encodeURIComponent(id)}/cancel`);
}

export type LinkState = {
  status: string;
  amount_paid: number;
  payments?: { payment_id: string; amount: number; status: string }[] | null;
};

export async function fetchPaymentLink(c: Creds, id: string) {
  return call<LinkState>(c, 'GET', `/payment_links/${encodeURIComponent(id)}`);
}

export async function fetchPayment(c: Creds, id: string) {
  if (!/^pay_[A-Za-z0-9]+$/.test(id)) return { ok: false as const, status: 400, code: 'bad_id', description: 'not a payment id' };
  return call<{ status: string; amount: number }>(c, 'GET', `/payments/${id}`);
}

// ---- the Re 1 bank check (RazorpayX) --------------------------------------

export function unavailableReason(status: number, code: string): string {
  if (status === 0) return 'Razorpay could not be reached - try again';
  if (status === 401) return "RazorpayX refused the keys - check RazorpayX is activated on Crayora's account";
  if (status === 403 || /IP/i.test(code)) return 'RazorpayX refused the request (IP allow-listing is on) - verify this account by hand';
  if (/BALANCE|FUND/i.test(code)) return 'the RazorpayX account has no balance for the Re 1 - top it up';
  return `RazorpayX refused the check (${code}) - verify this account by hand`;
}

export async function startPennyDrop(
  c: Creds,
  xAccount: string,
  b: { holder_name: string; account_number: string; ifsc: string; contact_id: string | null; fund_account_id: string | null; reference: string },
): Promise<{ ok: true; contactId: string; fundAccountId: string; validationId: string } | { ok: false; reason: string }> {
  let contactId = b.contact_id;
  if (!contactId) {
    const r = await call<{ id: string }>(c, 'POST', '/contacts', { name: b.holder_name.slice(0, 50), type: 'vendor', reference_id: b.reference.slice(0, 40) });
    if (!r.ok) return { ok: false, reason: unavailableReason(r.status, r.code) };
    contactId = r.body.id;
  }
  let fundId = b.fund_account_id;
  if (!fundId) {
    const r = await call<{ id: string }>(c, 'POST', '/fund_accounts', {
      contact_id: contactId,
      account_type: 'bank_account',
      bank_account: { name: b.holder_name.slice(0, 120), ifsc: b.ifsc, account_number: b.account_number },
    });
    if (!r.ok) return { ok: false, reason: r.status === 400 ? 'Razorpay says the account number or IFSC is not valid' : unavailableReason(r.status, r.code) };
    fundId = r.body.id;
  }
  const v = await call<{ id: string }>(c, 'POST', '/fund_accounts/validations', {
    account_number: xAccount,
    fund_account: { id: fundId },
    amount: 100,
    currency: 'INR',
    notes: { reference: b.reference.slice(0, 40) },
  });
  if (!v.ok) return { ok: false, reason: unavailableReason(v.status, v.code) };
  return { ok: true, contactId, fundAccountId: fundId, validationId: v.body.id };
}

function tokens(n: string) {
  const noise = new Set(['MR', 'MRS', 'MS', 'DR', 'SHRI', 'SMT', 'PVT', 'PRIVATE', 'LTD', 'LIMITED', 'LLP', 'CO', 'AND', 'THE']);
  return n.toUpperCase().replace(/M\/S\.?/g, ' ').replace(/[^A-Z0-9 ]+/g, ' ').split(/\s+/).filter((t) => t && !noise.has(t));
}

/** The same generous score as the Edge Function's (supabase/functions/_shared/bank.ts). */
export function nameScore(given: string, registered: string): number {
  const a = tokens(given);
  const b = tokens(registered);
  if (!a.length || !b.length) return 0;
  const used = new Set<number>();
  let hits = 0;
  for (const t of a) {
    let best = -1;
    let bs = 0;
    b.forEach((u, i) => {
      if (used.has(i)) return;
      const s = t === u ? 1 : (t.length === 1 && u.startsWith(t)) || (u.length === 1 && t.startsWith(u)) ? 0.75 : 0;
      if (s > bs) {
        bs = s;
        best = i;
      }
    });
    if (best >= 0) {
      used.add(best);
      hits += bs;
    }
  }
  return Math.round((hits / Math.max(a.length, b.length)) * 100);
}

export async function fetchValidation(c: Creds, id: string) {
  const r = await call<Record<string, unknown>>(c, 'GET', `/fund_accounts/validations/${encodeURIComponent(id)}`);
  if (!r.ok) return null;
  const e = r.body;
  const res = (e.results ?? {}) as Record<string, unknown>;
  const fa = (e.fund_account ?? {}) as Record<string, unknown>;
  const ba = (fa.bank_account ?? {}) as Record<string, unknown>;
  const registered = typeof res.registered_name === 'string' ? res.registered_name : null;
  const given = typeof res.name_match_score === 'number' ? Math.round(res.name_match_score) : null;
  const details = (e.status_details ?? {}) as Record<string, unknown>;
  return {
    status: typeof e.status === 'string' ? e.status : 'created',
    accountStatus: typeof res.account_status === 'string' ? res.account_status : null,
    registeredName: registered,
    score: given ?? (registered && typeof ba.name === 'string' ? nameScore(ba.name, registered) : null),
    utr: typeof e.utr === 'string' ? e.utr : null,
    reason: typeof details.description === 'string' ? details.description : null,
  };
}
