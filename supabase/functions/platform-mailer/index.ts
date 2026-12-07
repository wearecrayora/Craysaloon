// platform-mailer (0124, ADR-44)
//
// Sends the platform's own email: Crayora's alerts about applications, and an
// owner's emails about theirs. The craysalon-cron Worker calls it every minute.
//
//   POST { limit? }   (service key only)
//     -> { configured: false }       neither CF_EMAIL_API_TOKEN nor GMAIL_APP_PASSWORD
//     -> { claimed, sent, failed }
//
// What to send, to whom and when is decided in the database (platform_emails,
// mail_claim). This turns each row into words (_shared/emails.ts) and hands it
// over TLS on port 465 to Cloudflare Email Sending, from hello@craysalon.app -
// or, while that token is not set, to Crayora's Gmail (_shared/smtp.ts).
//
// Until one of the two secrets is set, it claims NOTHING: the rows wait, queued, and
// go out the first minute after it is. Nothing is lost by setting it late.
//
// NOTHING here logs an address, a subject or a body - kinds and SMTP codes only.

import { render, DEFAULT_LINKS } from '../_shared/emails.ts';
import { mailCreds, SmtpError, SmtpSession } from '../_shared/smtp.ts';
import { admin, alert, json, serve } from '../_shared/runtime.ts';

type Row = { id: string; kind: string; to: string; params: Record<string, unknown>; attempt: number };

const LINKS = {
  site: Deno.env.get('SITE_URL') || DEFAULT_LINKS.site,
  console: Deno.env.get('CONSOLE_URL') || DEFAULT_LINKS.console,
};

serve('mail', 'platform-mailer', async (req) => {
  if (req.method !== 'POST') return json(405, { error: 'method_not_allowed' });

  // Service key only: this reads every applicant's email address.
  const auth = req.headers.get('Authorization') ?? '';
  const secret = Deno.env.get('CRAY_SECRET_KEY') ?? Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!secret || auth !== `Bearer ${secret}`) return json(401, { error: 'unauthenticated' });

  let limit = 20;
  try {
    const body = await req.json();
    if (Number.isInteger(body?.limit)) limit = Math.min(Math.max(body.limit, 1), 50);
  } catch {
    // An empty body is fine.
  }

  const creds = mailCreds();
  if (!creds) return json(200, { configured: false });

  const db = admin();
  const { data, error } = await db.rpc('mail_claim', { p_limit: limit });
  if (error) {
    await alert('mail_claim_failed');
    return json(500, { error: 'internal' });
  }
  const rows = (data ?? []) as Row[];
  if (rows.length === 0) return json(200, { claimed: 0 });

  let session: SmtpSession | null = null;
  let sent = 0;
  let failed = 0;

  // Log in once, up front. A refused login is the token or app password, not
  // any one email: stop the whole batch rather than retry it row by row (Gmail locks
  // an account that keeps failing). The rows' leases run out in five minutes
  // and they are claimed again - nothing is marked failed for it.
  try {
    session = await SmtpSession.open(creds);
  } catch (e) {
    const code = e instanceof SmtpError ? e.code : 0;
    await alert(code === 534 || code === 535 || code === 530 ? 'mail_auth_failed' : 'mail_connect_failed', {
      code,
    });
    return json(503, { error: 'smtp_unavailable', code });
  }

  for (const row of rows) {
    let ok = false;
    let reason = '';
    try {
      const mail = render(row.kind, row.params ?? {}, LINKS);
      // One reconnect per message at most: Gmail drops idle connections.
      for (let tries = 0; tries < 2 && !ok; tries++) {
        try {
          session ??= await SmtpSession.open(creds);
          // A customer's email (0132) carries the salon's name and reply-to.
          await session.send({ to: row.to, ...mail });
          ok = true;
        } catch (e) {
          if (e instanceof SmtpError && e.code >= 400) {
            // The server answered and refused: a fresh connection will not
            // change its mind. Reset for the next message and stop here.
            reason = e.permanent ? `permanent:smtp_${e.code}` : `smtp_${e.code}`;
            try {
              await session?.reset();
            } catch {
              session?.close();
              session = null;
            }
            break;
          }
          // Connection-level: drop it and try once more on a new one.
          reason = e instanceof SmtpError ? e.message : 'network';
          session?.close();
          session = null;
        }
      }
    } catch (e) {
      // render() threw: a kind with no template. A person must look.
      reason = e instanceof Error ? e.message.slice(0, 120) : 'render';
    }

    await db.rpc('mail_done', { p_id: row.id, p_ok: ok, p_error: ok ? null : reason });
    if (ok) {
      sent++;
    } else {
      failed++;
      // An authentication failure is the app password: alert loudly.
      await alert('mail_send_failed', { kind: row.kind, reason: reason.slice(0, 60), attempt: row.attempt });
    }
  }

  await session?.quit();
  console.log(JSON.stringify({ mail_claimed: rows.length, sent, failed }));
  return json(200, { claimed: rows.length, sent, failed });
});
