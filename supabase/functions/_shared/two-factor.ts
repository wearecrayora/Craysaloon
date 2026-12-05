// 2Factor.in OTP (ADR-42, replacing Message Central VerifyNow - ADR-36).
//
// 2Factor GENERATES, sends and verifies the OTP (the AUTOGEN flow). We never
// see the code on the way out, and on the way back we only forward what the
// person typed. This is the same shape ADR-36 chose for a reason: a server that
// never holds the code cannot leak it, log it or be tricked into replaying it.
//
//   GET /API/V1/{key}/SMS/{10-digit mobile}/AUTOGEN/{template}
//       -> { "Status": "Success", "Details": "<session id>" }
//   GET /API/V1/{key}/SMS/VERIFY/{session id}/{code}
//       -> { "Status": "Success", "Details": "OTP Matched" }
//       -> { "Status": "Error",   "Details": "OTP Mismatch" | "OTP Expired" | ... }
//
// Error shapes checked against the live API on 5 Dec 2026 (no SMS sent):
//   bad key           {"Status":"Error","Details":"Invalid API Key - No Account Exists"}
//   unknown session   {"Status":"Error","Details":"Invalid API / SessionId Combination - No Entry Exists"}
//   malformed number  {"Status":"Error","Details":"Invalid Phone Number - Length Mismatch(Expected: 10)"}
//
// NEVER AUTOGEN2: it returns the generated OTP in the response body, which
// would put the code on our side of the wire for no reason. Pinned by
// two-factor.test.ts.
//
// The API key travels IN THE URL PATH. So nothing in this file ever logs a URL,
// a key, a code, a session id or a phone number - only 2Factor's status words.

export type TfCreds = { apiKey: string; template: string };

// Read through globalThis so the pure parts of this file load under Node's test
// runner too (two-factor.test.ts), where there is no Deno.
function env(name: string): string | undefined {
  return (globalThis as { Deno?: { env: { get(k: string): string | undefined } } }).Deno?.env.get(name);
}

const BASE = (env('TWOFACTOR_BASE_URL') ?? 'https://2factor.in').replace(/\/+$/, '');

// 2Factor can be slow; a person staring at a spinner for thirty seconds taps
// "resend", which is a second SMS.
const TIMEOUT_MS = 10_000;

// How long the CODE lives at 2Factor. Not returned by AUTOGEN, so it is
// configured: set it to whatever the 2Factor dashboard says. The app's
// countdown shows it, and a countdown that runs past the code's real life sends
// people back to type a dead code - so err short.
const CODE_TTL_SECONDS = (() => {
  const n = Number(env('TWOFACTOR_OTP_TTL_SECONDS'));
  return Number.isFinite(n) && n >= 30 && n <= 900 ? Math.floor(n) : 120;
})();

/**
 * Crayora's own 2Factor account. Since ADR-42 it is THE sender for every
 * salon's OTPs and for the salon-signup page - not a fallback.
 */
export function platformCreds(): TfCreds | null {
  const apiKey = env('TWOFACTOR_API_KEY');
  if (!apiKey) return null;
  return { apiKey, template: env('TWOFACTOR_OTP_TEMPLATE') || 'OTP1' };
}

const SEG = /^[A-Za-z0-9._-]+$/;

/**
 * The OTP send, as 2Factor's AUTOGEN takes it: a key, a number, a template
 * NAME. Note what is NOT here: no message text, no code, no sender, no brand.
 * 2Factor generates the code AND its wording from the template registered on
 * its side, and that wording is not ours to change (CLAUDE.md rule 16).
 */
export function otpSendPath(creds: TfCreds, mobile: string): string {
  if (!/^[6-9][0-9]{9}$/.test(mobile)) throw new Error('two-factor: not a 10-digit Indian mobile');
  if (!SEG.test(creds.apiKey) || !SEG.test(creds.template)) throw new Error('two-factor: bad credentials shape');
  return `/API/V1/${creds.apiKey}/SMS/${mobile}/AUTOGEN/${creds.template}`;
}

export function otpVerifyPath(creds: TfCreds, sessionId: string, code: string): string {
  if (!SEG.test(creds.apiKey)) throw new Error('two-factor: bad credentials shape');
  if (!SEG.test(sessionId)) throw new Error('two-factor: bad session id');
  if (!/^[0-9]{4,8}$/.test(code)) throw new Error('two-factor: bad code');
  return `/API/V1/${creds.apiKey}/SMS/VERIFY/${sessionId}/${code}`;
}

async function call(path: string): Promise<{ status: number; body: any }> {
  const res = await fetch(`${BASE}${path}`, { method: 'GET', signal: AbortSignal.timeout(TIMEOUT_MS) });
  let body: any = null;
  try {
    body = await res.json();
  } catch {
    // A non-JSON body from a provider is itself a failure, not a crash.
  }
  return { status: res.status, body };
}

/** 2Factor's status words, squeezed into something safe to log and alert on. */
function word(details: unknown): string {
  return String(details ?? 'none').replace(/[^A-Za-z ]+/g, ' ').trim().replace(/\s+/g, '_').slice(0, 60) || 'none';
}

export type SendResult =
  | { ok: true; verificationId: string; timeoutSeconds: number }
  | { ok: false; reason: string };

export async function tfSend(creds: TfCreds, mobile: string): Promise<SendResult> {
  let path: string;
  try {
    path = otpSendPath(creds, mobile);
  } catch {
    return { ok: false, reason: 'invalid_input' };
  }
  try {
    const { status, body } = await call(path);
    const id = body?.Details;
    if (status === 200 && body?.Status === 'Success' && typeof id === 'string' && SEG.test(id)) {
      return { ok: true, verificationId: id, timeoutSeconds: CODE_TTL_SECONDS };
    }
    // The status word is safe to report; the body is not echoed whole.
    return { ok: false, reason: `http_${status}_tf_${word(body?.Details)}` };
  } catch (e) {
    return { ok: false, reason: e instanceof DOMException && e.name === 'TimeoutError' ? 'timeout' : 'network' };
  }
}

// `expired` is separated from every other failure on purpose. A person who
// typed the RIGHT code a little too slowly must be told to resend, not that the
// code was wrong - otherwise they retype the same correct code and burn their
// attempts on a verification that can no longer succeed.
export type ValidateResult =
  | { ok: true }
  | { ok: false; expired: boolean; reason: string };

/**
 * Only an explicit Status "Success" with Details "OTP Matched" counts. A 200
 * with anything else - or a 200 with no body at all - is a failure. Treating
 * "didn't error" as "verified" is how a login gets issued for a wrong code.
 * Pure, so the rule itself is tested (two-factor.test.ts).
 */
export function readVerify(status: number, body: any): ValidateResult {
  if (status === 200 && body?.Status === 'Success' && /^otp matched$/i.test(String(body?.Details ?? '').trim())) {
    return { ok: true };
  }
  const details = String(body?.Details ?? '');
  return { ok: false, expired: /expired/i.test(details), reason: `tf_${word(details)}` };
}

export async function tfValidate(creds: TfCreds, sessionId: string, code: string): Promise<ValidateResult> {
  let path: string;
  try {
    path = otpVerifyPath(creds, sessionId, code);
  } catch {
    return { ok: false, expired: false, reason: 'invalid_input' };
  }
  try {
    const { status, body } = await call(path);
    return readVerify(status, body);
  } catch (e) {
    return {
      ok: false,
      expired: false,
      reason: e instanceof DOMException && e.name === 'TimeoutError' ? 'timeout' : 'network',
    };
  }
}
