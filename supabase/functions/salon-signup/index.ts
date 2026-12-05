// salon-signup (ADR-43, 0123)
//
// The public salon-signup page's one backend. Runs with no login: the owner
// proves their phone by OTP, then holds a random token for their application.
//
//   POST { action: 'plans' }
//   POST { action: 'otp_send',   phone }                         -> { challenge_id, expires_in }
//   POST { action: 'otp_verify', challenge_id, phone, code }     -> { application_id, token }
//   POST { action: 'load',     application_id, token }
//   POST { action: 'save',     application_id, token, plan, data }
//   POST { action: 'checkout', application_id, token }           -> Razorpay order
//   POST { action: 'confirm',  application_id, token,
//          razorpay_order_id?, razorpay_payment_id?, razorpay_signature? }
//
// THE RULE THIS FILE EXISTS TO KEEP: no salon without a payment RAZORPAY
// confirmed. The browser's word is never enough - its handler can be faked in
// a console. So `confirm` fetches the payment from Razorpay with Crayora's
// secret key (status captured, the order we created, the plan's amount) and
// only then tells the database, which checks order and amount again against
// what IT recorded, and creates the salon - in `setup`, never active.
//
// Crayora's own Razorpay account: this is Crayora's subscription revenue, not
// customer money, so the closed-loop rule (RULES 8) is untouched - customer
// money still settles only into each salon's own account.
//
// NOTHING here logs a phone, a code, a token, a key or a session id.

import { createOrder, fetchPayment, verifyWebhook, type RazorpayCreds } from '../_shared/razorpay.ts';
import { platformCreds, tfSend, tfValidate } from '../_shared/two-factor.ts';
import { admin, alert, clientAddress, json, serve } from '../_shared/runtime.ts';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const CODE = /^[0-9]{4,8}$/;
const TOKEN = /^[A-Za-z0-9_-]{43}$/;
const MAX_BODY = 750_000;

const DEFAULT_ORIGINS = [
  'https://craysalon.crayoratech.workers.dev',
  'http://127.0.0.1:8787',
  'http://localhost:8787',
];

function allowedOrigins(): string[] {
  const v = Deno.env.get('SIGNUP_ALLOWED_ORIGINS');
  return v ? v.split(',').map((s) => s.trim()).filter(Boolean) : DEFAULT_ORIGINS;
}

function cors(req: Request, res: Response): Response {
  const origin = req.headers.get('origin');
  if (origin && allowedOrigins().includes(origin)) {
    res.headers.set('Access-Control-Allow-Origin', origin);
    res.headers.set('Vary', 'Origin');
    res.headers.set('Access-Control-Allow-Methods', 'POST, OPTIONS');
    res.headers.set('Access-Control-Allow-Headers', 'content-type, x-trace-id, apikey, authorization, x-client-info');
    res.headers.set('Access-Control-Max-Age', '600');
  }
  return res;
}

/** Crayora's subscription account. Live keys replace the test ones at launch. */
function crayoraRazorpay(): RazorpayCreds | null {
  const keyId = Deno.env.get('CRAYORA_RAZORPAY_KEY_ID');
  const keySecret = Deno.env.get('CRAYORA_RAZORPAY_KEY_SECRET');
  if (!keyId || !keySecret) return null;
  return { keyId, keySecret, webhookSecret: null };
}

function b64url(bytes: Uint8Array): string {
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
}

/** sha256(token) as PostgREST's bytea literal. The token itself is never stored. */
async function tokenHash(token: string): Promise<string> {
  const d = new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(token)));
  return '\\x' + [...d].map((b) => b.toString(16).padStart(2, '0')).join('');
}

type Body = Record<string, unknown>;
const str = (v: unknown) => (typeof v === 'string' ? v : '');

serve('signup', 'salon-signup', async (req) => {
  if (req.method === 'OPTIONS') return cors(req, new Response(null, { status: 204 }));
  if (req.method !== 'POST') return cors(req, json(405, { error: 'method_not_allowed' }));

  const raw = await req.text();
  if (raw.length > MAX_BODY) return cors(req, json(413, { error: 'too_large' }));
  let body: Body;
  try {
    body = JSON.parse(raw);
  } catch {
    return cors(req, json(400, { error: 'invalid_request' }));
  }

  const res = await handle(req, body);
  return cors(req, res);
});

async function handle(req: Request, body: Body): Promise<Response> {
  const db = admin();
  const action = str(body.action);

  // ---- the price list ----------------------------------------------------
  if (action === 'plans') {
    const { data, error } = await db.rpc('plan_catalogue');
    if (error) return json(500, { error: 'internal' });
    return json(200, { plans: data });
  }

  // ---- 1. phone -----------------------------------------------------------
  if (action === 'otp_send') {
    const phone = str(body.phone);
    const { data: begin, error } = await db.rpc('signup_otp_begin', {
      p_phone: phone,
      p_caller: clientAddress(req),
    });
    if (error) return json(500, { error: 'internal' });
    if (!begin?.ok) {
      return begin?.reason === 'rate_limited'
        ? json(429, { error: 'rate_limited' })
        : json(400, { error: 'invalid_phone' });
    }
    const creds = platformCreds();
    if (!creds) {
      await alert('signup_otp_no_sender');
      return json(503, { error: 'send_unavailable' });
    }
    const sent = await tfSend(creds, begin.mobile);
    if (!sent.ok) {
      await alert('signup_otp_send_failed', { reason: sent.reason });
      return json(502, { error: 'send_failed' });
    }
    const { data: challengeId, error: recErr } = await db.rpc('signup_otp_record', {
      p_phone: phone,
      p_verification_id: sent.verificationId,
    });
    if (recErr || !challengeId) return json(500, { error: 'internal' });
    return json(200, { challenge_id: challengeId, expires_in: sent.timeoutSeconds });
  }

  if (action === 'otp_verify') {
    const challengeId = str(body.challenge_id);
    const phone = str(body.phone);
    const code = str(body.code);
    if (!UUID.test(challengeId)) return json(400, { error: 'expired' });
    if (!CODE.test(code)) return json(400, { error: 'wrong_code' });

    // Count the attempt BEFORE checking, so a failure is always charged.
    const { data: att } = await db.rpc('signup_otp_attempt', { p_challenge_id: challengeId });
    if (!att?.ok) return json(400, { error: att?.reason ?? 'expired' });

    const creds = platformCreds();
    if (!creds) return json(503, { error: 'verify_unavailable' });
    const checked = await tfValidate(creds, att.verification_id, code);
    if (!checked.ok) {
      console.log(JSON.stringify({ signup_verify_failed: checked.reason }));
      return checked.expired
        ? json(400, { error: 'expired' })
        : json(400, { error: 'wrong_code', attempts_left: att.attempts_left });
    }

    const token = b64url(crypto.getRandomValues(new Uint8Array(32)));
    const { data: done, error } = await db.rpc('signup_otp_complete', {
      p_challenge_id: challengeId,
      p_phone: phone,
      p_token_hash: await tokenHash(token),
    });
    if (error) return json(500, { error: 'internal' });
    if (!done?.ok) {
      if (done?.reason === 'already_owner') return json(409, { error: 'already_owner' });
      return json(400, { error: 'expired' });
    }
    return json(200, { application_id: done.application_id, token, resumed: done.resumed });
  }

  // ---- everything after: the application, behind its token ---------------
  const id = str(body.application_id);
  const token = str(body.token);
  if (!UUID.test(id) || !TOKEN.test(token)) return json(401, { error: 'not_found' });
  const th = await tokenHash(token);

  if (action === 'load') {
    const { data, error } = await db.rpc('signup_load', { p_id: id, p_token_hash: th });
    if (error) return json(500, { error: 'internal' });
    if (!data?.ok) return json(401, { error: 'not_found' });
    return json(200, data);
  }

  if (action === 'save') {
    const plan = body.plan == null ? null : str(body.plan);
    const { data, error } = await db.rpc('signup_save', {
      p_id: id,
      p_token_hash: th,
      p_plan: plan,
      p_data: body.data ?? {},
    });
    if (error) return json(500, { error: 'internal' });
    if (!data?.ok) {
      const status = data?.reason === 'not_found' ? 401 : data?.reason === 'too_large' ? 413 : 409;
      return json(status, { error: data?.reason ?? 'internal' });
    }
    return json(200, data);
  }

  if (action === 'checkout') {
    const { data: co, error } = await db.rpc('signup_checkout', { p_id: id, p_token_hash: th });
    if (error) return json(500, { error: 'internal' });
    if (!co?.ok) {
      if (co?.reason === 'incomplete') return json(422, { error: 'incomplete', missing: co.missing });
      if (co?.reason === 'already_paid') return json(409, { error: 'already_paid' });
      return json(401, { error: 'not_found' });
    }
    const rzp = crayoraRazorpay();
    if (!rzp) {
      await alert('signup_no_razorpay_account');
      return json(503, { error: 'payments_unavailable' });
    }

    let orderId: string | null = co.existing_order_id ?? null;
    if (!orderId) {
      const made = await createOrder(rzp, {
        amountPaise: Number(co.amount_paise),
        receipt: id,
        notes: { application_id: id, plan: co.plan, kind: 'cray_salon_subscription' },
      });
      if (!made.ok) {
        await alert('signup_order_failed', { reason: made.reason });
        return json(502, { error: 'payments_unavailable' });
      }
      orderId = made.orderId;
      const { data: rec, error: recErr } = await db.rpc('signup_order_recorded', {
        p_id: id,
        p_token_hash: th,
        p_order_id: orderId,
        p_amount_paise: Number(co.amount_paise),
      });
      if (recErr || !rec?.ok) return json(500, { error: 'internal' });
    }

    return json(200, {
      key_id: rzp.keyId,
      order_id: orderId,
      amount_paise: Number(co.amount_paise),
      currency: 'INR',
      plan: co.plan,
      plan_name: co.plan_name,
      prefill: { name: co.owner_name, email: co.owner_email, contact: co.owner_phone },
      salon_name: co.salon_name,
    });
  }

  if (action === 'confirm') {
    const loaded = await db.rpc('signup_load', { p_id: id, p_token_hash: th });
    if (loaded.error) return json(500, { error: 'internal' });
    const app = loaded.data;
    if (!app?.ok) return json(401, { error: 'not_found' });
    if (app.status === 'provisioned') {
      return json(200, { status: 'provisioned', join_code: app.join_code });
    }

    const rzp = crayoraRazorpay();
    if (!rzp) return json(503, { error: 'payments_unavailable' });

    // Which order? The one the DATABASE recorded for this application -
    // never one the browser names.
    const { data: co } = await db.rpc('signup_checkout', { p_id: id, p_token_hash: th });
    const orderId: string | null = co?.existing_order_id ?? null;

    let paymentId = str(body.razorpay_payment_id);
    const signature = str(body.razorpay_signature);

    if (paymentId && signature && orderId) {
      // Razorpay's checkout signature: HMAC(order_id|payment_id, key secret).
      // A forged handler fails here - but it is the fetch below that decides.
      const good = await verifyWebhook(rzp.keySecret, `${orderId}|${paymentId}`, signature);
      if (!good) {
        await alert('signup_bad_signature', { application: id });
        return json(400, { error: 'payment_not_verified' });
      }
    }

    if (!paymentId && orderId) {
      // "I paid but the page closed": ask Razorpay for this order's payments.
      paymentId = (await capturedPaymentFor(rzp, orderId)) ?? '';
    }
    if (!paymentId || !orderId) {
      return json(202, { status: app.status, paid: false });
    }

    let p = await fetchPayment(rzp, paymentId);
    if (p.ok && p.status === 'authorized') {
      // Orders are created with auto-capture; an authorised payment that has
      // not captured yet is captured here rather than left in limbo.
      await capture(rzp, paymentId, p.amountPaise);
      p = await fetchPayment(rzp, paymentId);
    }
    if (!p.ok) return json(502, { error: 'payments_unavailable' });
    if (p.status !== 'captured' || p.orderId !== orderId) {
      return json(202, { status: app.status, paid: false });
    }

    const { data: done, error } = await db.rpc('signup_payment_confirmed', {
      p_id: id,
      p_order_id: orderId,
      p_payment_id: paymentId,
      p_amount_paise: p.amountPaise,
    });
    if (error || !done?.ok) {
      // Money Razorpay says was captured, that the database would not accept.
      // A person must look - and refund if it was a duplicate.
      await alert('signup_payment_unmatched', { application: id, reason: done?.reason ?? 'rpc_error' });
      return json(409, { error: done?.reason ?? 'internal' });
    }
    if (!done.provisioned) {
      await alert('signup_paid_not_provisioned', { application: id });
      return json(200, { status: 'paid', paid: true });
    }
    return json(200, { status: 'provisioned', paid: true, join_code: done.join_code });
  }

  return json(400, { error: 'unknown_action' });
}

async function capturedPaymentFor(creds: RazorpayCreds, orderId: string): Promise<string | null> {
  if (!/^order_[A-Za-z0-9]+$/.test(orderId)) return null;
  try {
    const r = await fetch(`https://api.razorpay.com/v1/orders/${orderId}/payments`, {
      headers: { Authorization: `Basic ${btoa(`${creds.keyId}:${creds.keySecret}`)}` },
      signal: AbortSignal.timeout(15000),
    });
    if (!r.ok) return null;
    const body = (await r.json()) as { items?: { id?: string; status?: string }[] };
    const hit = body.items?.find((i) => i.status === 'captured' || i.status === 'authorized');
    return hit?.id ?? null;
  } catch {
    return null;
  }
}

async function capture(creds: RazorpayCreds, paymentId: string, amountPaise: number): Promise<void> {
  try {
    await fetch(`https://api.razorpay.com/v1/payments/${paymentId}/capture`, {
      method: 'POST',
      headers: {
        Authorization: `Basic ${btoa(`${creds.keyId}:${creds.keySecret}`)}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ amount: amountPaise, currency: 'INR' }),
      signal: AbortSignal.timeout(15000),
    });
  } catch {
    // The re-fetch decides; a capture that did not land leaves it unpaid.
  }
}
