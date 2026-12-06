// Copy Supabase's ICT logs into ops.ict_logs (Mumbai) and keep 180 days of them
// (CERT-In; migration 0099). Run hourly by .github/workflows/ict-logs.yml.
//
//   node scripts/ops/pull-logs.mjs
//
// Needs SUPABASE_ACCESS_TOKEN, SUPABASE_PROJECT_REF and DATABASE_URL (from the
// environment, or .env locally).
//
// The Management API's `logs` endpoint (ClickHouse SQL over one `logs` table;
// the old per-source `logs.all` was removed on 23 Sep 2026) holds only the
// plan's short window, so each run copies what arrived since the newest row
// already held - capped to the last 23 hours - and the primary key makes any
// overlap a no-op.
//
// WHAT IS KEPT, and why not everything: the pooler logs a line for every
// connection - ~10,000 a day on this project, mostly CI - and 180 days of all
// of it would outgrow the database. So every ACCESS and AUTHENTICATION record
// is kept (API requests, sign-ins and the auth audit trail, PostgREST, Edge
// Functions), and from the database and the poolers only what a security
// review needs: errors, failures, denials, authentication and permission lines.
//
// THE SCHEDULER'S OWN HEARTBEAT IS COUNTED, NOT COPIED (6 Dec 2026). The
// craysalon-cron Worker calls dispatch-notifications and platform-mailer every
// minute, and each tick is 5-7 log lines - ~10,000 rows (~12 MB) a day of
// "POST | 200" from our own key to our own functions, plus the Edge runtime's
// "booted"/"shutdown" lines. That was 97% of the table, and 180 days of it
// (~1.7 GB) would never fit the database: it reached 641 MB in 55 days. So a
// SUCCESSFUL heartbeat call is not copied; instead each complete hour gets one
// `heartbeat_hourly` row per path with the number of calls. A failure on any of
// those paths is still copied line by line, and so is every other request. The
// hourly count is what a review needs from them: that the scheduler ran, and
// whether anything called those service-only paths more than it does.
//
// It prints COUNTS only: log lines carry IP addresses and request paths, and a
// job log is not where they belong.

import postgres from 'postgres';
import { loadEnv, connect } from '../db/env.mjs';

const ACCESS = [
  'edge_logs',
  'auth_logs',
  'auth_audit_logs',
  'postgrest_logs',
  'function_edge_logs',
  'function_logs',
];
const NOISY = ['postgres_logs', 'pgbouncer_logs', 'supavisor_logs'];
const SECURITY = '(?i)error|fatal|fail|denied|authenticat|password|permission|refused|unauthori';
// Called every minute by the craysalon-cron Worker, with the service key. Only
// these exact paths, and only with a 2xx status, count as heartbeat. Written
// without backslashes ([|], [(]) so the pattern survives both the JS string and
// the ClickHouse string literal unchanged.
const HEARTBEAT_PATHS = [
  'functions/v1/dispatch-notifications',
  'functions/v1/platform-mailer',
  'rest/v1/rpc/dispatch_salons',
  'rest/v1/rpc/claim_notification_batch',
  'rest/v1/rpc/escalate_due_deliveries',
  'rest/v1/rpc/mail_claim',
];
const HEARTBEAT = `^POST [|] 2[0-9][0-9] [|] https://[^/ ]+/(${HEARTBEAT_PATHS.join('|')})([?/ ]|$)`;
const LIFECYCLE = '^(booted [(]time: [0-9]+ms[)]|shutdown)$';
const HOUR_MS = 60 * 60 * 1000;
const PAGE = 500;
const MAX_LOOKBACK_MS = 23 * 60 * 60 * 1000;
const RETENTION = '180 days';
const MESSAGE_MAX = 1000;

const env = await loadEnv();
for (const name of ['SUPABASE_ACCESS_TOKEN', 'SUPABASE_PROJECT_REF', 'DATABASE_URL']) {
  if (!env[name]) {
    console.error(`${name} is not set - no logs copied.`);
    process.exit(1);
  }
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const list = (xs) => xs.map((x) => `'${x}'`).join(', ');

/** One query against the logs API, pacing itself and backing off on 429. */
async function query(sql, start, end) {
  const url = new URL(
    `https://api.supabase.com/v1/projects/${env.SUPABASE_PROJECT_REF}/analytics/endpoints/logs`,
  );
  url.searchParams.set('sql', sql);
  url.searchParams.set('iso_timestamp_start', start.toISOString());
  url.searchParams.set('iso_timestamp_end', end.toISOString());

  for (let attempt = 0; attempt < 8; attempt++) {
    const res = await fetch(url, { headers: { Authorization: `Bearer ${env.SUPABASE_ACCESS_TOKEN}` } });
    if (res.status === 429 || res.status >= 500) {
      const wait = Number(res.headers.get('retry-after')) * 1000 || 15000 * (attempt + 1);
      await sleep(Math.min(wait, 120000));
      continue;
    }
    if (!res.ok) throw new Error(`logs API ${res.status}`);
    const body = await res.json();
    if (body.error) {
      // "Backend error! Retry your query." is transient; anything else is not.
      if (/retry/i.test(String(body.error))) {
        await sleep(15000 * (attempt + 1));
        continue;
      }
      throw new Error(`logs API error: ${String(body.error).slice(0, 200)}`);
    }
    await sleep(3000); // pace: the endpoint is rate-limited per project
    return body.result ?? [];
  }
  throw new Error('logs API still failing after 8 attempts');
}

/** ClickHouse returns "2026-10-13T03:25:29.670868" - UTC, without a zone. */
const toDate = (ts) => new Date(/[zZ]|[+-]\d\d:?\d\d$/.test(ts) ? ts : `${ts}Z`);
/** ...and takes "2026-10-13 03:25:29.670868" back. */
const ch = (d) => d.toISOString().replace('T', ' ').replace('Z', '');

const sql = connect(postgres, env.DATABASE_URL);
let copied = 0;
let failed = false;

try {
  const [{ since }] = await sql`select max(logged_at) as since from ops.ict_logs`;
  const end = new Date();
  const floor = new Date(end.getTime() - MAX_LOOKBACK_MS);
  let from = since && since > floor ? new Date(since) : floor;

  try {
    for (;;) {
      const rows = await query(
        `select id, source, timestamp, event_message, log_attributes
           from logs
          where timestamp > toDateTime64('${ch(from)}', 6, 'UTC')
            and (source in (${list(ACCESS)})
                 or (source in (${list(NOISY)}) and match(event_message, '${SECURITY}')))
            and not (source in ('edge_logs', 'function_edge_logs')
                     and match(event_message, '${HEARTBEAT}'))
            and not (source = 'function_logs' and match(event_message, '${LIFECYCLE}'))
          order by timestamp asc
          limit ${PAGE}`,
        from,
        end,
      );
      if (rows.length === 0) break;

      const batch = rows.map((r) => ({
        source: r.source,
        event_id: String(r.id),
        logged_at: toDate(r.timestamp),
        // Capped: a database error line carries the whole failing statement -
        // ~10 KB a row - and a security review needs the gist, not the SQL.
        message: r.event_message == null ? null : String(r.event_message).slice(0, MESSAGE_MAX),
        metadata: r.log_attributes ?? null,
      }));
      const inserted = await sql`
        insert into ops.ict_logs ${sql(batch, 'source', 'event_id', 'logged_at', 'message', 'metadata')}
        on conflict (source, event_id) do nothing
        returning 1`;
      copied += inserted.length;

      if (rows.length < PAGE) break;
      const last = batch[batch.length - 1].logged_at;
      if (!(last > from)) break; // no progress - stop rather than loop
      from = last;
    }
  } catch (e) {
    console.error(`copy failed: ${e.message}`);
    failed = true;
  }

  // The heartbeat, counted per complete hour. Recounting an hour gives the same
  // number, so the overlap between runs is an update to the same row, not a
  // second one. The hour still in progress waits for the next run.
  let hours = 0;
  try {
    const hourTo = new Date(Math.floor(end.getTime() / HOUR_MS) * HOUR_MS);
    const start = since && since > floor ? new Date(since) : floor;
    const hourFrom = new Date(Math.floor(start.getTime() / HOUR_MS) * HOUR_MS - HOUR_MS);
    if (hourFrom < hourTo) {
      const counts = await query(
        `select toStartOfHour(timestamp) as hour,
                extract(event_message, 'https://[^/ ]+/([^? ]+)') as path,
                count() as calls
           from logs
          -- REST calls are in edge_logs, Edge Function calls in
          -- function_edge_logs: each path is in exactly one, so nothing is
          -- counted twice.
          where source in ('edge_logs', 'function_edge_logs')
            and timestamp >= toDateTime64('${ch(hourFrom)}', 6, 'UTC')
            and timestamp < toDateTime64('${ch(hourTo)}', 6, 'UTC')
            and match(event_message, '${HEARTBEAT}')
          group by hour, path`,
        hourFrom,
        hourTo,
      );
      const rows = counts.map((c) => {
        const hour = toDate(c.hour);
        return {
          source: 'heartbeat_hourly',
          event_id: `${c.path}@${hour.toISOString()}`,
          logged_at: hour,
          message: `${Number(c.calls)} successful calls to /${c.path}`,
          metadata: { path: c.path, calls: Number(c.calls), status: '2xx' },
        };
      });
      if (rows.length) {
        await sql`
          insert into ops.ict_logs ${sql(rows, 'source', 'event_id', 'logged_at', 'message', 'metadata')}
          on conflict (source, event_id) do update
            set message = excluded.message, metadata = excluded.metadata`;
      }
      hours = rows.length;
    }
  } catch (e) {
    console.error(`heartbeat count failed: ${e.message}`);
    failed = true;
  }
  copied += hours;

  const purged = await sql`
    delete from ops.ict_logs where logged_at < now() - ${RETENTION}::interval returning 1`;
  const [{ n, oldest, size }] = await sql`
    select count(*)::int as n, min(logged_at) as oldest,
           pg_size_pretty(pg_total_relation_size('ops.ict_logs')) as size
      from ops.ict_logs`;
  console.log(
    `copied ${copied}; purged ${purged.length} older than ${RETENTION}; holding ${n} rows ` +
      `(${size})${oldest ? ` since ${oldest.toISOString()}` : ''}`,
  );
} finally {
  await sql.end();
}

process.exit(failed ? 1 : 0);
