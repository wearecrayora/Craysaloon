// The platform's own emails (0124, ADR-44): what Crayora is told about
// applications, and what an owner is told about theirs. Pure - kind and params
// in, subject and bodies out - so the test can read every one (emails.test.ts).
//
// The database decides WHO gets WHAT and WHEN (platform_emails, 0124); this
// only decides the words. Every value from params is escaped for HTML.

export type Rendered = { subject: string; text: string; html: string; unsubscribeUrl?: string };

type P = Record<string, unknown>;

export type Links = { site: string; console: string };

export const DEFAULT_LINKS: Links = {
  site: 'https://craysalon.crayoratech.workers.dev',
  console: 'https://craysalon-console.crayoratech.workers.dev',
};

const PLAN: Record<string, string> = { starter: 'Starter', growth: 'Growth', pro: 'Pro' };
const STAGE: Record<string, string> = {
  account: 'created an account',
  plan: 'chose a plan',
  wizard: 'is filling in the application',
  ready: 'filled everything in',
  checkout: 'reached payment',
};

const s = (v: unknown) => (v == null ? '' : String(v));
const esc = (v: unknown) =>
  s(v).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]!);
const first = (name: unknown) => s(name).trim().split(/\s+/)[0] || 'there';
const plan = (code: unknown) => PLAN[s(code)] ?? s(code);

/** ₹4,999 - Indian grouping, no paise when there are none. */
export function rupees(paise: unknown): string {
  const n = Number(paise);
  if (!Number.isFinite(n)) return '';
  const r = n / 100;
  return '₹' + r.toLocaleString('en-IN', { maximumFractionDigits: Number.isInteger(r) ? 0 : 2 });
}

/** +91 98200 11111 - the way people read a number aloud. */
export function prettyPhone(p: unknown): string {
  const d = s(p).replace(/\D+/g, '').slice(-10);
  return d.length === 10 ? `+91 ${d.slice(0, 5)} ${d.slice(5)}` : s(p);
}

function phoneDigits(p: unknown): string {
  return s(p).replace(/\D+/g, '').slice(-10);
}

/** The one layout: a heading, lines, an optional button, a footer. */
function page(opts: {
  heading: string;
  lines: string[];
  button?: { label: string; href: string };
  extra?: string;
  footer?: string;
}): string {
  const btn = opts.button
    ? `<p style="margin:28px 0"><a href="${esc(opts.button.href)}" style="display:inline-block;background:#1f1d2b;color:#ffffff;text-decoration:none;padding:12px 22px;border-radius:10px;font-weight:600">${esc(opts.button.label)}</a></p>`
    : '';
  return `<!doctype html><html><body style="margin:0;background:#f6f5f2;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;color:#1f1d2b">
<div style="max-width:560px;margin:0 auto;padding:32px 24px">
<p style="margin:0 0 24px;font-weight:700;letter-spacing:.2px">Cray Salon</p>
<div style="background:#ffffff;border-radius:14px;padding:28px 26px;line-height:1.55;font-size:15px">
<h1 style="font-size:20px;line-height:1.3;margin:0 0 16px">${esc(opts.heading)}</h1>
${opts.lines.map((l) => `<p style="margin:0 0 12px">${l}</p>`).join('\n')}
${opts.extra ?? ''}
${btn}
</div>
<p style="font-size:12px;color:#6b6878;margin:18px 4px 0;line-height:1.5">${opts.footer ?? 'Crayora Technologies · crayoratech@gmail.com'}</p>
</div></body></html>`;
}

/** Facts as a two-column list, for Crayora's emails. */
function facts(rows: [string, string][]): string {
  const r = rows.filter(([, v]) => v);
  return `<table style="border-collapse:collapse;margin:8px 0 4px;font-size:14px">${r
    .map(
      ([k, v]) =>
        `<tr><td style="padding:4px 16px 4px 0;color:#6b6878;vertical-align:top">${esc(k)}</td><td style="padding:4px 0">${v}</td></tr>`,
    )
    .join('')}</table>`;
}

function factsText(rows: [string, string][]): string {
  return rows
    .filter(([, v]) => v)
    .map(([k, v]) => `${k}: ${v.replace(/<[^>]+>/g, '')}`)
    .join('\n');
}

function phoneLinks(p: unknown): string {
  const d = phoneDigits(p);
  if (d.length !== 10) return esc(p);
  return `<a href="tel:+91${d}">${esc(prettyPhone(d))}</a> · <a href="https://wa.me/91${d}">WhatsApp</a>`;
}

export function render(kind: string, p: P, links: Links = DEFAULT_LINKS): Rendered {
  switch (kind) {
    // ---- to Crayora ------------------------------------------------------
    case 'admin_new_lead': {
      const rows: [string, string][] = [
        ['Name', esc(p.owner_name)],
        ['Mobile', phoneLinks(p.owner_phone)],
        ['City', esc(p.city)],
      ];
      return {
        subject: `New salon owner: ${s(p.owner_name)}${p.city ? `, ${s(p.city)}` : ''}`,
        text: `A salon owner created an account on the website.\n\n${factsText(rows)}\n\nLeads: ${links.console}/signups`,
        html: page({
          heading: 'A salon owner created an account',
          lines: ['They have verified their number. They have not paid yet - a call now is the best time.'],
          extra: facts(rows),
          button: { label: 'Open leads', href: `${links.console}/signups` },
        }),
      };
    }
    case 'admin_review': {
      const keys =
        p.keys === 'live' ? 'Added (live keys)' : p.keys === 'test' ? 'Added (TEST keys - not for go-live)' : 'Not added yet';
      const rows: [string, string][] = [
        ['Salon', esc(p.salon_name)],
        ['Owner', esc(p.owner_name)],
        ['Mobile', phoneLinks(p.owner_phone)],
        ['Email', esc(p.owner_email)],
        ['City', esc(p.city)],
        ['Plan', `${esc(plan(p.plan))} · ${esc(rupees(p.amount_paise))} paid`],
        ['Salon code', esc(p.join_code)],
        ['Razorpay keys', esc(keys)],
      ];
      return {
        subject: `Review and switch on: ${s(p.salon_name)} (paid)`,
        text: `${s(p.salon_name)} has paid and its salon is created in setup. Verify the details, test the Razorpay keys, and switch it on.\n\n${factsText(rows)}\n\n${links.console}/salon/${s(p.salon_id)}`,
        html: page({
          heading: `${s(p.salon_name)} is waiting for you`,
          lines: [
            'The owner has paid the first month. Their salon is created in <b>setup</b>: dark until you switch it on.',
            'Verify their details, test their Razorpay keys, check the branding, then activate.',
          ],
          extra: facts(rows),
          button: { label: 'Review the salon', href: `${links.console}/salon/${s(p.salon_id)}` },
        }),
      };
    }
    case 'admin_keys_added':
      return {
        subject: `${s(p.salon_name)} added Razorpay keys (${s(p.mode)})`,
        text: `${s(p.owner_name)} entered Razorpay keys for ${s(p.salon_name)} (${s(p.mode)} mode). Test them in the console before switching the salon on.\n\n${links.console}/salon/${s(p.salon_id)}/credentials`,
        html: page({
          heading: `${s(p.salon_name)} added its Razorpay keys`,
          lines: [
            `${esc(p.owner_name)} entered the salon's Razorpay keys in <b>${esc(p.mode)}</b> mode. Razorpay accepted them; they are stored untested.`,
            'Test them before you switch the salon on.',
          ],
          button: { label: 'Test the keys', href: `${links.console}/salon/${s(p.salon_id)}/credentials` },
        }),
      };
    case 'admin_paid_not_created':
      return {
        subject: `Paid, but not created: ${s(p.salon_name) || 'an application'}`,
        text: `An owner paid but the salon could not be created automatically.\n\nOwner: ${s(p.owner_name)} ${prettyPhone(p.owner_phone)}\nReason: ${s(p.error)}\n\n${links.console}/signups`,
        html: page({
          heading: 'Paid, but the salon was not created',
          lines: [
            `${esc(p.owner_name)} (${phoneLinks(p.owner_phone)}) paid for <b>${esc(p.salon_name)}</b>, and creating the salon failed:`,
            `<code style="background:#f3f1ec;padding:2px 6px;border-radius:6px">${esc(p.error)}</code>`,
            'Fix it with them, then create the salon from the signups page. Their payment is recorded.',
          ],
          button: { label: 'Open signups', href: `${links.console}/signups` },
        }),
      };

    // ---- to the owner ----------------------------------------------------
    case 'owner_received': {
      const lines = [
        `Hi ${esc(first(p.owner_name))},`,
        `We have your payment of <b>${esc(rupees(p.amount_paise))}</b> for the ${esc(plan(p.plan))} plan, and <b>${esc(p.salon_name)}</b> is created. Your salon code is <b>${esc(p.join_code)}</b>.`,
        'Our team now checks your details and switches your salon on, usually within one working day. We will email you the moment it is live.',
      ];
      if (!p.keys_added) {
        lines.push(
          'One thing you can do now: add your Razorpay keys from your dashboard, so your customers can pay you online from day one.',
        );
      }
      return {
        subject: `We have your application for ${s(p.salon_name)}`,
        text: `${lines.map((l) => l.replace(/<[^>]+>/g, '')).join('\n\n')}\n\nYour dashboard: ${links.site}/account`,
        html: page({
          heading: 'Application received',
          lines,
          button: { label: 'Open your dashboard', href: `${links.site}/account` },
        }),
      };
    }
    case 'owner_reminder': {
      const step = Number(p.step) || 1;
      const name = s(p.salon_name) || 'your salon';
      const missing = Array.isArray(p.missing) ? p.missing.length : 0;
      const where =
        p.stage === 'checkout'
          ? 'Everything is filled in. Only the payment is left.'
          : p.stage === 'ready'
            ? 'Everything is filled in. Review it and pay, and your salon is created right away.'
            : missing > 0
              ? `You are ${missing === 1 ? 'one detail' : `${missing} details`} away from finishing. Everything you entered is saved.`
              : 'Everything you entered is saved.';
      const subject =
        step === 1
          ? `Your app for ${name} is almost ready`
          : step === 2
            ? `Pick up where you left off: ${name}`
            : `Last reminder about your Cray Salon application`;
      const unsubscribeUrl = `${links.site}/unsubscribe?t=${encodeURIComponent(s(p.unsubscribe_token))}`;
      const lines = [
        `Hi ${esc(first(p.owner_name))},`,
        `You started setting up ${esc(name)} on Cray Salon, on the ${esc(plan(p.plan))} plan. ${where}`,
        'Questions, or want us to fill it in with you on a call? Just reply to this email.',
      ];
      return {
        subject,
        text: `${lines.map((l) => l.replace(/<[^>]+>/g, '')).join('\n\n')}\n\nContinue: ${links.site}/login?next=start\n\nStop these reminders: ${unsubscribeUrl}`,
        html: page({
          heading: step === 3 ? 'Your application is still waiting' : 'Your salon app is almost ready',
          lines,
          button: { label: 'Continue my application', href: `${links.site}/login?next=start` },
          footer: `You get at most three of these. <a href="${esc(unsubscribeUrl)}" style="color:#6b6878">Stop these reminders</a> · Crayora Technologies`,
        }),
        unsubscribeUrl,
      };
    }
    case 'owner_note':
      return {
        subject: `A note from Cray Salon about ${s(p.salon_name) || 'your application'}`,
        text: `Hi ${first(p.owner_name)},\n\n${s(p.note)}\n\nYour dashboard: ${links.site}/account`,
        html: page({
          heading: 'A note from our team',
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            `<span style="white-space:pre-wrap">${esc(p.note)}</span>`,
          ],
          button: { label: 'Open your dashboard', href: `${links.site}/account` },
        }),
      };
    case 'owner_live':
      return {
        subject: `${s(p.salon_name)} is live on Cray Salon`,
        text: `Hi ${first(p.owner_name)},\n\n${s(p.salon_name)} is live. Your salon code is ${s(p.join_code)}.\n\n1. Install the Cray Salon app and choose "Sign in as salon owner".\n2. Enter ${s(p.join_code)} and your number ${prettyPhone(p.owner_phone)}.\n3. Put your QR at the counter. Customers scan it to join.\n\nYour dashboard: ${links.site}/account`,
        html: page({
          heading: `${s(p.salon_name)} is live`,
          lines: [
            `Hi ${esc(first(p.owner_name))}, your salon is switched on. Customers can join with your code <b>${esc(p.join_code)}</b> or by scanning your QR.`,
            `<b>1.</b> Install the Cray Salon app and choose “Sign in as salon owner”.`,
            `<b>2.</b> Enter <b>${esc(p.join_code)}</b> and your number ${esc(prettyPhone(p.owner_phone))}.`,
            '<b>3.</b> Put your QR at the counter and on the mirror. We send your QR pack separately.',
          ],
          button: { label: 'Open your dashboard', href: `${links.site}/account` },
        }),
      };
  }
  throw new Error(`emails: no template for ${kind}`);
}
