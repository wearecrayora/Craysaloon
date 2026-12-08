// The platform's own emails (0124, ADR-44): what Crayora is told about
// applications, and what an owner is told about theirs. Pure - kind and params
// in, subject and bodies out - so the test can read every one (emails.test.ts).
//
// The database decides WHO gets WHAT and WHEN (platform_emails, 0124); this
// only decides the words. Every value from params is escaped for HTML.

export type Rendered = {
  subject: string;
  text: string;
  html: string;
  unsubscribeUrl?: string;
  /** White-label (0132): a customer's email comes FROM the salon, by name. */
  fromName?: string;
  /** Where the customer's reply goes: the salon, never Crayora. */
  replyTo?: string;
};

type P = Record<string, unknown>;

export type Links = { site: string; console: string };

export const DEFAULT_LINKS: Links = {
  site: 'https://craysalon.app',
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

// 0138: monthly or yearly, and what a coupon gave.
const cycleWord = (c: unknown) => (s(c) === 'yearly' ? 'Yearly' : 'Monthly');
const per = (c: unknown) => (s(c) === 'yearly' ? 'a year' : 'a month');

/** What the first payment bought: "a 14-day trial", "a year", "the first month" (+ bonus days). */
function boughtText(p: Record<string, unknown>): string {
  const bonus = Number(p.bonus_days) > 0 ? ` and ${Number(p.bonus_days)} bonus days` : '';
  if (Number(p.trial_days) > 0) return `a ${Number(p.trial_days)}-day trial`;
  return (s(p.cycle) === 'yearly' ? 'a year' : 'the first month') + bonus;
}

/** "50% off", "₹1,000 off", "14-day trial", "30 bonus days". */
function couponText(p: Record<string, unknown>): string {
  const c = (p.coupon ?? {}) as Record<string, unknown>;
  switch (s(c.kind)) {
    case 'percent':
      return `${Number(c.percent_bp) / 100}% off`;
    case 'amount':
      return `${rupees(c.amount_off_paise)} off`;
    case 'trial':
      return `${Number(c.trial_days)}-day trial`;
    case 'bonus_days':
      return `${Number(c.bonus_days)} bonus days`;
    default:
      return Number(p.discount_paise) > 0 ? `${rupees(p.discount_paise)} off` : '';
  }
}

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
<p style="font-size:12px;color:#6b6878;margin:18px 4px 0;line-height:1.5">${opts.footer ?? 'Crayora Technologies · hello@craysalon.app'}</p>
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


/** 10 Jan 2027, in India's time. */
export function dateIn(v: unknown): string {
  const d = new Date(s(v));
  if (Number.isNaN(d.getTime())) return '';
  return d.toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' });
}

const ROLE: Record<string, string> = { manager: 'manager', staff: 'stylist', owner: 'owner' };

const NOTICE: Record<string, { subject: string; heading: string; line: string }> = {
  grace_started: {
    subject: 'is now read-only: the subscription is due',
    heading: 'Your salon app is read-only',
    line: 'Your paid period has ended. Customers can still see their wallet and bookings, but new bookings, bills and top-ups are paused until the renewal is paid.',
  },
  suspended: {
    subject: 'is suspended',
    heading: 'Your salon app is suspended',
    line: 'The subscription has not been renewed, so the app is suspended. Your data is kept safe. Pay the renewal and everything comes back as it was.',
  },
  retention_60: {
    subject: ': your data is kept for 30 more days',
    heading: 'Your data is kept for 30 more days',
    line: 'Your salon has been suspended for 60 days. Renew within 30 days to keep your customers, wallets and history.',
  },
  retention_80: {
    subject: ': 10 days left to keep your data',
    heading: '10 days left to keep your data',
    line: 'Your salon has been suspended for 80 days. In 10 days its data is due to be removed. Renew now, or ask us for an export.',
  },
  purge_due: {
    subject: ': the data is due to be removed',
    heading: 'Your salon\'s data is due to be removed',
    line: 'The retention period has ended. Reply to this email today if you want to renew or need an export.',
  },
};

/** A tax invoice or invoice from Crayora, as a table an accountant can file. */
function crayoraInvoice(inv: P): { html: string; text: string } {
  const sup = (inv.supplier ?? {}) as P;
  const to = (inv.bill_to ?? {}) as P;
  const tax = inv.kind === 'tax_invoice';
  const rate = Number(inv.gst_rate_bp) / 100;
  const rows: [string, string][] = [
    [tax ? 'Taxable value' : 'Amount', rupees(inv.taxable_paise)],
    ...(Number(inv.cgst_paise) > 0 ? ([[`CGST @ ${rate / 2}%`, rupees(inv.cgst_paise)]] as [string, string][]) : []),
    ...(Number(inv.sgst_paise) > 0 ? ([[`SGST @ ${rate / 2}%`, rupees(inv.sgst_paise)]] as [string, string][]) : []),
    ...(Number(inv.igst_paise) > 0 ? ([[`IGST @ ${rate}%`, rupees(inv.igst_paise)]] as [string, string][]) : []),
    ['Total', rupees(inv.total_paise)],
  ];
  const party = (x: P) =>
    [esc(x.name), esc(x.trade_name && x.trade_name !== x.name ? x.trade_name : ''), esc(x.address),
     x.state ? esc(`${s(x.state)}${x.state_code ? ` (${s(x.state_code)})` : ''}`) : '',
     x.gstin ? `GSTIN ${esc(x.gstin)}` : '', x.pan ? `PAN ${esc(x.pan)}` : '', esc(x.email)]
      .filter(Boolean).join('<br>');
  const html = `<div style="border:1px solid #e7e4dc;border-radius:12px;padding:18px;margin:16px 0;font-size:14px">
<p style="margin:0 0 4px;font-weight:700;font-size:16px">${tax ? 'TAX INVOICE' : 'INVOICE'}</p>
<p style="margin:0 0 14px;color:#6b6878">No. ${esc(inv.number)} · ${esc(dateIn(inv.issued_at))}</p>
<table style="width:100%;border-collapse:collapse;margin-bottom:14px"><tr>
<td style="vertical-align:top;padding-right:12px;width:50%"><span style="color:#6b6878">From</span><br>${party(sup)}</td>
<td style="vertical-align:top;width:50%"><span style="color:#6b6878">Billed to</span><br>${party(to)}</td></tr></table>
<p style="margin:0 0 10px">${esc(inv.description)}${inv.sac ? ` <span style="color:#6b6878">(SAC ${esc(inv.sac)})</span>` : ''}</p>
<table style="width:100%;border-collapse:collapse">${rows
    .map(([k, v], i) => `<tr><td style="padding:5px 0;${i === rows.length - 1 ? 'font-weight:700;border-top:1px solid #e7e4dc' : ''}">${esc(k)}</td><td style="padding:5px 0;text-align:right;font-variant-numeric:tabular-nums;${i === rows.length - 1 ? 'font-weight:700;border-top:1px solid #e7e4dc' : ''}">${esc(v)}</td></tr>`)
    .join('')}</table>
${tax ? '' : '<p style="margin:12px 0 0;color:#6b6878;font-size:12px">Crayora is not registered for GST, so no GST is charged.</p>'}
</div>`;
  const text = [
    `${tax ? 'TAX INVOICE' : 'INVOICE'} ${s(inv.number)} - ${dateIn(inv.issued_at)}`,
    `From: ${s(sup.name)}${sup.gstin ? `, GSTIN ${s(sup.gstin)}` : ''}`,
    `Billed to: ${s(to.name)}${to.gstin ? `, GSTIN ${s(to.gstin)}` : ''}`,
    s(inv.description),
    ...rows.map(([k, v]) => `${k}: ${v}`),
  ].join('\n');
  return { html, text };
}

/** The salon's own layout for its customers: its name, never ours (white-label). */
function salonPage(p: P, heading: string, body: string): string {
  const logo = /^https:\/\//.test(s(p.logo_url))
    ? `<img src="${esc(p.logo_url)}" alt="" height="40" style="height:40px;margin:0 0 12px;border-radius:8px">`
    : '';
  const contact = [esc(p.address), p.phone ? esc(prettyPhone(p.phone)) : '', esc(p.salon_email)].filter(Boolean).join(' · ');
  return `<!doctype html><html><body style="margin:0;background:#f6f5f2;font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;color:#1f1d2b">
<div style="max-width:560px;margin:0 auto;padding:32px 24px">
${logo}<p style="margin:0 0 20px;font-weight:700">${esc(p.salon_name)}</p>
<div style="background:#ffffff;border-radius:14px;padding:26px 24px;line-height:1.55;font-size:15px">
<h1 style="font-size:19px;margin:0 0 14px">${esc(heading)}</h1>
${body}
</div>
<p style="font-size:12px;color:#6b6878;margin:18px 4px 0;line-height:1.5">${esc(p.legal_name || p.salon_name)}${contact ? `<br>${contact}` : ''}<br>You get this because you gave ${esc(p.salon_name)} your email for your bills.</p>
</div></body></html>`;
}

function moneyTable(rows: [string, string][]): string {
  return `<table style="width:100%;border-collapse:collapse;font-size:14px">${rows
    .filter(([, v]) => v)
    .map(([k, v], i, a) => {
      const last = i === a.length - 1 ? 'font-weight:700;border-top:1px solid #e7e4dc;' : '';
      return `<tr><td style="padding:5px 0;${last}">${esc(k)}</td><td style="padding:5px 0;text-align:right;font-variant-numeric:tabular-nums;${last}">${esc(v)}</td></tr>`;
    })
    .join('')}</table>`;
}

const strip = (l: string) => l.replace(/<[^>]+>/g, '');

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
      const bought = boughtText(p);
      const keys =
        p.keys === 'live' ? 'Added (live keys)' : p.keys === 'test' ? 'Added (TEST keys - not for go-live)' : 'Not added yet';
      const rows: [string, string][] = [
        ['Salon', esc(p.salon_name)],
        ['Owner', esc(p.owner_name)],
        ['Mobile', phoneLinks(p.owner_phone)],
        ['Email', esc(p.owner_email)],
        ['City', esc(p.city)],
        ['Plan', `${esc(plan(p.plan))} · ${esc(cycleWord(p.cycle))} · ${esc(rupees(p.amount_paise))} paid`],
        ...(p.coupon_code ? [['Coupon', esc(`${s(p.coupon_code)} - ${couponText(p)}`)] as [string, string]] : []),
        ['Paid until', esc(dateIn(p.paid_until))],
        ['Salon code', esc(p.join_code)],
        ['Razorpay keys', esc(keys)],
      ];
      return {
        subject: `Review and switch on: ${s(p.salon_name)} (paid)`,
        text: `${s(p.salon_name)} has paid and its salon is created in setup. Verify the details, test the Razorpay keys, and switch it on.\n\n${factsText(rows)}\n\n${links.console}/salon/${s(p.salon_id)}`,
        html: page({
          heading: `${s(p.salon_name)} is waiting for you`,
          lines: [
            `The owner has paid for ${esc(bought)}. Their salon is created in <b>setup</b>: dark until you switch it on.`,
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
        `We have your payment of <b>${esc(rupees(p.amount_paise))}</b> for the ${esc(plan(p.plan))} plan (${esc(boughtText(p))}${p.coupon_code ? `, with code ${esc(p.coupon_code)}` : ''}), and <b>${esc(p.salon_name)}</b> is created. Your salon code is <b>${esc(p.join_code)}</b>.`,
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

    // ---- 0131-0132: logins, billing, bank, Razorpay, invoices -------------
    case 'owner_login_added':
      return {
        subject: `New login added: ${s(p.staff_name)} (${ROLE[s(p.role)] ?? s(p.role)})`,
        text: `Hi ${first(p.owner_name)},\n\n${s(p.staff_name)} can now sign in to ${s(p.salon_name)} as ${ROLE[s(p.role)] ?? s(p.role)}, with the number ending ${s(p.phone_last4)}.\n\nIf you did not ask for this, reply to this email at once.`,
        html: page({
          heading: 'A new login for your salon',
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            `<b>${esc(p.staff_name)}</b> can now sign in to ${esc(p.salon_name)} as <b>${esc(ROLE[s(p.role)] ?? p.role)}</b>, with the number ending <b>${esc(p.phone_last4)}</b>.`,
            'If you did not ask for this, reply to this email at once and we will switch it off.',
          ],
        }),
      };
    case 'staff_welcome':
      return {
        subject: `Welcome to ${s(p.salon_name)}`,
        text: `Hi ${first(p.staff_name)},\n\nYou can now sign in to ${s(p.salon_name)}'s app as ${ROLE[s(p.role)] ?? s(p.role)}.\n\n1. Install the app.\n2. Choose "Sign in as salon staff".\n3. Enter the salon code ${s(p.join_code)} and your own number.`,
        html: page({
          heading: `Welcome to ${s(p.salon_name)}`,
          lines: [
            `Hi ${esc(first(p.staff_name))}, you can now sign in to ${esc(p.salon_name)}'s app as <b>${esc(ROLE[s(p.role)] ?? p.role)}</b>.`,
            '<b>1.</b> Install the app.',
            '<b>2.</b> Choose “Sign in as salon staff”.',
            `<b>3.</b> Enter the salon code <b>${esc(p.join_code)}</b> and your own number. A code comes by SMS.`,
          ],
        }),
      };
    case 'staff_access_removed':
      return {
        subject: `Your login to ${s(p.salon_name)} is switched off`,
        text: `Hi ${first(p.staff_name)},\n\nYour login to ${s(p.salon_name)}'s app has been switched off. If you think this is a mistake, talk to the salon's owner.`,
        html: page({
          heading: 'Your login is switched off',
          lines: [
            `Hi ${esc(first(p.staff_name))}, your login to ${esc(p.salon_name)}'s app has been switched off.`,
            'If you think this is a mistake, talk to the salon\'s owner.',
          ],
        }),
      };
    case 'staff_salon_read_only':
      return {
        subject: `${s(p.salon_name)}'s app is paused`,
        text: `Hi ${first(p.staff_name)},\n\n${s(p.salon_name)}'s subscription is due, so the app is read-only for now: you can see bookings but not add or bill them. The owner has been told.`,
        html: page({
          heading: 'The salon app is paused',
          lines: [
            `Hi ${esc(first(p.staff_name))}, ${esc(p.salon_name)}'s subscription is due, so the app is <b>read-only</b> for now.`,
            'You can still see bookings, but not add or bill them. The owner has been told and it comes back as soon as the renewal is paid.',
          ],
        }),
      };
    case 'owner_billing_notice':
    case 'admin_billing_notice': {
      const n = NOTICE[s(p.notice)] ?? NOTICE.grace_started;
      const pay = p.pay_url ? { label: 'Pay the renewal', href: s(p.pay_url) } : undefined;
      if (kind === 'admin_billing_notice') {
        return {
          subject: `${s(p.salon_name)}${n.subject}`,
          text: `${s(p.salon_name)}: ${s(p.notice)}. Owner ${s(p.owner_name)} ${prettyPhone(p.owner_phone)}.\n\n${links.console}/salon/${s(p.salon_id)}/client`,
          html: page({
            heading: `${s(p.salon_name)}: ${n.heading.toLowerCase()}`,
            lines: [`Owner: ${esc(p.owner_name)} · ${phoneLinks(p.owner_phone)}`, esc(n.line)],
            button: { label: 'Open the client', href: `${links.console}/salon/${s(p.salon_id)}/client` },
          }),
        };
      }
      return {
        subject: `${s(p.salon_name)}${n.subject}`,
        text: `Hi ${first(p.owner_name)},\n\n${n.line}${p.pay_url ? `\n\nPay here: ${s(p.pay_url)}` : '\n\nReply to this email or WhatsApp us and we will send you a payment link.'}`,
        html: page({
          heading: n.heading,
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            esc(n.line),
            p.pay_url ? '' : 'Reply to this email or WhatsApp us, and we will send you a payment link.',
          ].filter(Boolean),
          button: pay,
        }),
      };
    }
    case 'owner_renewal_due': {
      const when = dateIn(p.renews_at);
      const soon = s(p.window) === '1';
      return {
        subject: soon
          ? `Tomorrow: ${s(p.salon_name)}'s subscription renews`
          : `${s(p.salon_name)}'s subscription renews on ${when}`,
        text: `Hi ${first(p.owner_name)},\n\nYour ${plan(p.plan)} plan is paid until ${when}. The renewal is ${rupees(p.amount_paise)} ${per(p.cycle)}.${p.pay_url ? `\n\nPay here: ${s(p.pay_url)}` : '\n\nWe will send you a payment link. You can also reply to this email.'}\n\nIf it is not renewed, the app becomes read-only on ${when}.`,
        html: page({
          heading: soon ? 'Your subscription renews tomorrow' : `Your subscription renews on ${when}`,
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            `Your <b>${esc(plan(p.plan))}</b> plan for ${esc(p.salon_name)} is paid until <b>${esc(when)}</b>. The renewal is <b>${esc(rupees(p.amount_paise))}</b> ${per(p.cycle)}.`,
            `If it is not renewed by then, the app becomes read-only: nothing is lost, but new bookings and bills pause.`,
            p.pay_url ? '' : 'We will send you a payment link. You can also reply to this email.',
          ].filter(Boolean),
          button: p.pay_url ? { label: `Pay ${rupees(p.amount_paise)}`, href: s(p.pay_url) } : undefined,
        }),
      };
    }
    case 'admin_renewal_due':
      return {
        subject: `Renewal in 7 days: ${s(p.salon_name)} (${rupees(p.amount_paise)})`,
        text: `${s(p.salon_name)} renews on ${dateIn(p.renews_at)}. Owner ${s(p.owner_name)} ${prettyPhone(p.owner_phone)}. ${p.pay_url ? 'A payment link is out.' : 'No payment link has been sent yet.'}\n\n${links.console}/salon/${s(p.salon_id)}/client`,
        html: page({
          heading: `${s(p.salon_name)} renews on ${dateIn(p.renews_at)}`,
          lines: [
            `Owner: ${esc(p.owner_name)} · ${phoneLinks(p.owner_phone)}`,
            p.pay_url ? 'A payment link is already out.' : '<b>No payment link has been sent yet.</b> Send one from the client page, by WhatsApp in one tap.',
          ],
          button: { label: 'Open the client', href: `${links.console}/salon/${s(p.salon_id)}/client` },
        }),
      };
    case 'owner_bank_verified':
    case 'owner_bank_failed': {
      const ok = kind === 'owner_bank_verified';
      return {
        subject: ok ? 'Your bank account is verified' : 'We could not verify your bank account',
        text: `Hi ${first(p.owner_name)},\n\n${ok ? `Your account ending ${s(p.last4)} (${s(p.bank_name)}) is verified${p.registered_name ? `, held by ${s(p.registered_name)}` : ''}.` : `We could not verify the account ending ${s(p.last4)}: ${s(p.reason)}. Please check the number and IFSC in your dashboard, or reply with a photo of a cancelled cheque.`}`,
        html: page({
          heading: ok ? 'Bank account verified' : 'Bank account not verified',
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            ok
              ? `Your account ending <b>${esc(p.last4)}</b> at ${esc(p.bank_name)} is verified${p.registered_name ? `. The bank has it under <b>${esc(p.registered_name)}</b>` : ''}.`
              : `We could not verify the account ending <b>${esc(p.last4)}</b>: ${esc(p.reason)}.`,
            ok ? '' : 'Please check the account number and IFSC in your dashboard, or reply with a photo of a cancelled cheque and we will verify it by hand.',
          ].filter(Boolean),
          button: { label: 'Open your dashboard', href: `${links.site}/account` },
        }),
      };
    }
    case 'admin_bank_verified':
    case 'admin_bank_failed': {
      const ok = kind === 'admin_bank_verified';
      const rows: [string, string][] = [
        ['Account', `•••• ${esc(p.last4)} · ${esc(p.ifsc)}`],
        ['Bank', esc(p.bank_name)],
        ['Name given', esc(p.holder_name)],
        ['Name at bank', esc(p.registered_name)],
        ['Reason', esc(p.reason)],
      ];
      const href = p.salon_id ? `${links.console}/salon/${s(p.salon_id)}/client` : `${links.console}/signups/${s(p.application_id)}`;
      return {
        subject: `${ok ? 'Bank verified' : 'Bank check failed'}: ${s(p.salon_name)}`,
        text: `${s(p.salon_name)}\n\n${factsText(rows)}\n\n${href}`,
        html: page({
          heading: `${ok ? 'Bank verified' : 'Bank check failed'}: ${s(p.salon_name)}`,
          lines: [ok ? 'The Re 1 check passed.' : 'The Re 1 check did not pass. Look at it, and verify by hand if the owner sends proof.'],
          extra: facts(rows),
          button: { label: 'Open', href },
        }),
      };
    }
    case 'owner_payment_failed':
      return {
        subject: `Your payment to Cray Salon did not go through`,
        text: `Hi ${first(p.owner_name)},\n\nYour payment of ${rupees(p.amount_paise)} did not go through${p.reason ? `: ${s(p.reason)}` : ''}. No money was taken; if any was, it comes back to you automatically.${p.pay_url ? `\n\nTry again: ${s(p.pay_url)}` : ''}`,
        html: page({
          heading: 'Your payment did not go through',
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            `Your payment of <b>${esc(rupees(p.amount_paise))}</b> did not go through${p.reason ? `: ${esc(p.reason)}` : ''}.`,
            'If any money left your account, the bank returns it automatically, usually within 5 to 7 working days.',
          ],
          button: p.pay_url ? { label: 'Try again', href: s(p.pay_url) } : undefined,
        }),
      };
    case 'owner_refund':
      return {
        subject: `Refund of ${rupees(p.amount_paise)} processed`,
        text: `Hi ${first(p.owner_name)},\n\nWe have refunded ${rupees(p.amount_paise)} to you (refund ${s(p.refund_id)}). It reaches your account in 5 to 7 working days.`,
        html: page({
          heading: 'Your refund is on its way',
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            `We have refunded <b>${esc(rupees(p.amount_paise))}</b> to you. Reference: ${esc(p.refund_id)}.`,
            'It reaches the account or card you paid from in 5 to 7 working days.',
          ],
        }),
      };
    case 'owner_payment_link':
      return {
        subject: `Payment link: ${rupees(p.amount_paise)} for ${s(p.salon_name)}`,
        text: `Hi ${first(p.owner_name)},\n\nHere is your payment link for ${s(p.description) || `${p.months} month${Number(p.months) > 1 ? 's' : ''} of Cray Salon`}: ${rupees(p.amount_paise)}.\n\n${s(p.pay_url)}\n\n${p.expire_by ? `It works until ${dateIn(p.expire_by)}. ` : ''}Your invoice comes by email as soon as it is paid.`,
        html: page({
          heading: `Your payment link: ${rupees(p.amount_paise)}`,
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            `Here is your payment link for <b>${esc(s(p.description) || `${p.months} month${Number(p.months) > 1 ? 's' : ''} of Cray Salon`)}</b>. Pay by UPI, card or net banking.`,
            `${p.expire_by ? `It works until ${esc(dateIn(p.expire_by))}. ` : ''}Your invoice comes by email as soon as it is paid.`,
          ],
          button: { label: `Pay ${rupees(p.amount_paise)}`, href: s(p.pay_url) },
        }),
      };
    case 'owner_invoice':
    case 'admin_payment_received': {
      const inv = (p.invoice ?? {}) as P;
      const doc = inv.number ? crayoraInvoice(inv) : { html: '', text: '' };
      const period = `${dateIn(p.period_start)} to ${dateIn(p.period_end)}`;
      if (kind === 'admin_payment_received') {
        return {
          subject: `Paid: ${s(p.salon_name)} - ${rupees(p.amount_paise)}`,
          text: `${s(p.salon_name)} paid ${rupees(p.amount_paise)} online (${s(p.reference)}), for ${period}. Invoice ${s(inv.number)} was emailed to the owner.\n\n${links.console}/salon/${s(p.salon_id)}/client`,
          html: page({
            heading: `${s(p.salon_name)} paid ${rupees(p.amount_paise)}`,
            lines: [
              `For ${esc(period)}. Reference ${esc(p.reference)}.`,
              `Invoice <b>${esc(inv.number)}</b> was emailed to the owner. The salon's paid period is already extended.`,
            ],
            button: { label: 'Open the client', href: `${links.console}/salon/${s(p.salon_id)}/client` },
          }),
        };
      }
      return {
        subject: `Invoice ${s(inv.number)} - payment received, thank you`,
        text: `Hi ${first(p.owner_name)},\n\nThank you. We have received ${rupees(p.amount_paise)} for ${s(p.salon_name)}, covering ${period}.\n\n${doc.text}\n\nKeep this email for your records.`,
        html: page({
          heading: p.first ? 'Welcome aboard - here is your invoice' : 'Payment received, thank you',
          lines: [
            `Hi ${esc(first(p.owner_name))},`,
            `We have received <b>${esc(rupees(p.amount_paise))}</b> for ${esc(p.salon_name)}, covering <b>${esc(period)}</b>. Your invoice is below. Keep this email for your records.`,
          ],
          extra: doc.html,
          button: { label: 'Open your dashboard', href: `${links.site}/account` },
        }),
      };
    }
    case 'admin_razorpay': {
      const rows: [string, string][] = [
        ['Event', esc(p.event)],
        ['Salon', esc(p.salon_name)],
        ['Amount', esc(rupees(p.amount_paise))],
        ['Status', esc(p.status)],
        ['Reason', esc(p.reason)],
        ['Respond by', p.respond_by ? esc(dateIn(Number(p.respond_by) * 1000)) : ''],
        ['Method', esc(p.method)],
        ['Severity', esc(p.severity)],
        ['Payment', esc(p.payment_id)],
        ['Refund', esc(p.refund_id)],
        ['Dispute', esc(p.dispute_id)],
        ['Settlement', p.settlement_id ? `${esc(p.settlement_id)} · ${esc(rupees(p.settlement_amount))} · UTR ${esc(p.utr)}` : ''],
      ];
      const urgent = /dispute|failed|downtime/.test(s(p.event));
      return {
        subject: `${urgent ? 'Action: ' : ''}Razorpay ${s(p.event)}${p.salon_name ? ` - ${s(p.salon_name)}` : ''}`,
        text: `${factsText(rows)}\n\n${links.console}/razorpay`,
        html: page({
          heading: `Razorpay: ${s(p.event)}`,
          lines: [
            /dispute/.test(s(p.event))
              ? '<b>A customer disputed a payment.</b> Answer it in the Razorpay dashboard before the deadline, or the money is taken back.'
              : 'On Crayora\'s own Razorpay account.',
          ],
          extra: facts(rows),
          button: { label: 'Open Razorpay events', href: `${links.console}/razorpay` },
        }),
      };
    }

    // ---- to a salon's customer: FROM the salon, in its name ----------------
    case 'customer_receipt': {
      const rows: [string, string][] = [
        ['Added to your wallet', rupees(p.paid_paise)],
        ['Bonus', Number(p.bonus_paise) > 0 ? rupees(p.bonus_paise) : ''],
        ['Wallet balance now', p.balance_paise == null ? '' : rupees(p.balance_paise)],
      ];
      const lines = [
        `Thank you. <b>${esc(rupees(p.paid_paise))}</b> is in your ${esc(p.salon_name)} wallet${Number(p.bonus_paise) > 0 ? `, plus a <b>${esc(rupees(p.bonus_paise))}</b> bonus` : ''}.`,
        `Receipt <b>${esc(p.number)}</b> · ${esc(dateIn(p.issued_at))}`,
      ];
      return {
        subject: `Receipt ${s(p.number)}: ${rupees(p.paid_paise)} added to your wallet`,
        text: `${s(p.salon_name)}\n\n${lines.map(strip).join('\n')}\n\n${rows.filter(([, v]) => v).map(([k, v]) => `${k}: ${v}`).join('\n')}\n\nThis is a receipt for money added to your wallet. Your tax invoice comes with each visit you pay for.`,
        html: salonPage(p, 'Money added to your wallet',
          `${lines.map((l) => `<p style="margin:0 0 12px">${l}</p>`).join('')}${moneyTable(rows)}
<p style="margin:14px 0 0;font-size:13px;color:#6b6878">This is a receipt for money added to your wallet. The bill for each visit comes separately when you pay for it.</p>`),
        fromName: s(p.salon_name),
        replyTo: s(p.salon_email) || undefined,
      };
    }
    case 'customer_invoice': {
      const tax = p.kind === 'tax_invoice';
      const rate = Number(p.gst_rate_bp) / 100;
      const lines = (Array.isArray(p.lines) ? p.lines : []) as P[];
      const items: [string, string][] = lines.map((l) => [
        s(l.name) || (l.kind === 'adjustment' ? 'Adjustment' : 'Service'),
        rupees(l.price_paise),
      ]);
      const sums: [string, string][] = tax
        ? [
            ['Taxable value', rupees(p.taxable_paise)],
            [`CGST @ ${rate / 2}%`, rupees(p.cgst_paise)],
            [`SGST @ ${rate / 2}%`, rupees(p.sgst_paise)],
            ['Total', rupees(p.total_paise)],
          ]
        : [['Total', rupees(p.total_paise)]];
      const paid: [string, string][] = [
        ['Paid from wallet', Number(p.wallet_paid_paise) > 0 ? rupees(p.wallet_paid_paise) : ''],
        ['Paid from bonus', Number(p.bonus_paise) > 0 ? rupees(p.bonus_paise) : ''],
        ['Paid otherwise', Number(p.other_paise) > 0 ? rupees(p.other_paise) : ''],
      ];
      const title = tax ? 'TAX INVOICE' : 'BILL OF SUPPLY';
      const head = `<p style="margin:0 0 4px;font-weight:700">${title}</p>
<p style="margin:0 0 14px;color:#6b6878;font-size:14px">No. ${esc(p.number)} · ${esc(dateIn(p.issued_at))}${p.gstin ? `<br>GSTIN ${esc(p.gstin)}` : ''}${p.sac ? ` · SAC ${esc(p.sac)}` : ''}</p>`;
      return {
        subject: `${tax ? 'Tax invoice' : 'Bill'} ${s(p.number)} from ${s(p.salon_name)}`,
        text: `${s(p.salon_name)} - ${title} ${s(p.number)}, ${dateIn(p.issued_at)}${p.gstin ? `\nGSTIN ${s(p.gstin)}` : ''}\n\n${[...items, ...sums, ...paid.filter(([, v]) => v)].map(([k, v]) => `${k}: ${v}`).join('\n')}\n\nThank you for visiting.`,
        html: salonPage(p, 'Thank you for your visit',
          `${head}${moneyTable(items)}<div style="height:8px"></div>${moneyTable(sums)}${paid.some(([, v]) => v) ? `<div style="height:8px"></div>${moneyTable(paid)}` : ''}
${tax ? '' : '<p style="margin:14px 0 0;font-size:13px;color:#6b6878">The salon is not registered for GST, so no GST is charged.</p>'}`),
        fromName: s(p.salon_name),
        replyTo: s(p.salon_email) || undefined,
      };
    }
  }
  throw new Error(`emails: no template for ${kind}`);
}
