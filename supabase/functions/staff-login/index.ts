// staff-login (0126)
//
// The owner adds a manager or stylist, and the number's holder proves it with
// a 2Factor code - read out to the owner, who types it in. Only "OTP Matched"
// creates the login.
//
//   POST { action: 'send',   name, phone, role }  ->  200 { challenge_id, expires_in }
//                                                  ->  400 { error: <refusal> }
//   POST { action: 'verify', challenge_id, code } ->  200 { ok: true, id, name }
//                                                  ->  400 { error: wrong_code | expired | ... }
//
// The caller's own JWT decides everything about WHO: `send` runs as the
// owner, so the database resolves the salon and refuses anyone who is not its
// owner. `verify` passes the uid from that JWT (checked by Supabase Auth, not
// read from the body), and the challenge is finished only by the session that
// started it.
//
// The order is fixed, as in otp-send: every refusal that needs no SMS comes
// first, THEN money is spent. Nothing here logs a phone, a code or a session id.

import { createClient } from 'jsr:@supabase/supabase-js@2';
import { platformCreds, tfSend, tfValidate } from '../_shared/two-factor.ts';
import { admin, alert, json, serve } from '../_shared/runtime.ts';
import { withCors } from '../_shared/cors.ts';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const CODE = /^[0-9]{4,8}$/;
const REFUSALS = new Set([
  'bad_role', 'name_required', 'salon_unavailable', 'bad_phone', 'plan_limit',
  'number_in_use', 'rate_limited', 'not_found',
]);

const str = (v: unknown) => (typeof v === 'string' ? v : '');

serve('staff', 'staff-login', withCors(async (req) => {
  if (req.method !== 'POST') return json(405, { error: 'method_not_allowed' });

  const authorization = req.headers.get('Authorization') ?? '';
  const jwt = authorization.replace(/^Bearer\s+/i, '');
  if (!jwt) return json(401, { error: 'unauthenticated' });

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json(400, { error: 'invalid_request' });
  }

  const db = admin();
  const action = str(body.action);

  if (action === 'send') {
    // As the owner: their claims decide the salon, and the database refuses a
    // manager, a stylist or a customer.
    const asOwner = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY') ?? Deno.env.get('CRAY_PUBLISHABLE_KEY')!,
      {
        global: { headers: { Authorization: `Bearer ${jwt}` } },
        auth: { autoRefreshToken: false, persistSession: false },
      },
    );
    const { data: begin, error } = await asOwner.rpc('staff_login_begin', {
      p_name: str(body.name).slice(0, 120),
      p_phone: str(body.phone).slice(0, 40),
      p_role: str(body.role),
    });
    if (error) return json(403, { error: 'forbidden' });
    if (!begin?.ok) {
      const reason = REFUSALS.has(begin?.reason) ? begin.reason : 'not_found';
      return json(reason === 'rate_limited' ? 429 : 400, { error: reason, limit: begin?.limit ?? null });
    }

    const creds = platformCreds();
    if (!creds) {
      await alert('staff_otp_no_sender');
      return json(503, { error: 'send_unavailable' });
    }
    const sent = await tfSend(creds, begin.mobile);
    if (!sent.ok) {
      await alert('staff_otp_send_failed', { reason: sent.reason });
      return json(502, { error: 'send_failed' });
    }
    const { data: recorded, error: recErr } = await db.rpc('staff_login_record', {
      p_challenge_id: begin.challenge_id,
      p_verification_id: sent.verificationId,
    });
    if (recErr || recorded !== true) {
      await alert('staff_otp_not_recorded');
      return json(500, { error: 'internal' });
    }
    return json(200, { challenge_id: begin.challenge_id, expires_in: sent.timeoutSeconds });
  }

  if (action === 'verify') {
    const challengeId = str(body.challenge_id);
    const code = str(body.code);
    if (!UUID.test(challengeId)) return json(400, { error: 'expired' });
    if (!CODE.test(code)) return json(400, { error: 'wrong_code' });

    // Who is asking, from the token itself - verified by Supabase Auth.
    const { data: who, error: whoErr } = await db.auth.getUser(jwt);
    if (whoErr || !who?.user?.id) return json(401, { error: 'unauthenticated' });
    const actor = who.user.id;

    // Count the attempt BEFORE checking, so a failure is always charged.
    const { data: att } = await db.rpc('staff_login_attempt', {
      p_challenge_id: challengeId,
      p_actor: actor,
    });
    if (!att?.ok) return json(400, { error: att?.reason ?? 'expired' });

    const creds = platformCreds();
    if (!creds) return json(503, { error: 'verify_unavailable' });
    const checked = await tfValidate(creds, att.verification_id, code);
    if (!checked.ok) {
      console.log(JSON.stringify({ staff_verify_failed: checked.reason }));
      return checked.expired
        ? json(400, { error: 'expired' })
        : json(400, { error: 'wrong_code', attempts_left: att.attempts_left });
    }

    const { data: done, error } = await db.rpc('staff_login_complete', {
      p_challenge_id: challengeId,
      p_actor: actor,
    });
    if (error || !done) {
      await alert('staff_login_complete_failed');
      return json(500, { error: 'internal' });
    }
    if (!done.ok) {
      const reason = REFUSALS.has(done.reason) || done.reason === 'expired' ? done.reason : 'not_found';
      return json(400, { error: reason, limit: done.limit ?? null });
    }
    return json(200, { ok: true, id: done.id, name: done.name });
  }

  return json(400, { error: 'invalid_request' });
}));
