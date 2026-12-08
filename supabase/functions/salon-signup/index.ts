// salon-signup (ADR-43, 0123)
//
// The public salon-signup page's one backend. Runs with no login: the owner
// proves their phone by OTP, then holds a random token for their application.
//
//   POST { action: 'plans' }
//   POST { action: 'otp_send',   phone, turnstile? }             -> { challenge_id, expires_in }
//   POST { action: 'otp_verify', challenge_id, phone, code,
//          name?, city? }                                        -> { application_id, token, needs_profile }
//                                                                   or { admin: true, console_url }
//   POST { action: 'unsubscribe', t }                            (no login: the link's token)
//   POST { action: 'load',     application_id, token }
//   POST { action: 'profile',  application_id, token, name, city }
//   POST { action: 'logout',   application_id, token }
//   POST { action: 'delete',   application_id, token }           (unpaid only; 0137)
//   POST { action: 'save',     application_id, token, plan, data }
//   POST { action: 'gateway_save', application_id, token, provider,
//          key_id, key_secret, webhook_secret }                  (checked with Razorpay first)
//   POST { action: 'gateway_interest', application_id, token, provider }
//   POST { action: 'quote',    application_id, token, cycle?, coupon? }
//                                                                -> the price, no order (0138)
//   POST { action: 'checkout', application_id, token, cycle?, coupon? }
//                                                                -> Razorpay order
//   POST { action: 'confirm',  application_id, token,
//          razorpay_order_id?, razorpay_payment_id?, razorpay_signature? }
//
// 0124 (ADR-44): the application is the owner's ACCOUNT. One login page serves
// new owners (name, number, city), returning owners (number) and Crayora's
// operators - whose number, after the OTP, only earns a redirect to the
// console's own login. Nothing here can sign anyone in to the console.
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

import { checkKeys, createOrder, fetchPayment, verifyWebhook, type RazorpayCreds } from '../_shared/razorpay.ts';
import { platformCreds, tfSend, tfValidate } from '../_shared/two-factor.ts';
import {
  ACCOUNT,
  IFSC,
  fetchValidation,
  lookupIfsc,
  normaliseAccount,
  normaliseIfsc,
  startPennyDrop,
  type Begin,
} from '../_shared/bank.ts';
import { admin, alert, clientAddress, json, serve } from '../_shared/runtime.ts';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const CODE = /^[0-9]{4,8}$/;
const TOKEN = /^[A-Za-z0-9_-]{43}$/;
const MAX_BODY = 750_000;

const DEFAULT_ORIGINS = [
  'https://craysalon.app',
  // The site's first address. It now redirects to the domain, so no page is
  // served from it; kept for a tab opened before the move.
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

const CONSOLE_URL = Deno.env.get('CONSOLE_URL') || 'https://craysalon-console.crayoratech.workers.dev';

/**
 * Cloudflare Turnstile, when TURNSTILE_SECRET_KEY is set: every OTP is an SMS
 * Crayora pays for, from a public page, so a bot that can press "send code"
 * can spend money (SMS pumping). Without the secret it is skipped - the rate
 * limits in signup_otp_begin still hold.
 */
async function humanEnough(token: string, ip: string): Promise<boolean> {
  const secret = Deno.env.get('TURNSTILE_SECRET_KEY');
  if (!secret) return true;
  if (!token || token.length > 4096) return false;
  try {
    const form = new FormData();
    form.set('secret', secret);
    form.set('response', token);
    if (ip && ip !== 'unknown') form.set('remoteip', ip);
    const r = await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify', {
      method: 'POST',
      body: form,
      signal: AbortSignal.timeout(8000),
    });
    const body = (await r.json()) as { success?: boolean };
    return body.success === true;
  } catch {
    // Cloudflare unreachable: do not lock every owner out over it. The rate
    // limits still apply.
    return true;
  }
}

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
    if (!(await humanEnough(str(body.turnstile), clientAddress(req)))) {
      return json(403, { error: 'challenge_failed' });
    }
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
      p_name: str(body.name).slice(0, 80) || null,
      p_city: str(body.city).slice(0, 60) || null,
    });
    if (error) return json(500, { error: 'internal' });
    if (!done?.ok) {
      if (done?.reason === 'already_owner') return json(409, { error: 'already_owner' });
      return json(400, { error: 'expired' });
    }
    // A Crayora operator: told where their login is. No token was issued and
    // none is returned - the console asks for its own password and authenticator.
    if (done.admin) return json(200, { admin: true, console_url: CONSOLE_URL });
    return json(200, {
      application_id: done.application_id,
      token,
      resumed: done.resumed,
      needs_profile: done.needs_profile,
    });
  }

  // ---- "stop these reminders": the link's own token, no login ------------
  if (action === 'unsubscribe') {
    const t = str(body.t);
    if (!UUID.test(t)) return json(400, { error: 'not_found' });
    const { data, error } = await db.rpc('signup_unsubscribe', { p_token: t });
    if (error) return json(500, { error: 'internal' });
    return data?.ok ? json(200, { ok: true }) : json(404, { error: 'not_found' });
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
    // The salon's Razorpay webhook address: shown to its own owner, who must
    // paste it into their Razorpay dashboard.
    const base = Deno.env.get('SUPABASE_URL') ?? '';
    const { webhook_token: wt, ...rest } = data as Record<string, unknown>;
    return json(200, { ...rest, webhook_url: wt ? `${base}/functions/v1/rzp-webhook/${wt}` : null });
  }

  if (action === 'profile') {
    const { data, error } = await db.rpc('signup_profile', {
      p_id: id,
      p_token_hash: th,
      p_name: str(body.name),
      p_city: str(body.city),
    });
    if (error) return json(500, { error: 'internal' });
    if (!data?.ok) return json(data?.reason === 'not_found' ? 401 : 400, { error: data?.reason ?? 'invalid' });
    return json(200, { ok: true });
  }

  if (action === 'logout') {
    await db.rpc('signup_logout', { p_id: id, p_token_hash: th });
    return json(200, { ok: true });
  }

  // The owner deletes their unfinished application, and with it the Razorpay
  // key, bank account and emails (0137, DPDP s.12). Never once it is paid:
  // that is a salon behind an invoice, and leaving goes through Crayora.
  if (action === 'delete') {
    const { data, error } = await db.rpc('signup_delete', { p_id: id, p_token_hash: th });
    if (error) return json(500, { error: 'internal' });
    if (!data?.ok) return json(data?.reason === 'not_found' ? 401 : 409, { error: data?.reason ?? 'invalid' });
    return json(200, { ok: true });
  }

  // ---- the salon's own Razorpay keys (RULES 8.12, amended by 0124) --------
  //
  // Checked with Razorpay BEFORE they are stored: a typo found now is a
  // five-second fix; found on the salon's first customer it is a lost sale.
  // The values go to Vault through the database and are never returned,
  // logged, or echoed in an error.
  if (action === 'gateway_save') {
    const provider = str(body.provider);
    if (provider !== 'razorpay') return json(400, { error: 'unsupported' });
    const keyId = str(body.key_id).trim();
    const keySecret = str(body.key_secret).trim();
    const webhookSecret = str(body.webhook_secret).trim();
    if (!/^rzp_(live|test)_[A-Za-z0-9]{8,32}$/.test(keyId)) return json(400, { error: 'invalid_key_id' });
    if (keySecret.length < 8 || keySecret.length > 128) return json(400, { error: 'invalid_key_secret' });
    if (webhookSecret.length < 8 || webhookSecret.length > 128) {
      return json(400, { error: 'invalid_webhook_secret' });
    }

    // Is the token still good, and is the salon still not live? Asked before
    // Razorpay is, so a locked salon is not used to test stolen keys.
    const loaded = await db.rpc('signup_load', { p_id: id, p_token_hash: th });
    if (loaded.error) return json(500, { error: 'internal' });
    if (!loaded.data?.ok) return json(401, { error: 'not_found' });
    if (loaded.data.gateway?.locked) return json(409, { error: 'locked' });

    // Only an OTP-verified account reaches this, so it is no open oracle for
    // whether someone's Razorpay keys work.
    const check = await checkKeys(keyId, keySecret);
    if (check === 'bad_credentials') return json(422, { error: 'keys_rejected' });
    if (check === 'unreachable') return json(502, { error: 'razorpay_unreachable' });

    const { data, error } = await db.rpc('signup_gateway_save', {
      p_id: id,
      p_token_hash: th,
      p_provider: 'razorpay',
      p_key_id: keyId,
      p_secret: JSON.stringify({ key_secret: keySecret, webhook_secret: webhookSecret }),
    });
    if (error) return json(500, { error: 'internal' });
    if (!data?.ok) {
      return json(data?.reason === 'locked' ? 409 : data?.reason === 'not_found' ? 401 : 400, {
        error: data?.reason ?? 'invalid',
      });
    }
    return json(200, { ok: true, mode: data.mode, last4: data.last4 });
  }

  // ---- the salon's bank account (0131) ----------------------------------
  //
  // Where the salon's Razorpay settlements go is the owner's own business; we
  // keep it so Crayora knows, and check it with a Re 1 penny drop when
  // RazorpayX is set up. The number is returned only as its last four.
  if (action === 'ifsc') {
    const ifsc = normaliseIfsc(str(body.ifsc));
    if (!IFSC.test(ifsc)) return json(400, { error: 'bad_ifsc' });
    const loaded = await db.rpc('signup_load', { p_id: id, p_token_hash: th });
    if (!loaded.data?.ok) return json(401, { error: 'not_found' });
    const info = await lookupIfsc(ifsc);
    if (info === 'unreachable') return json(502, { error: 'unreachable' });
    if (!info) return json(404, { error: 'unknown_ifsc' });
    return json(200, { ok: true, ...info });
  }

  if (action === 'bank_save') {
    const account = normaliseAccount(str(body.account_number));
    const ifsc = normaliseIfsc(str(body.ifsc));
    if (!ACCOUNT.test(account)) return json(400, { error: 'bad_account' });
    if (!IFSC.test(ifsc)) return json(400, { error: 'bad_ifsc' });
    // The bank's own name for the IFSC, not whatever the page sent.
    const info = await lookupIfsc(ifsc);
    if (info === null) return json(400, { error: 'unknown_ifsc' });
    const { data, error } = await db.rpc('signup_bank_save', {
      p_id: id,
      p_token_hash: th,
      p_holder: str(body.holder_name),
      p_account: account,
      p_ifsc: ifsc,
      p_type: str(body.account_type),
      p_bank_name: info === 'unreachable' ? str(body.bank_name) : info.bank,
      p_branch: info === 'unreachable' ? str(body.branch) : [info.branch, info.city].filter(Boolean).join(', '),
    });
    if (error) return json(500, { error: 'internal' });
    if (!data?.ok) {
      return json(data?.reason === 'locked' ? 409 : data?.reason === 'not_found' ? 401 : 400, {
        error: data?.reason ?? 'invalid',
      });
    }
    await beginPennyDrop(db, String(data.bank_id));
    const fresh = await db.rpc('signup_bank_status', { p_id: id, p_token_hash: th });
    return json(200, { ok: true, bank: fresh.data?.bank ?? data.bank });
  }

  if (action === 'bank_status') {
    const { data, error } = await db.rpc('signup_bank_status', { p_id: id, p_token_hash: th });
    if (error) return json(500, { error: 'internal' });
    if (!data?.ok) return json(401, { error: 'not_found' });
    if (data.bank?.status === 'pending' && data.validation_id) {
      await settleValidation(db, String(data.validation_id));
      const again = await db.rpc('signup_bank_status', { p_id: id, p_token_hash: th });
      return json(200, { ok: true, bank: again.data?.bank ?? data.bank });
    }
    return json(200, { ok: true, bank: data.bank });
  }

  if (action === 'gateway_interest') {
    const { data, error } = await db.rpc('signup_gateway_interest', {
      p_id: id,
      p_token_hash: th,
      p_provider: str(body.provider),
    });
    if (error) return json(500, { error: 'internal' });
    if (!data?.ok) return json(data?.reason === 'not_found' ? 401 : 400, { error: data?.reason ?? 'invalid' });
    return json(200, { ok: true });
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

  // 0138 (ADR-45): monthly or yearly, and a code the owner typed. Both are
  // priced by the database - never by this function, never by the browser.
  const cycle = str(body.cycle) === 'yearly' ? 'yearly' : 'monthly';
  const coupon = str(body.coupon).trim().slice(0, 40) || null;

  if (action === 'quote' || action === 'checkout') {
    const { data: co, error } = await db.rpc('signup_checkout', {
      p_id: id,
      p_token_hash: th,
      p_cycle: cycle,
      p_coupon: coupon,
    });
    if (error) return json(500, { error: 'internal' });
    if (!co?.ok) {
      if (co?.reason === 'incomplete') return json(422, { error: 'incomplete', missing: co.missing });
      if (co?.reason === 'already_paid') return json(409, { error: 'already_paid' });
      if (co?.reason === 'coupon') {
        return json(422, {
          error: 'coupon',
          coupon_error: co.coupon_error,
          plans: co.plans ?? null,
          cycles: co.cycles ?? null,
        });
      }
      if (co?.reason === 'bad_cycle' || co?.reason === 'no_plan') return json(400, { error: co.reason });
      return json(401, { error: 'not_found' });
    }

    const price = {
      plan: co.plan,
      plan_name: co.plan_name,
      cycle: co.cycle,
      months: co.months,
      monthly_price_paise: Number(co.monthly_price_paise),
      full_price_paise: Number(co.full_price_paise),
      list_price_paise: Number(co.list_price_paise),
      discount_paise: Number(co.discount_paise),
      amount_paise: Number(co.amount_paise),
      trial_days: co.trial_days ?? null,
      bonus_days: co.bonus_days ?? null,
      coupon: co.coupon ?? null,
    };
    if (action === 'quote') return json(200, price);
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
        notes: {
          application_id: id,
          plan: co.plan,
          cycle: co.cycle,
          coupon: co.coupon?.code ?? '',
          kind: 'cray_salon_subscription',
        },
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
        p_cycle: cycle,
        p_coupon: coupon,
      });
      if (recErr || !rec?.ok) {
        // The code ran out between the quote and the order (another salon
        // took the last use): say so, so the page can ask again.
        if (rec?.reason === 'coupon') return json(422, { error: 'coupon', coupon_error: rec.coupon_error });
        return json(500, { error: 'internal' });
      }
    }

    return json(200, {
      ...price,
      key_id: rzp.keyId,
      order_id: orderId,
      currency: 'INR',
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

/** Starts the Re 1 check if RazorpayX is configured; says why not if it is not. */
async function beginPennyDrop(db: ReturnType<typeof admin>, bankId: string): Promise<void> {
  const rzp = crayoraRazorpay();
  const xAccount = Deno.env.get('RAZORPAYX_ACCOUNT_NUMBER')?.trim();
  const { data: b } = await db.rpc('bank_validation_begin', { p_bank_id: bankId });
  if (!b?.ok) return;
  if (!rzp || !xAccount) {
    await db.rpc('bank_validation_unavailable', {
      p_bank_id: bankId,
      p_reason: 'automatic check is not set up yet - Crayora will verify this account by hand',
    });
    return;
  }
  const started = await startPennyDrop(rzp, xAccount, b as Begin);
  if (!started.ok) {
    await db.rpc('bank_validation_unavailable', { p_bank_id: bankId, p_reason: started.reason });
    await alert('bank_penny_drop_unavailable', { reason: started.reason.slice(0, 60) });
    return;
  }
  await db.rpc('bank_validation_started', {
    p_bank_id: bankId,
    p_contact_id: started.contactId,
    p_fund_account_id: started.fundAccountId,
    p_validation_id: started.validationId,
  });
}

/** Asks Razorpay how the Re 1 went, for when the webhook has not said yet. */
async function settleValidation(db: ReturnType<typeof admin>, validationId: string): Promise<void> {
  const rzp = crayoraRazorpay();
  if (!rzp) return;
  const v = await fetchValidation(rzp, validationId);
  if (!v) return;
  await db.rpc('bank_validation_result', {
    p_validation_id: validationId,
    p_status: v.status,
    p_account_status: v.accountStatus,
    p_registered_name: v.registeredName,
    p_score: v.score,
    p_utr: v.utr,
    p_reason: v.reason,
  });
}
