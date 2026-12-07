// A salon's bank account, checked (0131).
//
// Two things, both from Razorpay:
//
//   1. IFSC lookup - ifsc.razorpay.com, free and keyless. Fills in the bank
//      and branch as the owner types, so a typo in the IFSC is caught before
//      anything else happens.
//   2. The penny drop - RazorpayX "fund account validation". Razorpay sends
//      Re 1 to the account and reads back the name the bank holds it under.
//      This needs a RazorpayX account (RazorpayX Lite is enough) with balance,
//      on Crayora's own Razorpay keys, and its account number in
//      RAZORPAYX_ACCOUNT_NUMBER. Without it, nothing is sent: the account stays
//      "unverified" and an operator checks it by hand in the console.
//
// Pure parts (IFSC shape, the name score) are tested under Node (bank.test.ts).
// NOTHING here logs an account number, a name or a key.

export type RzpCreds = { keyId: string; keySecret: string };

export const IFSC = /^[A-Z]{4}0[A-Z0-9]{6}$/;
export const ACCOUNT = /^[0-9]{9,18}$/;

export function normaliseIfsc(v: string): string {
  return v.trim().toUpperCase();
}

export function normaliseAccount(v: string): string {
  return v.replace(/\s+/g, '');
}

export type IfscInfo = { bank: string; branch: string; city: string; state: string };

/** The bank and branch for an IFSC, or null if Razorpay does not know it. */
export async function lookupIfsc(ifsc: string): Promise<IfscInfo | null | 'unreachable'> {
  const code = normaliseIfsc(ifsc);
  if (!IFSC.test(code)) return null;
  let r: Response;
  try {
    r = await fetch(`https://ifsc.razorpay.com/${code}`, { signal: AbortSignal.timeout(8000) });
  } catch {
    return 'unreachable';
  }
  if (r.status === 404) return null;
  if (!r.ok) return 'unreachable';
  const b = (await r.json()) as Record<string, unknown>;
  const s = (k: string) => (typeof b[k] === 'string' ? (b[k] as string) : '');
  return { bank: s('BANK'), branch: s('BRANCH'), city: s('CITY'), state: s('STATE') };
}

// Words a bank adds or drops that say nothing about WHO holds the account.
const NOISE = new Set([
  'MR', 'MRS', 'MS', 'MISS', 'DR', 'SHRI', 'SMT', 'KUMARI', 'M/S', 'MS.', 'MESSRS',
  'PVT', 'PRIVATE', 'LTD', 'LIMITED', 'LLP', 'CO', 'AND', '&', 'THE', 'OPC',
]);

function tokens(name: string): string[] {
  return name
    .toUpperCase()
    .replace(/M\/S\.?/g, ' ')
    .replace(/[^A-Z0-9 ]+/g, ' ')
    .split(/\s+/)
    .filter((t) => t && !NOISE.has(t));
}

/**
 * How closely the bank's name for the account matches the name the owner gave,
 * 0-100. Used only when Razorpay does not return its own score.
 *
 * Generous by design, because a low score goes to a PERSON, never to a
 * refusal: "ASHA RAO" against "ASHA R" scores on the initial, and word order
 * does not matter ("RAO ASHA").
 */
export function nameScore(given: string, registered: string): number {
  const a = tokens(given);
  const b = tokens(registered);
  if (a.length === 0 || b.length === 0) return 0;
  const used = new Set<number>();
  let hits = 0;
  for (const t of a) {
    let best = -1;
    let bestScore = 0;
    b.forEach((u, i) => {
      if (used.has(i)) return;
      const s = t === u ? 1 : (t.length === 1 && u.startsWith(t)) || (u.length === 1 && t.startsWith(u)) ? 0.75 : 0;
      if (s > bestScore) {
        bestScore = s;
        best = i;
      }
    });
    if (best >= 0) {
      used.add(best);
      hits += bestScore;
    }
  }
  return Math.round((hits / Math.max(a.length, b.length)) * 100);
}

async function call(
  creds: RzpCreds,
  method: 'GET' | 'POST',
  path: string,
  body?: unknown,
): Promise<{ ok: true; body: Record<string, unknown> } | { ok: false; status: number; code: string }> {
  let r: Response;
  try {
    r = await fetch(`https://api.razorpay.com/v1${path}`, {
      method,
      headers: {
        Authorization: `Basic ${btoa(`${creds.keyId}:${creds.keySecret}`)}`,
        'Content-Type': 'application/json',
      },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(15000),
    });
  } catch {
    return { ok: false, status: 0, code: 'unreachable' };
  }
  const json = (await r.json().catch(() => ({}))) as Record<string, unknown>;
  if (!r.ok) {
    const err = (json.error ?? {}) as Record<string, unknown>;
    const code = typeof err.code === 'string' ? err.code : `http_${r.status}`;
    return { ok: false, status: r.status, code };
  }
  return { ok: true, body: json };
}

/** Why a penny drop could not start, in words an operator can act on. */
export function unavailableReason(status: number, code: string): string {
  if (status === 0) return 'Razorpay could not be reached - try again';
  if (status === 401) return 'RazorpayX refused the keys - check RazorpayX is activated on Crayora\'s account';
  if (status === 403 || /IP/i.test(code)) {
    return 'RazorpayX refused the request (IP allow-listing is on) - verify this account by hand';
  }
  if (/BALANCE|FUND/i.test(code)) return 'the RazorpayX account has no balance for the Re 1 - top it up';
  return `RazorpayX refused the check (${code}) - verify this account by hand`;
}

export type Begin = {
  holder_name: string;
  account_number: string;
  ifsc: string;
  contact_id: string | null;
  fund_account_id: string | null;
  reference: string;
};

export type Started =
  | { ok: true; contactId: string; fundAccountId: string; validationId: string }
  | { ok: false; reason: string };

/** Contact, fund account, then the Re 1 validation. */
export async function startPennyDrop(creds: RzpCreds, xAccount: string, b: Begin): Promise<Started> {
  let contactId = b.contact_id;
  if (!contactId) {
    const c = await call(creds, 'POST', '/contacts', {
      name: b.holder_name.slice(0, 50),
      type: 'vendor',
      reference_id: b.reference.slice(0, 40),
    });
    if (!c.ok) return { ok: false, reason: unavailableReason(c.status, c.code) };
    contactId = String(c.body.id ?? '');
  }

  let fundId = b.fund_account_id;
  if (!fundId) {
    const f = await call(creds, 'POST', '/fund_accounts', {
      contact_id: contactId,
      account_type: 'bank_account',
      bank_account: { name: b.holder_name.slice(0, 120), ifsc: b.ifsc, account_number: b.account_number },
    });
    if (!f.ok) {
      return {
        ok: false,
        reason: f.status === 400 ? 'Razorpay says the account number or IFSC is not valid' : unavailableReason(f.status, f.code),
      };
    }
    fundId = String(f.body.id ?? '');
  }

  const v = await call(creds, 'POST', '/fund_accounts/validations', {
    account_number: xAccount,
    fund_account: { id: fundId },
    amount: 100,
    currency: 'INR',
    notes: { reference: b.reference.slice(0, 40) },
  });
  if (!v.ok) return { ok: false, reason: unavailableReason(v.status, v.code) };
  const validationId = String(v.body.id ?? '');
  if (!contactId || !fundId || !validationId) return { ok: false, reason: 'Razorpay gave an incomplete answer' };
  return { ok: true, contactId, fundAccountId: fundId, validationId };
}

export type ValidationResult = {
  status: string;
  accountStatus: string | null;
  registeredName: string | null;
  score: number | null;
  utr: string | null;
  reason: string | null;
};

/** Reads a validation entity, from the API or from a webhook payload. */
export function readValidation(e: Record<string, unknown>, holderName?: string): ValidationResult {
  const results = (e.results ?? {}) as Record<string, unknown>;
  const registered = typeof results.registered_name === 'string' ? results.registered_name : null;
  const given = typeof results.name_match_score === 'number' ? Math.round(results.name_match_score) : null;
  const details = (e.status_details ?? {}) as Record<string, unknown>;
  return {
    status: typeof e.status === 'string' ? e.status : 'created',
    accountStatus: typeof results.account_status === 'string' ? results.account_status : null,
    registeredName: registered,
    score: given ?? (registered && holderName ? nameScore(holderName, registered) : null),
    utr: typeof e.utr === 'string' ? e.utr : null,
    reason: typeof details.description === 'string' ? details.description : null,
  };
}

export async function fetchValidation(creds: RzpCreds, id: string): Promise<ValidationResult | null> {
  if (!/^fav_[A-Za-z0-9]+$/.test(id)) return null;
  const r = await call(creds, 'GET', `/fund_accounts/validations/${id}`);
  if (!r.ok) return null;
  const fa = (r.body.fund_account ?? {}) as Record<string, unknown>;
  const ba = (fa.bank_account ?? {}) as Record<string, unknown>;
  return readValidation(r.body, typeof ba.name === 'string' ? ba.name : undefined);
}
