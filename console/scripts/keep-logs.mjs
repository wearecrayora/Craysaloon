// Runs around every `npm run deploy` and keeps Workers Logs ON for the
// console. The config (cloudflare.config.ts) has no field for observability, so
// a deploy uploads "off" - on 13 Oct 2026 the console threw "Error 1101" with
// nothing recorded anywhere, because logs were off. They must never be off again.
//
// `node scripts/keep-logs.mjs`        switches them on (after the deploy).
// `node scripts/keep-logs.mjs before` switches them off just before the deploy:
// since Dec 2026 the deploy refuses (`--strict`) when the live setting differs
// from the config's, so it has to match for the upload, which would turn them
// off anyway. The script then runs again and turns them back on.
//
// Needs CLOUDFLARE_API_TOKEN (the Crayoratech token, as for the deploy itself).

const on = process.argv[2] !== 'before';
const token = process.env.CLOUDFLARE_API_TOKEN;
if (!token) {
  console.error('keep-logs: CLOUDFLARE_API_TOKEN is not set - Workers Logs NOT changed.');
  process.exit(1);
}

const h = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };
const accounts = await (await fetch('https://api.cloudflare.com/client/v4/accounts', { headers: h })).json();
const account = accounts.result?.[0]?.id;
if (!account) {
  console.error('keep-logs: no Cloudflare account visible to this token.');
  process.exit(1);
}

const res = await fetch(
  `https://api.cloudflare.com/client/v4/accounts/${account}/workers/scripts/craysalon-console/script-settings`,
  {
    method: 'PATCH',
    headers: h,
    body: JSON.stringify({
      observability: on
        ? { enabled: true, head_sampling_rate: 1 }
        : { enabled: false, logs: { enabled: false } },
    }),
  },
);
const body = await res.json();
if (!body.success) {
  console.error(`keep-logs: could not switch Workers Logs ${on ? 'on' : 'off'}: ${JSON.stringify(body.errors)}`);
  process.exit(1);
}
console.log(
  on
    ? 'keep-logs: Workers Logs are on for craysalon-console.'
    : 'keep-logs: Workers Logs off for the upload; the deploy turns them back on.',
);
