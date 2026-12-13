// The owner's dashboard (0124, ADR-44): where the application stands, what to
// do next, the salon's payment keys, and - once live - the salon code.
// Everything shown comes from the server's one read (signup_load); nothing on
// this page decides a status for itself.

import { SUPPORT_EMAIL } from './config.js';
import { PLANS } from './data.js';
import { api, requireLogin, clearSession, withApp, logout, esc, rupees, prettyPhone } from './session.js';
import { createGateway } from './gateway.js';
import { createBank } from './bank.js';

const $ = (s) => document.querySelector(s);
// 0138: the cycle of the order made, else the one chosen in the wizard.
const cycleOf = (d) => (d.amount_paise ? d.billing_cycle : d.data?.billing?.cycle) === 'yearly' ? 'yearly' : 'monthly';
const yearlyOf = (monthly) => Math.round(monthly * 12 * 0.9);
// What the first payment buys, in words: "first month", "first year", "14-day trial".
function boughtWords(d) {
  if (d.trial_days) return `${d.trial_days}-day trial`;
  return cycleOf(d) === 'yearly' ? 'first year' : 'first month';
}
const session = requireLogin('/account');

const MILESTONES = [
  { key: 'account', label: 'Account' },
  { key: 'apply', label: 'Application' },
  { key: 'pay', label: 'Payment' },
  { key: 'review', label: 'Our review' },
  { key: 'live', label: 'Live' },
];
// Which milestone each server stage has REACHED (0124 app.signup_stage).
const REACHED = { account: 0, plan: 0, wizard: 1, ready: 1, checkout: 2, paid: 3, review: 3, live: 4 };
// The picture beside "what to do next" (Icons8 3D Fluency, img/i8).
const ART = { account: 'clipboard', plan: 'clipboard', wizard: 'clipboard', ready: 'inspection', checkout: 'card', paid: 'hourglass', review: 'hourglass', live: 'rocket' };

let D = null;
const gateway = createGateway({ onSaved: () => load() });
const bank = createBank({
  session: () => (session ? withApp(session) : null),
  onChange: () => {
    const el = $('#bank');
    if (!el) return;
    const id = document.activeElement?.id;
    el.innerHTML = bank.view({ locked: D?.stage === 'live' });
    renderAttention();
    if (id) document.getElementById(id)?.focus();
  },
});

/** What the owner should do next, as glowing cards: red now, yellow soon. */
function attention() {
  if (!D) return [];
  const a = [];
  const paid = ['paid', 'review', 'live'].includes(D.stage);
  const b = bank.bank;
  if (b?.status === 'failed') a.push({ level: 'red', title: 'Your bank account could not be verified', text: 'Check the account number and IFSC below, or send us a photo of a cancelled cheque.', href: '#bank-sec' });
  if (paid && !D.gateway?.added) a.push({ level: D.stage === 'live' ? 'red' : 'yellow', title: 'Add your Razorpay keys', text: 'Without them your customers cannot pay you or top up their wallet in the app.', href: '#gw-sec' });
  if (paid && D.gateway?.added && D.gateway?.mode === 'test') a.push({ level: 'yellow', title: 'Your Razorpay keys are TEST keys', text: 'Test keys take no real money. Swap them for live keys before you go live.', href: '#gw-sec' });
  if (bank.loaded && !bank.bank && D.stage !== 'account' && D.stage !== 'plan') a.push({ level: 'yellow', title: 'Add your bank account', text: 'So we can help if a settlement from your gateway goes missing.', href: '#bank-sec' });
  if (D.review_note) a.push({ level: 'yellow', title: 'Our team left you a note', text: 'Read it below and reply by email.', href: '#note' });
  return a;
}

function renderAttention() {
  const el = $('#attn');
  if (!el) return;
  const a = attention();
  el.innerHTML = a.length
    ? `<div class="attn-board">${a.map((x) => `<a class="attn ${x.level}" href="${x.href}"><span class="attn-dot" aria-hidden="true"></span>
        <span class="attn-body"><b>${esc(x.title)}</b><small>${esc(x.text)}</small></span><span class="arrow" aria-hidden="true">→</span></a>`).join('')}</div>`
    : '';
}

const FIELD_NAMES = {
  'owner.name': 'your name', 'owner.email': 'your email', 'salon.display_name': 'salon name',
  'salon.legal_name': 'business name', 'salon.phone': 'salon phone', 'salon.address.line1': 'address',
  'salon.address.city': 'city', 'salon.address.state': 'state', 'salon.address.pincode': 'PIN code',
  'salon.gst_number': 'GSTIN', hours: 'opening hours', services: 'services', stylists: 'stylists',
  privacy: 'privacy contact', languages: 'languages', 'brand.colour': 'brand colour', consent: 'the terms',
};

function next() {
  const s = D.stage;
  const missing = (D.missing || []).map((k) => FIELD_NAMES[k] || k);
  if (s === 'account' || s === 'plan') {
    return { title: 'Start your application', text: 'Choose a plan, then tell us about your salon: hours, services, team and look. It takes about 10 minutes and saves as you go.', cta: 'Start now', href: '/start' };
  }
  if (s === 'wizard') {
    return { title: 'Continue your application', text: missing.length ? `Still to fill in: ${esc(missing.slice(0, 5).join(', '))}${missing.length > 5 ? '…' : ''}.` : 'Pick up where you left off.', cta: 'Continue', href: '/start' };
  }
  if (s === 'ready') {
    return { title: 'Everything is filled in', text: 'Review your details and pay. A coupon code goes in on the payment step. Your salon is created the moment the payment is confirmed.', cta: 'Review and pay', href: '/start' };
  }
  if (s === 'checkout') {
    return { title: 'Only the payment is left', text: `Pay ${rupees((D.amount_paise || PLANS[D.plan]?.price * 100) / 100)} for your ${boughtWords(D)}${D.coupon_code ? ` (code ${esc(D.coupon_code)})` : ''}. If you already paid, open it and tap “I’ve paid. Check again”.`, cta: 'Go to payment', href: '/start' };
  }
  if (s === 'paid') {
    return { title: 'Payment received', text: `We’re finishing setting up your salon and will call you on ${esc(prettyPhone(D.owner_phone))}. You don’t need to pay again.` };
  }
  if (s === 'review') {
    return { title: 'We’re reviewing your salon', text: `Your salon is created and waiting for our team to switch it on, usually within one working day. We’ll email you the moment it’s live.${D.gateway?.added ? '' : ' Meanwhile, add your payment keys below so customers can pay you online from day one.'}` };
  }
  return { title: `${esc(D.salon_name)} is live`, text: 'Run your salon from the salon panel here on the website, or install the Cray Salon app and choose “Sign in as salon owner”. Either way: your salon code, then this number.', cta: 'Open the salon panel', href: '/panel' };
}

function render() {
  if (!D) return;
  const at = REACHED[D.stage] ?? 0;
  const n = next();
  const plan = PLANS[D.plan];
  const paid = ['paid', 'review', 'live'].includes(D.stage);
  const first = (D.owner_name || '').split(/\s+/)[0];

  $('#dash').innerHTML = `
    <div class="dash-head">
      <h1>${first ? `Hi ${esc(first)}` : 'Your salon'}</h1>
      <p class="sub">${esc(D.salon_name || 'Your salon')}${D.city ? ` · ${esc(D.city)}` : ''}</p>
    </div>

    <ol class="miles" aria-label="Where your application stands">
      ${MILESTONES.map((m, i) => `<li class="${i < at || D.stage === 'live' ? 'done' : i === at ? 'cur' : ''}" ${i === at ? 'aria-current="step"' : ''}>
        <span class="n">${i < at || D.stage === 'live' ? '✓' : i + 1}</span>${m.label}</li>`).join('')}
    </ol>

    <div id="attn"></div>

    ${D.review_note ? `<section class="card-step note" id="note"><h2>A note from our team</h2>
      <p style="white-space:pre-wrap">${esc(D.review_note)}</p>
      <p class="hint">${new Date(D.review_note_at).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' })} · Reply to <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a></p></section>` : ''}

    <section class="card-step lead-card">
      <div>
        <h2>${n.title}</h2>
        <p>${n.text}</p>
        ${D.join_code ? `<div class="code-box">${esc(D.join_code)}</div><p class="hint">Your salon code. Customers type it or scan your QR to join.</p>` : ''}
        ${n.href ? `<a class="btn accent" href="${n.href}">${n.cta} <span class="arrow" aria-hidden="true">→</span></a>` : ''}
      </div>
      <img class="lead-art" src="/img/i8/${ART[D.stage] || 'clipboard'}.webp" alt="" width="132" height="132">
    </section>

    <section class="card-step" id="gw-sec">
      <h2>Online payments</h2>
      <p class="sub">Customers top up their wallet and pay for visits in your app. The money goes straight to <b>your own</b> payment gateway account, never through us.</p>
      <div id="gw">${gateway.view(D.gateway, D.webhook_url)}</div>
    </section>

    <section class="card-step" id="bank-sec">
      <h2>Bank account</h2>
      <p class="sub">Where your payment gateway sends your money. We check it once with your bank${D.stage === 'live' ? '. Your salon is live, so changes go through our team' : ''}.</p>
      <div id="bank">${bank.view({ locked: D.stage === 'live' })}</div>
    </section>

    <div class="dash-grid">
      <section class="card-step">
        <h2>Plan</h2>
        ${D.plan_chosen || paid
          ? `<p><b>${esc(plan?.name || D.plan)}</b> · ${cycleOf(D) === 'yearly'
            ? `<span class="num">${rupees(yearlyOf(plan?.price || 0))}</span> a year (10% off)`
            : `<span class="num">${rupees(plan?.price)}</span> a month`} · no setup fee</p>`
          : '<p>Not chosen yet · no setup fee</p>'}
        ${paid ? `<p class="hint">${boughtWords(D).replace(/^./, (c) => c.toUpperCase())} paid${D.paid_at ? ` on ${new Date(D.paid_at).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })}` : ''}${D.coupon_code ? ` with code ${esc(D.coupon_code)}` : ''}${D.bonus_days ? `, plus ${D.bonus_days} extra days` : ''}.${D.paid_until ? ` Paid until ${new Date(D.paid_until).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })}.` : ''}</p>`
          : `<a class="linkbtn" href="/start?step=plan">${D.plan_chosen ? 'Change plan' : 'Choose a plan'}</a>`}
      </section>
      <section class="card-step">
        <h2>Your account</h2>
        <p>${esc(D.owner_name || '')}<br>${esc(prettyPhone(D.owner_phone))}${D.city ? `<br>${esc(D.city)}` : ''}</p>
        <p class="hint">${D.emails_off ? 'Reminder emails are off.' : 'If you leave the application unfinished, we send at most three reminder emails.'}</p>
      </section>
    </div>
    <section class="card-step" id="data-sec">
      <h2>Your data</h2>
      ${dataView()}
    </section>
    <p class="hint" style="text-align:center;margin-top:28px">Questions? Write to <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a></p>`;
}

// DPDP s.12 (0137): before payment, the owner erases their own application
// from here - as easily as they filled it in. After payment the salon exists
// behind an invoice, so erasure goes through Crayora and keeps the books.
let delState = 'idle'; // idle | ask | busy | error
function dataView() {
  const unpaid = !['paid', 'provisioned'].includes(D.status);
  const notice = `<p class="hint">How we use your details, how long we keep them and your rights: <a href="/privacy">privacy notice</a>.</p>`;
  if (!unpaid) {
    return `<p>To get a copy of your details, correct them, or close your account and erase them, write to
      <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a> from your email on file. We keep invoices and payment records as the law requires.</p>${notice}`;
  }
  if (delState === 'ask' || delState === 'busy' || delState === 'error') {
    return `<div class="alert err" role="alert">
        <p style="margin:0 0 10px"><b>Delete your application?</b> Your details, salon information, logo, bank account and payment keys
        are erased now. This cannot be undone. You can always apply again.</p>
        ${delState === 'error' ? '<p style="margin:0 0 10px">That didn’t work. Please try again.</p>' : ''}
        <button class="btn small" type="button" data-del-yes ${delState === 'busy' ? 'disabled' : ''}>${delState === 'busy' ? 'Deleting…' : 'Yes, delete everything'}</button>
        <button class="linkbtn" type="button" data-del-no style="margin-left:12px">Keep it</button>
      </div>${notice}`;
  }
  return `<p>Changed your mind? You can delete your application and everything in it. If you leave it untouched for 90 days, we delete it for you.</p>
    <button class="linkbtn" type="button" data-del-ask>Delete my application</button>${notice}`;
}

function renderData() {
  const el = document.querySelector('#data-sec');
  if (el) el.innerHTML = `<h2>Your data</h2>${dataView()}`;
}

async function deleteApplication() {
  delState = 'busy';
  renderData();
  const r = await api('delete', withApp(session));
  if (r.ok) {
    clearSession();
    $('#dash').innerHTML = `<div class="dash-head"><h1>Deleted</h1>
      <p class="sub">Your application and everything in it has been erased. Thank you for considering Cray Salon.</p></div>
      <a class="btn ghost" href="/">Back to the home page</a>`;
    return;
  }
  delState = 'error';
  renderData();
  if (r.status === 409) load();
}

function renderGateway() {
  const el = $('#gw');
  if (el) el.innerHTML = gateway.view(D.gateway, D.webhook_url);
}

async function load() {
  const r = await api('load', withApp(session));
  if (r.status === 401) { clearSession(); location.replace('/login?next=/account'); return; }
  if (!r.ok) {
    $('#dash').innerHTML = `<div class="alert err">We couldn’t load your account just now. <button class="linkbtn" type="button" data-retry>Try again</button></div>`;
    return;
  }
  D = r.body;
  render();
  renderAttention();
  if (D.stage !== 'account' && D.stage !== 'plan') bank.load();
}

document.addEventListener('click', async (ev) => {
  const t = ev.target.closest('button');
  if (!t) return;
  if ('logout' in t.dataset) { logout(); return; }
  if ('retry' in t.dataset) { load(); return; }
  if ('delAsk' in t.dataset) { delState = 'ask'; renderData(); return; }
  if ('delNo' in t.dataset) { delState = 'idle'; renderData(); return; }
  if ('delYes' in t.dataset) { await deleteApplication(); return; }
  if (bank.click(t)) return;
  await gateway.click(t, renderGateway);
});
document.addEventListener('input', (ev) => { if (!bank.input(ev.target)) gateway.input(ev.target); });
document.addEventListener('change', (ev) => { if (!bank.change(ev.target)) gateway.change(ev.target, renderGateway); });

if (session) load();
