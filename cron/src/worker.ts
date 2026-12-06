// craysalon-cron: every minute, ask the dispatcher to send each active salon's
// queue (migration 0100; wrangler.jsonc says why this lives on Cloudflare).
//
// What it sends is decided in the database and the Edge Function - this is only
// the clock. Overlapping ticks are safe: a claim is a five-minute lease (0100),
// so a slow tick and the next one never send the same message twice.
//
// It logs COUNTS and salon ids only - never a message body or a recipient.

interface Env {
  SUPABASE_URL: string;
  CRAY_SECRET_KEY: string;
}

interface ScheduledController {
  scheduledTime: number;
}

// Salons dispatched per tick. On Workers Paid (since 13 Oct 2026) a single
// invocation may make thousands of outbound requests; the Free plan's 50 is
// what this used to be sized for (40). Past this many salons, each tick takes
// the next slice in turn, so every salon is still served - once every
// ceil(n / PER_TICK) minutes - instead of the tick failing outright.
const PER_TICK = 200;

// The batch per salon per tick. A minute cadence needs no big batches, and a
// small one keeps a tick well inside the lease.
const BATCH = 50;

const LIST_SALONS = 'dispatch_salons';

export default {
  async scheduled(controller: ScheduledController, env: Env): Promise<void> {
    if (!env.SUPABASE_URL || !env.CRAY_SECRET_KEY) {
      // Thrown, not returned: a clock that silently does nothing is the failure
      // this Worker replaced (the GitHub dispatcher, 5-13 Oct 2026).
      throw new Error('SUPABASE_URL or CRAY_SECRET_KEY is not set - nothing is being sent');
    }

    const auth = {
      apikey: env.CRAY_SECRET_KEY,
      Authorization: `Bearer ${env.CRAY_SECRET_KEY}`,
      'Content-Type': 'application/json',
    };

    // The platform's own email (0124): Crayora's alerts about applications and
    // owners' emails about theirs. Its own lease, its own failures - a mail
    // problem never holds up a salon's reminders, and is logged, not thrown.
    const mail = sendPlatformMail(env, auth.Authorization, controller.scheduledTime);

    const list = await fetch(`${env.SUPABASE_URL}/rest/v1/rpc/${LIST_SALONS}`, {
      method: 'POST',
      headers: auth,
      body: '{}',
    });
    if (!list.ok) throw new Error(`dispatch_salons -> HTTP ${list.status}`);
    const salons = (await list.json()) as string[];
    if (salons.length === 0) {
      await mail;
      return;
    }

    const slices = Math.ceil(salons.length / PER_TICK);
    const slice = Math.floor(controller.scheduledTime / 60_000) % slices;
    const mine = salons.slice(slice * PER_TICK, (slice + 1) * PER_TICK);

    const results = await Promise.allSettled(
      mine.map(async (salon) => {
        const res = await fetch(`${env.SUPABASE_URL}/functions/v1/dispatch-notifications`, {
          method: 'POST',
          headers: {
            Authorization: auth.Authorization,
            'Content-Type': 'application/json',
            // Which tick, which salon - the dispatcher's logs carry it.
            'x-trace-id': `cron-${controller.scheduledTime}-${salon.slice(0, 8)}`,
          },
          body: JSON.stringify({ salon_id: salon, limit: BATCH }),
        });
        const text = await res.text();
        if (!res.ok) throw new Error(`${salon} -> HTTP ${res.status}`);
        return { salon, counts: text };
      }),
    );

    await mail;

    let failed = 0;
    for (const r of results) {
      if (r.status === 'fulfilled') {
        // Quiet when there was nothing to do; a line per salon that sent.
        if (!r.value.counts.includes('"claimed":0')) console.log(`${r.value.salon} ${r.value.counts}`);
      } else {
        failed++;
        console.error(String(r.reason instanceof Error ? r.reason.message : r.reason));
      }
    }
    // A failed salon fails the tick, so it shows as an error in the Worker's
    // cron events - and the watchdog (dispatch.yml) goes red if it persists.
    if (failed > 0) throw new Error(`${failed} of ${mine.length} salons failed to dispatch`);
  },
};

/** One call to platform-mailer. Quiet when there was nothing to send. */
async function sendPlatformMail(env: Env, authorization: string, tick: number): Promise<void> {
  try {
    const res = await fetch(`${env.SUPABASE_URL}/functions/v1/platform-mailer`, {
      method: 'POST',
      headers: {
        Authorization: authorization,
        'Content-Type': 'application/json',
        'x-trace-id': `cron-${tick}-mail`,
      },
      body: JSON.stringify({ limit: 20 }),
    });
    const text = await res.text();
    if (!res.ok) {
      console.error(`platform-mailer -> HTTP ${res.status} ${text.slice(0, 120)}`);
    } else if (!text.includes('"claimed":0') && !text.includes('"configured":false')) {
      console.log(`mail ${text}`);
    }
  } catch (e) {
    console.error(`platform-mailer unreachable: ${e instanceof Error ? e.message : String(e)}`);
  }
}
