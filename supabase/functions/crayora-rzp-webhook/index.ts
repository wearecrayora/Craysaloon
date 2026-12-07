// crayora-rzp-webhook (0131)
//
// Razorpay telling CRAYORA about Crayora's own account: subscription payments
// (the website's first month, renewal payment links), refunds, disputes,
// settlements, downtime, and the Re 1 bank checks. Never customer money - a
// salon's customers pay into the salon's own account, through rzp-webhook.
//
// Built as suspiciously as the salon one:
//   1. The signature is checked with CRAYORA_RAZORPAY_WEBHOOK_SECRET over the
//      raw bytes. An unsigned or mis-signed call is dropped unread.
//   2. Every event is filed once (crayora_razorpay_events, on Razorpay's event
//      id) and handled once; one that failed to be handled is handled again
//      when Razorpay retries.
//   3. Money is never taken from the body. A paid link is re-read from
//      Razorpay's API; a captured payment is fetched by its id; the database
//      then checks the amount against what was asked.
//
// Events and what they do:
//   payment_link.paid                 -> renewal recorded, period extended,
//                                        Crayora's invoice emailed to the owner
//   payment_link.partially_paid/expired/cancelled -> the link's status
//   order.paid, payment.captured      -> the website's first month, if the
//                                        page closed before it could confirm
//   fund_account.validation.*         -> the bank account's Re 1 result
//   everything else                   -> filed, and emailed to Crayora (and the
//                                        owner, for a failed payment or refund)

import { fetchValidation, readValidation } from '../_shared/bank.ts';
import { fetchPayment, verifyWebhook, type RazorpayCreds } from '../_shared/razorpay.ts';
import { admin, alert, json, serve } from '../_shared/runtime.ts';

const MAX_BODY = 512_000;

function crayoraRazorpay(): RazorpayCreds | null {
  const keyId = Deno.env.get('CRAYORA_RAZORPAY_KEY_ID');
  const keySecret = Deno.env.get('CRAYORA_RAZORPAY_KEY_SECRET');
  if (!keyId || !keySecret) return null;
  return { keyId, keySecret, webhookSecret: null };
}

type Json = Record<string, unknown>;
const obj = (v: unknown): Json => (v && typeof v === 'object' ? (v as Json) : {});
const s = (v: unknown) => (typeof v === 'string' ? v : '');

serve('payments', 'crayora-rzp-webhook', async (req) => {
  if (req.method !== 'POST') return json(405, { error: 'method_not_allowed' });

  const secret = Deno.env.get('CRAYORA_RAZORPAY_WEBHOOK_SECRET');
  if (!secret) {
    await alert('crayora_webhook_no_secret');
    return json(503, { error: 'not_verifiable' });
  }
  const signature = req.headers.get('x-razorpay-signature');
  if (!signature) return json(401, { error: 'unsigned' });

  const raw = await req.text();
  if (raw.length > MAX_BODY) return json(413, { error: 'too_large' });
  if (!(await verifyWebhook(secret, raw, signature))) {
    await alert('crayora_webhook_bad_signature');
    return json(401, { error: 'bad_signature' });
  }

  let payload: Json;
  try {
    payload = JSON.parse(raw);
  } catch {
    return json(400, { error: 'invalid_request' });
  }
  const event = s(payload.event);
  // Razorpay's own id for the event; a replay carries the same one.
  const eventId = req.headers.get('x-razorpay-event-id') || `${event}:${s(payload.created_at)}:${raw.length}`;

  const db = admin();
  const { data: rec, error } = await db.rpc('crayora_rzp_record', { p_event_id: eventId, p_payload: payload });
  if (error || !rec?.ok) {
    await alert('crayora_webhook_record_failed');
    return json(500, { error: 'internal' });
  }
  if (!rec.fresh) return json(200, { ok: true, duplicate: true });

  let outcome = 'logged';
  try {
    outcome = await handle(db, event, payload, rec as Json);
  } catch (e) {
    outcome = `error:${e instanceof Error ? e.message.slice(0, 80) : 'unknown'}`;
  }
  await db.rpc('crayora_rzp_outcome', { p_id: rec.id, p_outcome: outcome });
  if (outcome.startsWith('error:')) {
    await alert('crayora_webhook_failed', { event, outcome: outcome.slice(0, 60) });
    // A 500 makes Razorpay retry, and the event is handled again.
    return json(500, { error: 'retry' });
  }
  return json(200, { ok: true, outcome });
});

async function handle(db: ReturnType<typeof admin>, event: string, payload: Json, rec: Json): Promise<string> {
  const p = obj(payload.payload);
  const rzp = crayoraRazorpay();

  if (event === 'payment_link.paid') {
    const link = obj(obj(p.payment_link).entity);
    const linkId = s(link.id);
    if (!rzp) throw new Error('no_razorpay_keys');
    // The link as Razorpay holds it - its status, what was paid, and by which payment.
    const r = await fetch(`https://api.razorpay.com/v1/payment_links/${encodeURIComponent(linkId)}`, {
      headers: { Authorization: `Basic ${btoa(`${rzp.keyId}:${rzp.keySecret}`)}` },
      signal: AbortSignal.timeout(15000),
    });
    if (!r.ok) throw new Error(`link_fetch_${r.status}`);
    const live = (await r.json()) as Json;
    if (s(live.status) !== 'paid') return 'link_not_paid';
    const pays = (Array.isArray(live.payments) ? live.payments : []) as Json[];
    const paid = pays.find((x) => s(x.status) === 'captured') ?? pays[0];
    const paymentId = s(paid?.payment_id) || s(obj(obj(p.payment).entity).id);
    const fetched = await fetchPayment(rzp, paymentId);
    if (!fetched.ok) throw new Error(fetched.reason);
    if (fetched.status !== 'captured') return 'payment_not_captured';
    const { data, error } = await db.rpc('crayora_link_paid', {
      p_link_id: linkId,
      p_payment_id: paymentId,
      p_amount: fetched.amountPaise,
    });
    if (error) throw new Error('link_paid_rpc');
    if (!data?.ok) {
      await alert('crayora_link_not_credited', { reason: s(data?.reason) });
      return `refused:${s(data?.reason)}`;
    }
    return data.already ? 'link_already_paid' : 'renewed';
  }

  if (event === 'payment_link.partially_paid' || event === 'payment_link.expired' || event === 'payment_link.cancelled') {
    const linkId = s(obj(obj(p.payment_link).entity).id);
    await db.rpc('crayora_link_status', { p_link_id: linkId, p_status: event.split('.')[1] });
    await db.rpc('crayora_rzp_notify', { p_id: rec.id });
    return `link_${event.split('.')[1]}`;
  }

  if ((event === 'order.paid' || event === 'payment.captured') && rec.application_id) {
    const pay = obj(obj(p.payment).entity);
    const notes = obj(pay.notes);
    if (s(notes.kind) !== 'cray_salon_subscription') return 'not_a_signup';
    if (!rzp) throw new Error('no_razorpay_keys');
    const fetched = await fetchPayment(rzp, s(pay.id));
    if (!fetched.ok) throw new Error(fetched.reason);
    if (fetched.status !== 'captured' || !fetched.orderId) return 'payment_not_captured';
    const { data, error } = await db.rpc('signup_payment_confirmed', {
      p_id: rec.application_id,
      p_order_id: fetched.orderId,
      p_payment_id: s(pay.id),
      p_amount_paise: fetched.amountPaise,
    });
    if (error) throw new Error('signup_confirm_rpc');
    if (!data?.ok) {
      await alert('signup_payment_unmatched', { application: s(rec.application_id), reason: s(data?.reason) });
      return `refused:${s(data?.reason)}`;
    }
    return data.provisioned ? 'signup_provisioned' : 'signup_paid';
  }

  if (event.startsWith('fund_account.validation.')) {
    const entity = obj(obj(p['fund_account.validation'] ?? p.fund_account_validation).entity);
    const id = s(entity.id);
    // Razorpay's API, not the body, says how the Re 1 went.
    const v = (rzp ? await fetchValidation(rzp, id) : null) ?? readValidation(entity);
    const { data } = await db.rpc('bank_validation_result', {
      p_validation_id: id,
      p_status: v.status,
      p_account_status: v.accountStatus,
      p_registered_name: v.registeredName,
      p_score: v.score,
      p_utr: v.utr,
      p_reason: v.reason,
    });
    return `bank_${s(data?.status) || 'unknown'}`;
  }

  // Everything else: filed above, and the right people told.
  const { error } = await db.rpc('crayora_rzp_notify', { p_id: rec.id });
  if (error) throw new Error('notify_rpc');
  return 'notified';
}
