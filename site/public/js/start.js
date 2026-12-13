// The salon application: one step at a time, saved to the server as you go.
//
// The rules the page keeps, and the server keeps again (0123, 0124):
//   * nobody reaches this form without an account - a number verified by OTP
//     on /login (0124); the form is the account's application;
//   * nothing reaches payment with a required field missing - the server's
//     checkout refuses an incomplete application whatever this page says;
//   * the success screen is drawn ONLY from the server's answer after it has
//     confirmed the payment with Razorpay. There is no client-side way to it.

import { SUPPORT_EMAIL } from './config.js';
import { PLANS, presetsFor, presetGroups, STATES, GST_STATE, gstinValid, emailSuggestion, BRAND_COLOURS, DAYS } from './data.js';
import { api, requireLogin, setSession, clearSession } from './session.js';
import { createGateway } from './gateway.js';
import { createBank } from './bank.js';

const STEPS = [
  { key: 'plan', label: 'Choose a plan' },
  { key: 'you', label: 'You & your number' },
  { key: 'salon', label: 'Salon details' },
  { key: 'hours', label: 'Opening hours' },
  { key: 'menu', label: 'Services & team' },
  { key: 'look', label: 'Logo & language' },
  { key: 'payments', label: 'Online payments' },
  { key: 'bank', label: 'Bank account' },
  { key: 'review', label: 'Review & agree' },
  { key: 'pay', label: 'Payment' },
];
const TERMS_VERSION = '2026-12-08.2';

const $ = (sel, el = document) => el.querySelector(sel);
const $$ = (sel, el = document) => [...el.querySelectorAll(sel)];
const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const rupees = (n) => '₹' + Number(n || 0).toLocaleString('en-IN');
const digits = (v) => String(v ?? '').replace(/\D+/g, '');
const EMAIL = /^[^@\s]+@[^@\s]+\.[a-z]{2,}$/i;
const MOBILE = /^[6-9][0-9]{9}$/;
const HHMM = /^([01][0-9]|2[0-3]):[0-5][0-9]$/;
const PAN = /^[A-Z]{5}[0-9]{4}[A-Z]$/;
const TAN = /^[A-Z]{4}[0-9]{5}[A-Z]$/;
const UDYAM = /^UDYAM-[A-Z]{2}-[0-9]{2}-[0-9]{7}$/;

const everyDay = () => DAYS.map((_, day) => ({ day, open: true, starts: '10:00', ends: '20:00' }));

// 0138 (ADR-45): a year is twelve months at 10% off, rounded to the rupee -
// the same sum the server makes, which is the one that is charged.
const YEARLY_OFF = 0.1;
const yearly = (monthly) => Math.round(monthly * 12 * (1 - YEARLY_OFF));
const priceOf = (code, cycle) => (cycle === 'yearly' ? yearly(PLANS[code].price) : PLANS[code].price);
const perWord = (cycle) => (cycle === 'yearly' ? 'year' : 'month');

const COUPON_ERRORS = {
  not_found: 'We don’t recognise that code. Check it and try again.',
  expired: 'That code has expired.',
  not_started: 'That code isn’t active yet.',
  wrong_plan: 'That code isn’t for this plan.',
  wrong_cycle: 'That code isn’t for this billing period.',
  not_for_you: 'That code was made for a different mobile number.',
  already_used: 'This number has already used that code.',
  used_up: 'That code has been fully used.',
  too_many: 'Too many codes tried. Please wait an hour and try again.',
};

const S = {
  step: 0,
  max: 0,
  // No plan until the owner picks one: the dearest is never pre-picked (dark patterns).
  plan: '',
  // Monthly unless the owner chooses yearly: a longer term is never pre-picked.
  cycle: 'monthly',
  coupon: '',         // the code applied to this checkout
  couponInput: '',
  couponErr: '',
  app: null,          // { id, token } - the account's session (0124)
  status: 'draft',
  phone: '',
  gw: null,           // the salon's gateway, as the server describes it
  webhookUrl: '',
  d: {
    owner: { name: '', email: '' },
    salon: {
      display_name: '', legal_name: '', same_legal: true, kind: 'unisex', phone: '', email: '',
      address: { line1: '', line2: '', city: '', state: '', pincode: '' }, gst_number: '',
      registered: false, pan_number: '', tan_number: '', udyam_number: '',
    },
    hours: everyDay(),
    services: [],
    stylists: [],
    brand: { colour: '#7A2E4D', logo: null, suggested: null },
    languages: ['en', 'hi'],
    privacy: { same_as_owner: true, name: '', email: '', phone: '' },
    consent: { terms: false, dpa: false, version: TERMS_VERSION },
  },
  errors: {},
  flash: null,        // { kind: 'err'|'info'|'ok', text }
  busy: false,
  checkout: null,
  done: null,         // { code, pending }
  pinNote: '',
};

// ---------------------------------------------------------------------------
// Server
// ---------------------------------------------------------------------------

const withApp = () => ({ application_id: S.app.id, token: S.app.token });

function remember() {
  setSession({ plan: S.plan, cycle: S.cycle });
}

const gateway = createGateway({ onSaved: () => refreshGateway() });
// Re-render keeps the box being typed in focused: the IFSC lookup answers mid-word.
const bank = createBank({
  session: () => (S.app ? withApp() : null),
  onChange: () => {
    const id = document.activeElement?.id;
    render();
    if (id) document.getElementById(id)?.focus();
  },
});
async function refreshGateway() {
  const r = await api('load', withApp());
  if (r.ok) { S.gw = r.body.gateway; S.webhookUrl = r.body.webhook_url || ''; }
  render();
}

/** The form as the server stores it (0123's signup_missing reads this shape). */
function payload() {
  const d = structuredClone(S.d);
  if (d.salon.same_legal) d.salon.legal_name = d.salon.display_name;
  if (d.privacy.same_as_owner) {
    d.privacy.name = d.owner.name;
    d.privacy.email = d.owner.email;
    d.privacy.phone = S.phone;
  }
  // Tax IDs only for a registered business (0132); an unregistered one sends none.
  for (const k of ['gst_number', 'pan_number', 'tan_number', 'udyam_number']) {
    d.salon[k] = d.salon.registered ? String(d.salon[k] || '').toUpperCase().trim() : '';
  }
  d.services = d.services.map((s) => ({
    name: s.name.trim(), category: s.category || '', price_rupees: String(digits(s.price) || ''),
    duration_minutes: String(digits(s.mins) || ''), repeat_days: s.repeat ? String(s.repeat) : '',
  }));
  delete d.brand.suggested;
  // What the owner chose to be billed: kept with the form, priced by the server.
  d.billing = { cycle: S.cycle };
  return d;
}

let saveTimer = null;
let saving = null;
function scheduleSave() {
  if (!S.app || S.status === 'paid' || S.status === 'provisioned') return;
  setSaved('busy');
  clearTimeout(saveTimer);
  saveTimer = setTimeout(saveNow, 700);
}
async function saveNow() {
  clearTimeout(saveTimer);
  if (!S.app) return true;
  saving = api('save', { ...withApp(), plan: PLANS[S.plan] ? S.plan : null, data: payload() });
  const r = await saving;
  saving = null;
  if (r.ok) { setSaved('ok'); return true; }
  if (r.status === 401) { toLogin(); return false; }
  if (r.body.error === 'too_large') flash('err', 'The logo is too large. Try a smaller image.');
  else if (r.body.error === 'locked') { /* paid: nothing to save */ }
  else setSaved('fail');
  return r.ok;
}
function setSaved(state) {
  const el = $('#saved');
  if (!el) return;
  el.className = 'saved ' + (state === 'ok' ? 'ok' : state === 'busy' ? 'busy' : '');
  el.textContent = !S.app ? '' : state === 'ok' ? 'Saved' : state === 'busy' ? 'Saving…' : state === 'fail' ? 'Not saved, retrying' : '';
  if (state === 'fail') setTimeout(scheduleSave, 3000);
}
/** The session ended (logged out elsewhere, or 30 days unused): log in again. Nothing typed is lost - it was saved. */
function toLogin() {
  clearSession();
  location.replace(`/login?next=${encodeURIComponent('/start')}`);
}

// ---------------------------------------------------------------------------
// Validation: one function per step. The server checks again.
// ---------------------------------------------------------------------------

function validate(i) {
  const e = {};
  const d = S.d;
  switch (STEPS[i].key) {
    case 'plan':
      if (!PLANS[S.plan]) e.plan = 'Choose a plan.';
      break;
    case 'you':
      if (d.owner.name.trim().length < 2) e['owner.name'] = 'Enter your full name.';
      if (!EMAIL.test(d.owner.email.trim())) e['owner.email'] = 'Enter an email address we can write to.';
      break;
    case 'salon': {
      const s = d.salon;
      if (s.display_name.trim().length < 2) e['salon.display_name'] = 'Enter your salon’s name.';
      if (!s.same_legal && s.legal_name.trim().length < 2) e['salon.legal_name'] = 'Enter the registered business name.';
      if (!MOBILE.test(digits(s.phone))) e['salon.phone'] = 'Enter a 10-digit mobile number.';
      if (s.address.line1.trim().length < 3) e['salon.address.line1'] = 'Enter the shop address.';
      if (!/^[1-9][0-9]{5}$/.test(s.address.pincode)) e['salon.address.pincode'] = 'Enter the 6-digit PIN code.';
      if (s.address.city.trim().length < 2) e['salon.address.city'] = 'Enter the city.';
      if (!s.address.state) e['salon.address.state'] = 'Choose the state.';
      if (s.registered) {
        const g = (s.gst_number || '').toUpperCase().trim();
        const pan = (s.pan_number || '').toUpperCase().trim();
        const tan = (s.tan_number || '').toUpperCase().trim();
        const udyam = (s.udyam_number || '').toUpperCase().trim();
        if (g && !gstinValid(g)) e['salon.gst_number'] = 'This GSTIN doesn’t check out. Look at each character again, or leave it empty.';
        if (pan && !PAN.test(pan)) e['salon.pan_number'] = 'A PAN looks like ABCDE1234F: 5 letters, 4 numbers, 1 letter.';
        if (g && pan && gstinValid(g) && PAN.test(pan) && g.slice(2, 12) !== pan) e['salon.pan_number'] = 'This PAN is not the one inside your GSTIN (its characters 3 to 12). Check both.';
        if (tan && !TAN.test(tan)) e['salon.tan_number'] = 'A TAN looks like ABCD12345E: 4 letters, 5 numbers, 1 letter.';
        if (udyam && !UDYAM.test(udyam)) e['salon.udyam_number'] = 'An Udyam number looks like UDYAM-OD-03-0012345.';
        if (!g && !pan && !udyam) e['salon.gst_number'] = 'Enter at least your GSTIN or PAN, or untick “registered business”.';
      }
      if (s.email && !EMAIL.test(s.email.trim())) e['salon.email'] = 'Check this email address.';
      break;
    }
    case 'hours': {
      const open = d.hours.filter((h) => h.open);
      if (!open.length) e.hours = 'Open at least one day a week.';
      for (const h of open) {
        if (!HHMM.test(h.starts) || !HHMM.test(h.ends) || h.ends <= h.starts) {
          e.hours = `${DAYS[h.day]}: closing time must be after opening time.`;
          break;
        }
      }
      break;
    }
    case 'menu':
      if (!d.services.length) e.services = 'Add at least one service. Tap a suggestion above to add it in one go.';
      d.services.forEach((s, i2) => {
        if (!s.name.trim()) e[`svc.${i2}.name`] = 'Name';
        const p = digits(s.price);
        if (p === '' || Number(p) > 999999) e[`svc.${i2}.price`] = 'Price';
        const m = Number(digits(s.mins));
        if (!(m >= 5 && m <= 600)) e[`svc.${i2}.mins`] = '5–600';
      });
      if (Object.keys(e).some((k) => k.startsWith('svc.'))) e.services = e.services || 'Fill the highlighted boxes. Prices are in rupees and times in minutes (5 to 600).';
      break;
    case 'look':
      if (!d.languages.length) e.languages = 'Choose at least one language.';
      if (!/^#[0-9A-Fa-f]{6}$/.test(d.brand.colour)) e['brand.colour'] = 'Choose a colour.';
      break;
    case 'review': {
      const p = d.privacy;
      if (!p.same_as_owner) {
        if (p.name.trim().length < 2) e['privacy.name'] = 'Enter who answers privacy questions.';
        if (!EMAIL.test(p.email.trim()) && !MOBILE.test(digits(p.phone))) e['privacy.email'] = 'Give an email or a mobile number for them.';
      }
      if (!d.consent.terms) e['consent.terms'] = 'Please accept the subscription terms.';
      if (!d.consent.dpa) e['consent.dpa'] = 'Please accept the data processing terms.';
      break;
    }
  }
  return e;
}

/** Which step a server-side "missing" key belongs to (0123 signup_missing). */
function stepForMissing(k) {
  if (k.startsWith('owner')) return 1;
  if (k.startsWith('salon')) return 2;
  if (k === 'hours') return 3;
  if (k === 'services' || k === 'stylists') return 4;
  if (k === 'languages' || k.startsWith('brand')) return 5;
  return STEPS.findIndex((x) => x.key === 'review');
}

function firstInvalid() {
  for (let i = 0; i < STEPS.length - 1; i++) if (Object.keys(validate(i)).length) return i;
  return STEPS.length - 1;
}

// ---------------------------------------------------------------------------
// Navigation
// ---------------------------------------------------------------------------

function flash(kind, text) { S.flash = kind ? { kind, text } : null; }

function go(i, { force = false } = {}) {
  if (!force) {
    if (i > S.max) return;
    if (i >= 2 && !S.app) return;
  }
  S.step = i;
  S.errors = {};
  if (S.flash && S.flash.kind !== 'err') S.flash = null;
  render();
  window.scrollTo({ top: 0, behavior: 'smooth' });
  if (STEPS[i].key === 'pay') prepareCheckout();
  if (STEPS[i].key === 'bank') bank.load();
}

async function next() {
  const e = validate(S.step);
  S.errors = e;
  if (Object.keys(e).length) {
    flash(null);
    render();
    const first = $('.f.bad input, .f.bad select, .bad input, [data-err]');
    first?.focus?.();
    return;
  }
  flash(null);
  if (S.app) await saveNow();
  const n = Math.min(S.step + 1, STEPS.length - 1);
  S.max = Math.max(S.max, n);
  go(n);
}

// ---------------------------------------------------------------------------
// Rendering
// ---------------------------------------------------------------------------

function field({ id, label, req = false, input, hint = '', full = false, errKey = id }) {
  const err = S.errors[errKey];
  return `<div class="f ${full ? 'full' : ''} ${err ? 'bad' : ''}">
    <label for="${id}">${esc(label)}${req ? ' <span class="star" aria-hidden="true">*</span>' : ''}</label>
    ${input}
    ${err ? `<div class="err" id="${id}-err">${esc(err)}</div>` : ''}
    ${hint ? `<div class="hint" ${err ? 'hidden' : ''}>${hint}</div>` : ''}
  </div>`;
}
const text = (id, bind, val, attrs = '') =>
  `<input type="text" id="${id}" data-bind="${bind}" value="${esc(val)}" ${attrs}>`;

function renderTracker() {
  const done = (i) => !!S.done || i < S.max || (i <= S.max && i !== S.step && !Object.keys(validate(i)).length);
  const pct = S.done ? 100 : Math.round((Math.min(S.max, STEPS.length - 1) / (STEPS.length - 1)) * 100);
  const p = PLANS[S.plan];
  $('#tracker').innerHTML = `
    <div class="pct"><span>Your application</span><span class="num">${pct}%</span></div>
    <div class="meter" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}"><i style="width:${pct}%"></i></div>
    <ol>${STEPS.map((s, i) => {
      const reachable = i <= S.max && (i < 2 || S.app) && !S.done;
      const cls = S.done ? 'done' : i === S.step ? 'cur' : done(i) ? 'done' : '';
      return `<li class="${cls}"><button type="button" data-go="${i}" ${reachable ? '' : 'disabled'} ${i === S.step ? 'aria-current="step"' : ''}>
        <span class="n">${cls === 'done' ? '✓' : i + 1}</span>${esc(s.label)}</button></li>`;
    }).join('')}</ol>
    <div class="plan-pill">${p
      ? `Plan: <b>${esc(p.name)}</b> · <span class="num">${rupees(priceOf(S.plan, S.cycle))}</span>/${perWord(S.cycle)}<br>${S.cycle === 'yearly' ? 'Billed yearly, 10% off · ' : ''}`
      : 'Plan: not chosen yet<br>'}No setup fee</div>`;
  // On a phone the steps are one scrolling row: keep the current one in view.
  const cur = $('#tracker li.cur');
  const row = $('#tracker ol');
  if (cur && row && row.scrollWidth > row.clientWidth) {
    row.scrollLeft = cur.offsetLeft - (row.clientWidth - cur.offsetWidth) / 2;
  }
}

function render() {
  renderTracker();
  const host = $('#step');
  if (S.done) { host.innerHTML = viewDone(); return; }
  const key = STEPS[S.step].key;
  const body = {
    plan: viewPlan, you: viewYou, salon: viewSalon, hours: viewHours,
    menu: viewMenu, look: viewLook, payments: viewPayments, bank: viewBank, review: viewReview, pay: viewPay,
  }[key]();
  const f = S.flash ? `<div class="alert ${S.flash.kind}" role="alert">${S.flash.text}</div>` : '';
  const isPay = key === 'pay';
  host.innerHTML = `
    <div class="step-k">Step ${S.step + 1} of ${STEPS.length}</div>
    ${f}${body}
    <div class="nav-row">
      <div class="left">${S.step > 0 ? `<button class="btn ghost small" type="button" data-back>← Back</button>` : ''}</div>
      ${isPay ? '' : `<button class="btn accent" type="button" data-next ${S.busy ? 'disabled' : ''}>
        ${key === 'review' ? 'Continue to payment' : (key === 'payments' && !S.gw?.added) || (key === 'bank' && !bank.bank) ? 'Skip for now' : 'Continue'} <span class="arrow" aria-hidden="true">→</span></button>`}
    </div>`;
  setSaved(S.app ? 'ok' : '');
}

// --- 1. plan --------------------------------------------------------------
function viewPlan() {
  const y = S.cycle === 'yearly';
  return `<h1>Choose your plan</h1>
  <p class="sub">No setup fee. Pay monthly, or pay for a year and get 10% off. You can change plan later.</p>
  <div class="seg cycle-pick" role="radiogroup" aria-label="Billing">
    <label><input type="radio" name="cycle" value="monthly" data-cycle ${y ? '' : 'checked'}><span>Monthly</span></label>
    <label><input type="radio" name="cycle" value="yearly" data-cycle ${y ? 'checked' : ''}><span>Yearly · 10% off</span></label>
  </div>
  <div class="plan-pick" role="radiogroup" aria-label="Plan">
    ${Object.entries(PLANS).map(([code, p]) => `
      <label>${p.tag ? `<span class="tag">${p.tag}</span>` : ''}
        <input type="radio" name="plan" value="${code}" data-plan ${S.plan === code ? 'checked' : ''}>
        <b>${p.name}</b>
        <div class="pp num">${rupees(priceOf(code, S.cycle))} <small>/ ${perWord(S.cycle)}</small></div>
        ${y ? `<div class="save num">${rupees(p.price * 12)} for 12 months · you save ${rupees(p.price * 12 - yearly(p.price))}</div>` : ''}
        <ul>${p.points.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>
      </label>`).join('')}
  </div>
  ${y ? '<p class="hint" style="margin-top:14px">Paid once for the year. It renews yearly at the same discount, and you can move to monthly before it renews.</p>' : ''}
  <p class="hint" style="margin-top:16px"><a href="/#pricing" target="_blank" rel="noopener">Compare every feature</a></p>`;
}

// --- 2. you ---------------------------------------------------------------
function viewYou() {
  const o = S.d.owner;
  const sug = emailSuggestion(o.email);
  const pretty = S.phone ? `+91 ${S.phone.slice(0, 5)} ${S.phone.slice(5)}` : '';
  return `<h1>About you</h1>
  <p class="sub">You’ll be the salon’s owner in the app.</p>
  <p class="req-note">Fields marked <b>*</b> are required.</p>
  <div class="fields">
    ${field({ id: 'oname', label: 'Your full name', req: true, errKey: 'owner.name', input: text('oname', 'owner.name', o.name, 'autocomplete="name" placeholder="Asha Rao"') })}
    ${field({ id: 'oemail', label: 'Email', req: true, errKey: 'owner.email',
      input: `<input type="email" id="oemail" data-bind="owner.email" value="${esc(o.email)}" autocomplete="email" placeholder="you@example.com">`,
      hint: sug ? `<span class="suggest">Did you mean <button type="button" data-fixemail="${esc(sug)}">${esc(sug)}</button>?</span>` : 'Receipts and updates about your salon go here.' })}
    <div class="full"><div class="verified">✓ ${esc(pretty)} is verified. This number is your owner login in the app.</div></div>
  </div>`;
}

// --- 3. salon -------------------------------------------------------------
function viewSalon() {
  const s = S.d.salon;
  const a = s.address;
  const g = (s.gst_number || '').toUpperCase().trim();
  const gHint = g.length >= 2 && GST_STATE[g.slice(0, 2)] && gstinValid(g)
    ? `<span class="ok-line">✓ Valid GSTIN · ${esc(GST_STATE[g.slice(0, 2)])}</span>`
    : 'Only if your salon is GST-registered. It goes on your customers’ tax invoices.';
  return `<h1>Your salon</h1>
  <p class="sub">This is how your salon appears in the app and on receipts.</p>
  <p class="req-note">Fields marked <b>*</b> are required.</p>
  <div class="fields">
    ${field({ id: 'sname', label: 'Salon name', req: true, errKey: 'salon.display_name', full: true,
      input: text('sname', 'salon.display_name', s.display_name, 'placeholder="Glow Studio" autocomplete="organization"'),
      hint: 'Exactly as customers know it. Shown at the top of the app.' })}
    <div class="full"><label class="check"><input type="checkbox" data-same-legal ${s.same_legal ? 'checked' : ''}> The registered business name is the same</label></div>
    ${s.same_legal ? '' : field({ id: 'lname', label: 'Registered business name', req: true, errKey: 'salon.legal_name', full: true,
      input: text('lname', 'salon.legal_name', s.legal_name, 'placeholder="Glow Studio LLP"'), hint: 'As on your shop licence, GST or bank account.' })}
    <div class="f full"><span class="lbl">Who do you serve? <span class="star">*</span></span>
      <div class="seg" role="radiogroup">
        ${[['unisex', 'Everyone (unisex)'], ['women', 'Women'], ['men', 'Men']].map(([v, l]) =>
          `<label><input type="radio" name="kind" value="${v}" data-kind ${s.kind === v ? 'checked' : ''}><span>${l}</span></label>`).join('')}
      </div><div class="hint">We use this to suggest your services in a later step.</div></div>
    ${field({ id: 'sphone', label: 'Salon phone', req: true, errKey: 'salon.phone',
      input: `<div class="prefix"><span>+91</span><input type="tel" id="sphone" inputmode="numeric" data-bind="salon.phone" value="${esc(s.phone)}" maxlength="10"></div>`,
      hint: 'Customers see this to call you.' })}
    ${field({ id: 'semail', label: 'Salon email', errKey: 'salon.email',
      input: `<input type="email" id="semail" data-bind="salon.email" value="${esc(s.email)}" placeholder="${esc(S.d.owner.email || 'hello@yoursalon.in')}">`,
      hint: 'Optional. We’ll use your own email if this is empty.' })}
    ${field({ id: 'line1', label: 'Shop address', req: true, errKey: 'salon.address.line1', full: true,
      input: text('line1', 'salon.address.line1', a.line1, 'placeholder="Shop 4, 12 MG Road" autocomplete="address-line1"') })}
    ${field({ id: 'line2', label: 'Area / landmark', full: true, input: text('line2', 'salon.address.line2', a.line2, 'placeholder="Near City Mall, Saheed Nagar" autocomplete="address-line2"') })}
    ${field({ id: 'pin', label: 'PIN code', req: true, errKey: 'salon.address.pincode',
      input: `<input type="text" id="pin" inputmode="numeric" maxlength="6" data-bind="salon.address.pincode" data-pin value="${esc(a.pincode)}" autocomplete="postal-code" placeholder="751007">`,
      hint: S.pinNote || 'We’ll fill in the city and state for you.' })}
    ${field({ id: 'city', label: 'City', req: true, errKey: 'salon.address.city', input: text('city', 'salon.address.city', a.city, 'autocomplete="address-level2"') })}
    ${field({ id: 'state', label: 'State', req: true, errKey: 'salon.address.state',
      input: `<select id="state" data-bind="salon.address.state"><option value="">Choose…</option>${STATES.map((x) => `<option ${a.state === x ? 'selected' : ''}>${esc(x)}</option>`).join('')}</select>` })}
    <div class="full"><label class="check"><input type="checkbox" data-registered ${s.registered ? 'checked' : ''}> My salon is a registered business (GST, PAN or Udyam)</label>
      <div class="hint" style="margin-top:6px">Not registered? Leave this unticked. Many small salons aren’t, and that’s fine.</div></div>
    ${s.registered ? `
    ${field({ id: 'gst', label: 'GSTIN', errKey: 'salon.gst_number',
      input: `<input type="text" id="gst" data-bind="salon.gst_number" data-gst data-upper value="${esc(s.gst_number)}" maxlength="15" style="text-transform:uppercase" placeholder="21ABCDE1234F1Z5">`,
      hint: gHint })}
    ${field({ id: 'pan', label: 'Business PAN', errKey: 'salon.pan_number',
      input: `<input type="text" id="pan" data-bind="salon.pan_number" data-upper value="${esc(s.pan_number)}" maxlength="10" style="text-transform:uppercase" placeholder="ABCDE1234F">`,
      hint: 'The PAN your business files tax under. For a sole owner, that’s your own PAN.' })}
    ${field({ id: 'udyam', label: 'Udyam (MSME) number', errKey: 'salon.udyam_number',
      input: `<input type="text" id="udyam" data-bind="salon.udyam_number" data-upper value="${esc(s.udyam_number)}" maxlength="19" style="text-transform:uppercase" placeholder="UDYAM-OD-03-0012345">`,
      hint: 'Optional. On your Udyam registration certificate.' })}
    ${field({ id: 'tan', label: 'TAN', errKey: 'salon.tan_number',
      input: `<input type="text" id="tan" data-bind="salon.tan_number" data-upper value="${esc(s.tan_number)}" maxlength="10" style="text-transform:uppercase" placeholder="ABCD12345E">`,
      hint: 'Optional. Only if your business deducts TDS.' })}` : ''}
  </div>`;
}

// --- 4. hours -------------------------------------------------------------
const PRESETS = [
  ['every', 'Every day 10–8'],
  ['monsat', 'Mon–Sat 10–8, Sunday closed'],
  ['long', 'Mon–Sat 9–9, Sunday 10–2'],
  ['tue', 'Closed on Tuesdays'],
];
function viewHours() {
  return `<h1>Opening hours</h1>
  <p class="sub">Customers can book only when you’re open. Each stylist starts with these hours, and you can change them for anyone in the app.</p>
  <div class="presets">${PRESETS.map(([k, l]) => `<button class="chip" type="button" data-preset="${k}">${l}</button>`).join('')}
    <button class="chip" type="button" data-copymon>Copy Monday to every open day</button></div>
  ${S.errors.hours ? `<div class="alert err" data-err>${esc(S.errors.hours)}</div>` : ''}
  <div class="hours">${S.d.hours.slice(1).concat(S.d.hours.slice(0, 1)).map((h) => `
    <div class="day ${h.open ? '' : 'closed'}">
      <label class="switch"><input type="checkbox" data-open="${h.day}" ${h.open ? 'checked' : ''}> ${DAYS[h.day]}</label>
      <div class="times">${h.open
        ? `<input type="time" aria-label="${DAYS[h.day]} opens" data-starts="${h.day}" value="${esc(h.starts)}" step="900"> to
           <input type="time" aria-label="${DAYS[h.day]} closes" data-ends="${h.day}" value="${esc(h.ends)}" step="900">`
        : 'Closed'}</div>
    </div>`).join('')}</div>`;
}

// --- 5. menu --------------------------------------------------------------
function viewMenu() {
  const chosen = new Set(S.d.services.map((s) => s.name.toLowerCase()));
  const groups = presetGroups(S.d.salon.kind);
  const pop = presetsFor(S.d.salon.kind).filter((p) => p.pop && !chosen.has(p.name.toLowerCase()));
  const chip = (p) => `<button class="chip ${chosen.has(p.name.toLowerCase()) ? 'on' : ''}" type="button" data-quick="${p.i}" data-find="${esc(p.name.toLowerCase())}" aria-pressed="${chosen.has(p.name.toLowerCase())}">${esc(p.name)}<small>₹${p.price.toLocaleString('en-IN')}</small></button>`;
  return `<h1>Services &amp; team</h1>
  <p class="sub">Tap the services you offer, then adjust the prices. Customers book from this menu, and you can change it any time in the app.</p>
  <div class="menu-tools">
    ${pop.length ? `<button class="btn small" type="button" data-popular>+ Add the ${pop.length} popular ones</button>` : '<span class="menu-count">Popular ones added</span>'}
    <input type="search" id="svcfind" placeholder="Find a service…" aria-label="Find a service" autocomplete="off">
    <span class="menu-count" aria-live="polite">${S.d.services.length} chosen</span>
  </div>
  <div class="catalogue" id="catalogue">${groups.map(([cat, items], gi) => {
    const n = items.filter((p) => chosen.has(p.name.toLowerCase())).length;
    return `<details class="cat" ${gi < 2 || n ? 'open' : ''}>
      <summary><span>${esc(cat)}</span>${n ? `<b>${n}</b>` : ''}</summary>
      <div class="quick">${items.map(chip).join('')}</div>
    </details>`;
  }).join('')}</div>
  ${S.errors.services ? `<div class="alert err" data-err>${esc(S.errors.services)}</div>` : ''}
  ${S.d.services.length ? `<div class="svc-head"><span>Service</span><span>Price</span><span>Minutes</span><span></span></div>` : ''}
  <div id="svcs">${S.d.services.map((s, i) => `
    <div class="svc">
      <div class="name ${S.errors[`svc.${i}.name`] ? 'bad f' : ''}"><input type="text" aria-label="Service name" data-svc="${i}" data-k="name" value="${esc(s.name)}" placeholder="Service name"></div>
      <div class="money-in ${S.errors[`svc.${i}.price`] ? 'bad f' : ''}"><input type="text" inputmode="numeric" aria-label="Price in rupees" data-svc="${i}" data-k="price" value="${esc(s.price)}" placeholder="0"></div>
      <div class="mins-in ${S.errors[`svc.${i}.mins`] ? 'bad f' : ''}"><input type="text" inputmode="numeric" aria-label="Duration in minutes" data-svc="${i}" data-k="mins" value="${esc(s.mins)}" placeholder="30"></div>
      <button class="rm" type="button" aria-label="Remove ${esc(s.name || 'service')}" data-rm="${i}">×</button>
    </div>`).join('')}</div>
  <button class="btn ghost small" type="button" data-addsvc>+ Add your own service</button>

  <div class="fields" style="margin-top:34px">
    <div class="f full"><span class="lbl">Your stylists</span>
      <div class="tags" id="tags">${S.d.stylists.map((n, i) => `<span class="t">${esc(n)}<button type="button" aria-label="Remove ${esc(n)}" data-rmtag="${i}">×</button></span>`).join('')}
        <input type="text" id="tagin" placeholder="${S.d.stylists.length ? 'Add another' : 'Type a name and press Enter'}" aria-label="Add a stylist"></div>
      <div class="hint">Optional. Customers can pick who they want. Leave it empty and you’ll be the one stylist; you can add your team in the app later.</div>
    </div>
  </div>`;
}

// --- 6. look --------------------------------------------------------------
function viewLook() {
  const b = S.d.brand;
  const name = S.d.salon.display_name || 'Your salon';
  const L = S.d.languages;
  return `<h1>Logo &amp; language</h1>
  <p class="sub">Your app wears your colours. We check that every screen is easy to read before your salon goes live.</p>
  <div class="brand-grid">
    <div>
      <div class="f"><span class="lbl">Logo</span>
        <label class="drop" id="drop">
          ${b.logo ? `<img src="${b.logo}" alt="Your logo">` : '<b>Upload your logo</b>'}
          <span class="hint">${b.logo ? 'Tap to change it' : 'PNG or JPG. Optional, and you can send it later too.'}</span>
          <input type="file" accept="image/png,image/jpeg,image/webp" id="logo" class="sr">
        </label>
        ${b.logo ? `<p class="hint"><button class="linkbtn" type="button" data-nologo>Remove logo</button></p>` : ''}
      </div>
      <div class="f" style="margin-top:22px"><span class="lbl">Brand colour <span class="star">*</span></span>
        <div class="swatches">
          ${b.suggested ? `<button class="sw ${b.colour.toLowerCase() === b.suggested.toLowerCase() ? 'on' : ''}" type="button" style="background:${b.suggested}" data-colour="${b.suggested}" title="From your logo" aria-label="Colour from your logo"></button>` : ''}
          ${BRAND_COLOURS.map((c) => `<button class="sw ${b.colour.toLowerCase() === c.toLowerCase() ? 'on' : ''}" type="button" style="background:${c}" data-colour="${c}" aria-label="Colour ${c}"></button>`).join('')}
          <label class="sw-custom"><input type="color" value="${esc(b.colour)}" data-colourpick aria-label="Pick any colour"> Other</label>
        </div>
        ${b.suggested ? '<div class="hint">The first colour is taken from your logo.</div>' : ''}
      </div>
      <div class="f" style="margin-top:22px"><span class="lbl">Languages your customers use <span class="star">*</span></span>
        <div class="seg">
          ${[['en', 'English'], ['hi', 'हिन्दी'], ['hi_Latn', 'Hinglish']].map(([v, l]) =>
            `<label><input type="checkbox" data-lang="${v}" ${L.includes(v) ? 'checked' : ''}><span>${l}</span></label>`).join('')}
        </div>
        ${S.errors.languages ? `<div class="err">${esc(S.errors.languages)}</div>` : ''}
      </div>
    </div>
    <div class="preview" aria-label="Preview">
      <div class="ph"><div class="lg">${b.logo ? `<img src="${b.logo}" alt="">` : esc(name.slice(0, 1).toUpperCase())}</div>
        <div><b>${esc(name)}</b><small>${esc(S.d.salon.address.city || 'Your city')}</small></div></div>
      <div class="pw" style="background:${esc(b.colour)}"><small>Your wallet</small><div class="a">₹1,250</div></div>
      <div class="pb" style="background:${esc(b.colour)}">Book a visit</div>
      <p class="hint" style="margin:12px 0 0;text-align:center">A rough preview. The final colours are checked so text is easy to read.</p>
    </div>
  </div>`;
}

// --- 7. payments ------------------------------------------------------------
function viewPayments() {
  return `<h1>Online payments</h1>
  <p class="sub">Your customers top up their wallet and pay for visits in your app. The money goes straight to <b>your own</b> payment gateway account, never through us.</p>
  ${gateway.view(S.gw, S.webhookUrl)}
  ${S.gw?.added ? '' : `<p class="hint" style="margin-top:22px">No account yet, or don’t have the keys to hand? Skip this. You can add them from your dashboard any time before your salon goes live, and we’ll help you set it up.</p>`}`;
}

// --- 8. bank --------------------------------------------------------------
function viewBank() {
  return `<h1>Your bank account</h1>
  <p class="sub">The account your payment gateway pays your money into. We keep it on file so we can help if a settlement goes missing, and we check it once with your bank.</p>
  ${bank.view()}
  ${bank.bank ? '' : `<p class="hint" style="margin-top:22px">Don’t have it to hand? Skip this. You can add it from your dashboard any time before your salon goes live.</p>`}`;
}

// --- 9. review ------------------------------------------------------------
function viewReview() {
  const d = payload();
  const p = S.d.privacy;
  const open = d.hours.filter((h) => h.open);
  const hoursLine = !open.length ? 'Closed every day' : open.length === 7 && open.every((h) => h.starts === open[0].starts && h.ends === open[0].ends)
    ? `Every day, ${open[0].starts}–${open[0].ends}`
    : open.every((h) => h.starts === open[0].starts && h.ends === open[0].ends)
      ? `${open[0].starts}–${open[0].ends}, closed ${S.d.hours.filter((h) => !h.open).map((h) => DAYS[h.day]).join(' and ')}`
      : open.map((h) => `${DAYS[h.day].slice(0, 3)} ${h.starts}–${h.ends}`).join(', ');
  const block = (title, line, step) => `<div class="rv"><h4>${title}</h4><button class="linkbtn" type="button" data-go="${step}">Edit</button><p>${line}</p></div>`;
  return `<h1>Review &amp; agree</h1>
  <p class="sub">Check everything once. You can still change your menu, hours and team in the app later.</p>
  <div class="review">
    ${block('Plan', `${esc(PLANS[S.plan].name)} · <span class="num">${rupees(priceOf(S.plan, S.cycle))}</span> a ${perWord(S.cycle)}${S.cycle === 'yearly' ? ' (10% off 12 months)' : ''}`, 0)}
    ${block('Owner', `${esc(d.owner.name)} · +91 ${esc(S.phone)} · ${esc(d.owner.email)}`, 1)}
    ${block('Salon', `${esc(d.salon.display_name)}${d.salon.legal_name !== d.salon.display_name ? ` (${esc(d.salon.legal_name)})` : ''}<br>${esc([d.salon.address.line1, d.salon.address.line2, d.salon.address.city, d.salon.address.state, d.salon.address.pincode].filter(Boolean).join(', '))}${d.salon.gst_number ? `<br>GSTIN ${esc(d.salon.gst_number)}` : ''}${d.salon.pan_number ? `<br>PAN ${esc(d.salon.pan_number)}` : ''}${d.salon.udyam_number ? `<br>Udyam ${esc(d.salon.udyam_number)}` : ''}${d.salon.tan_number ? `<br>TAN ${esc(d.salon.tan_number)}` : ''}`, 2)}
    ${block('Hours', esc(hoursLine), 3)}
    ${block('Services', `${d.services.length} service${d.services.length === 1 ? '' : 's'}: ${esc(d.services.slice(0, 5).map((s) => `${s.name} ₹${Number(s.price_rupees).toLocaleString('en-IN')}`).join(', '))}${d.services.length > 5 ? '…' : ''}<br>Stylists: ${esc(S.d.stylists.join(', ') || `${d.owner.name} (you)`)}`, 4)}
    ${block('Bank account', bank.bank ? `${esc(bank.bank.bank_name || 'Account')} •••• ${esc(bank.bank.last4)} · ${bank.bank.status === 'verified' ? 'verified' : 'saved, to be verified'}` : 'Not added yet. You can add it later from your dashboard.', STEPS.findIndex((x) => x.key === 'bank'))}
    ${block('Online payments', S.gw?.added ? `Razorpay keys added (${S.gw.mode === 'live' ? 'live' : 'test'} mode)` : 'Not added yet. You can add them later from your dashboard.', 6)}
    ${block('Look', `<span style="display:inline-block;width:14px;height:14px;border-radius:50%;background:${esc(d.brand.colour)};vertical-align:-2px"></span> ${esc(d.brand.colour)} · ${d.brand.logo ? 'logo added' : 'no logo yet'} · ${esc(d.languages.map((l) => ({ en: 'English', hi: 'Hindi', hi_Latn: 'Hinglish' }[l])).join(', '))}`, 5)}
  </div>

  <h3 style="margin:30px 0 6px">Privacy contact <span class="star">*</span></h3>
  <p class="hint" style="margin:0 0 14px">The law requires your customers to be told who answers questions about their data. For most salons that’s the owner.</p>
  <label class="check"><input type="checkbox" data-same-privacy ${p.same_as_owner ? 'checked' : ''}> It’s me: ${esc(d.owner.name || 'the owner')}, +91 ${esc(S.phone)}, ${esc(d.owner.email)}</label>
  ${p.same_as_owner ? '' : `<div class="fields" style="margin-top:14px">
    ${field({ id: 'pname', label: 'Name', req: true, errKey: 'privacy.name', input: text('pname', 'privacy.name', p.name) })}
    ${field({ id: 'pemail', label: 'Email', errKey: 'privacy.email', input: `<input type="email" id="pemail" data-bind="privacy.email" value="${esc(p.email)}">`, hint: 'An email or a mobile number is required.' })}
    ${field({ id: 'pphone', label: 'Mobile', input: `<input type="tel" id="pphone" inputmode="numeric" maxlength="10" data-bind="privacy.phone" value="${esc(p.phone)}">` })}
  </div>`}

  <p class="hint" style="margin-top:26px">How we use your own details, how long we keep them and your rights:
    <a href="/privacy" target="_blank" rel="noopener">privacy notice for salon owners</a>.</p>
  <div class="agree">
    <label class="check ${S.errors['consent.terms'] ? 'bad' : ''}"><input type="checkbox" data-consent="terms" ${S.d.consent.terms ? 'checked' : ''}>
      <span>I agree to the <a href="/salon-terms" target="_blank" rel="noopener">Cray Salon subscription terms</a>. <span class="star">*</span></span></label>
    ${S.errors['consent.terms'] ? `<div class="err">${esc(S.errors['consent.terms'])}</div>` : ''}
    <label class="check ${S.errors['consent.dpa'] ? 'bad' : ''}"><input type="checkbox" data-consent="dpa" ${S.d.consent.dpa ? 'checked' : ''}>
      <span>I agree to the <a href="/salon-terms#data" target="_blank" rel="noopener">data processing terms</a>: my salon is responsible for its customers’ data, and Crayora handles it only to run the app for us. <span class="star">*</span></span></label>
    ${S.errors['consent.dpa'] ? `<div class="err">${esc(S.errors['consent.dpa'])}</div>` : ''}
  </div>`;
}

// --- 8. pay ---------------------------------------------------------------
// Every figure here is the server's (0138): the page shows the quote, never
// its own sum, because the order Razorpay charges is made from the quote.
function viewPay() {
  const p = PLANS[S.plan];
  const c = S.checkout;
  const y = S.cycle === 'yearly';
  const amount = c ? c.amount_paise / 100 : priceOf(S.plan, S.cycle);
  const trial = c?.trial_days;
  const bonus = c?.bonus_days;
  const what = trial ? `${trial}-day free trial` : y ? 'one year' : 'first month';
  const rows = [];
  if (c && y) {
    rows.push([`${esc(p.name)} plan, 12 months at ${rupees(c.monthly_price_paise / 100)}`, rupees(c.full_price_paise / 100)]);
    rows.push(['Yearly discount (10%)', `− ${rupees((c.full_price_paise - c.list_price_paise) / 100)}`]);
  } else {
    rows.push([`${esc(p.name)} plan, ${y ? 'one year' : 'first month'}`, rupees((c ? c.list_price_paise : amount * 100) / 100)]);
  }
  if (c?.coupon) {
    const off = c.discount_paise > 0 ? `− ${rupees(c.discount_paise / 100)}` : 'Included';
    rows.push([`Code <b>${esc(c.coupon.code)}</b>${trial ? `: ${trial} days free` : bonus ? `: ${bonus} extra days` : ''}`, off]);
  }
  rows.push(['Setup fee', '₹0']);
  const after = trial
    ? `<p class="hint" style="margin-top:12px">Your trial runs for ${trial} days. You pay ₹1 today so we can check your payment method; it is not refunded and not taken again. After the trial, your plan is ${rupees(priceOf(S.plan, S.cycle))} a ${perWord(S.cycle)}, and we send you a payment link before it ends. Nothing is charged automatically.</p>`
    : bonus
      ? `<p class="hint" style="margin-top:12px">Your ${y ? 'year' : 'first month'} is extended by ${bonus} days at no cost.</p>`
      : '';
  const applied = !!S.coupon;
  return `<h1>Payment</h1>
  <p class="sub">Pay for your ${esc(what)}. Your salon is created the moment the payment is confirmed.</p>
  <div class="summary">
    ${rows.map(([k, v]) => `<div class="r"><span>${k}</span><span class="num">${v}</span></div>`).join('')}
    <div class="r"><span>Total today</span><span class="num">${rupees(amount)}</span></div>
  </div>
  ${after}
  <div class="coupon ${S.couponErr ? 'bad' : ''}">
    ${applied
      ? `<p class="ok-line">✓ Code <b>${esc(S.coupon)}</b> applied. <button class="linkbtn" type="button" data-coupon-remove ${S.busy ? 'disabled' : ''}>Remove</button></p>`
      : `<label for="coupon" class="lbl">Have a code?</label>
        <div class="coupon-row">
          <input type="text" id="coupon" data-coupon value="${esc(S.couponInput)}" maxlength="32" autocomplete="off" autocapitalize="characters" spellcheck="false" placeholder="Enter code">
          <button class="btn ghost small" type="button" data-coupon-apply ${S.busy ? 'disabled' : ''}>Apply</button>
        </div>`}
    ${S.couponErr ? `<div class="err" role="alert">${esc(S.couponErr)}</div>` : ''}
  </div>
  <div style="margin-top:24px;display:flex;gap:12px;flex-wrap:wrap;align-items:center">
    <button class="btn accent" type="button" data-pay ${!c || S.busy ? 'disabled' : ''}>
      ${S.busy ? '<span class="spin"></span> Please wait' : c ? `Pay ${rupees(amount)}` : '<span class="spin"></span> Preparing'}</button>
    ${S.status === 'payment_pending' ? '<button class="linkbtn" type="button" data-checkagain>I’ve paid. Check again</button>' : ''}
  </div>
  <p class="secure"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg> Paid securely through Razorpay with UPI, card or netbanking. Crayora never sees your card details.</p>`;
}

function viewDone() {
  if (S.done.pending) {
    return `<div class="done-card"><img class="done-art" src="/img/i8/hourglass.webp" alt="" width="120" height="120">
      <h1>Payment received</h1>
      <p class="sub">We’re finishing setting up your salon. Our team will contact you on +91 ${esc(S.phone)} shortly. You don’t need to pay again.</p>
      <button class="btn ghost" type="button" data-checkagain>Check again</button>
      <p style="margin-top:18px"><a class="linkbtn" href="/account">Open your dashboard</a></p></div>`;
  }
  return `<div class="done-card"><img class="done-art" src="/img/i8/confetti.webp" alt="" width="120" height="120">
    <h1>Your salon is created</h1>
    <p class="sub">Payment confirmed. This is your salon code; customers will type it or scan your QR.</p>
    <div class="code-box">${esc(S.done.code)}</div>
    <ol class="next">
      <li><span><b>We review and switch you on</b>, usually within one working day. We’ll email you the moment it’s live.</span></li>
      ${S.gw?.added ? '' : '<li><span><b>Add your payment keys</b> from your dashboard, so customer payments go straight to your bank.</span></li>'}
      <li><span><b>Install the Cray Salon app</b>, choose “Sign in as salon owner”, enter <b>${esc(S.done.code)}</b> and your number +91 ${esc(S.phone)}.</span></li>
      <li><span><b>Print your QR pack</b>. We’ll send it once you’re live, for the counter and the mirror.</span></li>
    </ol>
    <p style="margin-top:28px"><a class="btn" href="/account">Open your dashboard</a></p>
    <p class="hint" style="margin-top:18px">Questions? Write to <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a></p></div>`;
}

// ---------------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------------

function setPath(path, value) {
  const keys = path.split('.');
  let o = S.d;
  for (const k of keys.slice(0, -1)) o = o[k];
  o[keys.at(-1)] = value;
}

async function resume({ keepOwner = false } = {}) {
  const r = await api('load', withApp());
  if (r.status === 401) { toLogin(); return false; }
  if (!r.ok) return false;
  const b = r.body;
  const owner = { ...S.d.owner };
  if (b.data && Object.keys(b.data).length) {
    const d = b.data;
    S.d = deepMerge(S.d, d);
    // Saved services are in the server's shape; bring them back to the form's.
    if (Array.isArray(d.services)) {
      S.d.services = d.services.map((s) => ({ name: s.name || '', category: s.category || '',
        price: s.price_rupees ?? '', mins: s.duration_minutes ?? '', repeat: s.repeat_days || null }));
    }
    if (Array.isArray(d.hours) && d.hours.length) S.d.hours = d.hours;
    if (Array.isArray(d.stylists)) S.d.stylists = d.stylists;
    if (Array.isArray(d.languages)) S.d.languages = d.languages;
    if (d.billing?.cycle === 'yearly' || d.billing?.cycle === 'monthly') S.cycle = d.billing.cycle;
    // A draft from before the toggle (0132) with a GSTIN in it was registered.
    if (d.salon && d.salon.registered === undefined && d.salon.gst_number) S.d.salon.registered = true;
  }
  if (keepOwner) {
    if (owner.name) S.d.owner.name = owner.name;
    if (owner.email) S.d.owner.email = owner.email;
  }
  // The account's name and city (0124) fill the form's empty boxes.
  if (!S.d.owner.name && b.owner_name) S.d.owner.name = b.owner_name;
  if (!S.d.salon.address.city && b.city) S.d.salon.address.city = b.city;
  if (!S.d.salon.phone && b.owner_phone) S.d.salon.phone = b.owner_phone;
  // The application's plan only counts once the owner has chosen it.
  if (b.plan_chosen && !S.planFromUrl && PLANS[b.plan]) S.plan = b.plan;
  S.status = b.status;
  S.phone = b.owner_phone || S.phone;
  S.gw = b.gateway || null;
  S.webhookUrl = b.webhook_url || '';
  S.planChosen = !!b.plan_chosen;
  if (b.status === 'provisioned') S.done = { code: b.join_code };
  if (b.status === 'paid') S.done = { pending: true };
  return true;
}

function deepMerge(a, b) {
  if (Array.isArray(b) || typeof b !== 'object' || b === null) return b ?? a;
  const out = { ...a };
  for (const [k, v] of Object.entries(b)) out[k] = (a && typeof a[k] === 'object' && !Array.isArray(a[k])) ? deepMerge(a[k], v) : v;
  return out;
}

async function lookupPin(pin) {
  S.pinNote = '';
  try {
    const r = await fetch(`https://api.postalpincode.in/pincode/${pin}`);
    const j = await r.json();
    const po = j?.[0]?.PostOffice?.[0];
    if (j?.[0]?.Status !== 'Success' || !po) { S.pinNote = 'We couldn’t find this PIN, so please fill in the city and state.'; return; }
    const a = S.d.salon.address;
    const state = STATES.find((x) => x.toLowerCase() === String(po.State).toLowerCase()) || '';
    a.city = po.District || a.city;
    if (state) a.state = state;
    S.pinNote = `✓ ${esc(po.District)}, ${esc(po.State)}`;
  } catch {
    S.pinNote = '';
  }
}

async function prepareCheckout() {
  S.checkout = null;
  if (!S.app) return toLogin();
  await saveNow();
  const r = await api('checkout', { ...withApp(), cycle: S.cycle, coupon: S.coupon || undefined });
  if (r.ok) {
    S.checkout = r.body;
    S.status = 'payment_pending';
  } else if (r.status === 422 && r.body.error === 'coupon') {
    // The code stopped working between Apply and the order (its last use was
    // taken): say so, and price the order without it.
    S.couponErr = COUPON_ERRORS[r.body.coupon_error] || COUPON_ERRORS.not_found;
    S.coupon = '';
    return prepareCheckout();
  } else if (r.status === 422) {
    const missing = r.body.missing || [];
    const to = Math.min(...missing.map(stepForMissing), STEPS.findIndex((x) => x.key === 'review'));
    flash('err', 'A few details are still missing. We’ve taken you to the first one.');
    S.max = Math.max(S.max, to);
    go(to);
    S.errors = validate(to);
    render();
    return;
  } else if (r.status === 409) {
    await resume();
  } else {
    flash('err', 'Payments are unavailable right now. Please try again in a few minutes.');
  }
  render();
}

/** Checks a code with the server first; only a code that prices makes a new order. */
async function applyCoupon() {
  const code = S.couponInput.trim().toUpperCase();
  S.couponErr = '';
  if (!code) { S.couponErr = 'Enter a code first.'; render(); return; }
  S.busy = true; render();
  const r = await api('quote', { ...withApp(), cycle: S.cycle, coupon: code });
  S.busy = false;
  if (!r.ok) {
    S.couponErr = r.body?.error === 'coupon'
      ? (COUPON_ERRORS[r.body.coupon_error] || COUPON_ERRORS.not_found)
      : 'We couldn’t check that code just now. Please try again.';
    render();
    $('#coupon')?.focus();
    return;
  }
  S.coupon = code;
  S.couponInput = '';
  render();
  await prepareCheckout();
}

async function removeCoupon() {
  S.coupon = '';
  S.couponErr = '';
  render();
  await prepareCheckout();
}

function loadRazorpay() {
  if (window.Razorpay) return Promise.resolve();
  return new Promise((res, rej) => {
    const s = document.createElement('script');
    s.src = 'https://checkout.razorpay.com/v1/checkout.js';
    s.onload = res; s.onerror = rej;
    document.head.appendChild(s);
  });
}

async function pay() {
  const c = S.checkout;
  if (!c) return;
  try { await loadRazorpay(); } catch { flash('err', 'Couldn’t reach Razorpay. Check your internet and try again.'); render(); return; }
  const rz = new window.Razorpay({
    key: c.key_id,
    order_id: c.order_id,
    amount: c.amount_paise,
    currency: c.currency,
    name: 'Cray Salon',
    description: `${c.plan_name} plan, ${c.trial_days ? `${c.trial_days}-day trial` : c.cycle === 'yearly' ? 'one year' : 'first month'}${c.coupon ? ` (code ${c.coupon.code})` : ''} · ${c.salon_name || ''}`.trim(),
    image: location.origin + '/img/icon-192.png',
    prefill: c.prefill,
    notes: { application_id: S.app.id },
    theme: { color: '#483FFD' },
    handler: (resp) => confirmPayment(resp),
    modal: { ondismiss: () => { flash('info', 'Payment not completed. You can try again whenever you’re ready.'); render(); } },
  });
  rz.on('payment.failed', () => { flash('err', 'The payment didn’t go through. No money was taken for this attempt. Please try again.'); render(); });
  rz.open();
}

async function confirmPayment(resp = {}) {
  S.busy = true; flash('info', '<span class="spin"></span> Confirming your payment with Razorpay…'); render();
  // The page never decides: the server asks Razorpay, then creates the salon.
  for (let i = 0; i < 6; i++) {
    const r = await api('confirm', { ...withApp(), ...resp });
    if (r.ok && r.body.status === 'provisioned') {
      S.done = { code: r.body.join_code }; S.status = 'provisioned'; S.busy = false; flash(null); render(); return;
    }
    if (r.ok && r.body.status === 'paid') {
      S.done = { pending: true }; S.status = 'paid'; S.busy = false; flash(null); render(); return;
    }
    if (r.status !== 202 && !r.ok) break;
    await new Promise((res) => setTimeout(res, 2500));
  }
  S.busy = false;
  flash('err', `We haven’t received confirmation of your payment yet. If money left your account, tap “I’ve paid. Check again” in a minute. You won’t be charged twice. Still stuck? Write to <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a>.`);
  render();
}

async function readLogo(file) {
  if (!file || !/^image\//.test(file.type)) return;
  if (file.size > 8 * 1024 * 1024) { flash('err', 'That image is very large. Please choose one under 8 MB.'); render(); return; }
  const bmp = await createImageBitmap(file);
  const scale = Math.min(1, 512 / Math.max(bmp.width, bmp.height));
  const c = document.createElement('canvas');
  c.width = Math.round(bmp.width * scale); c.height = Math.round(bmp.height * scale);
  const g = c.getContext('2d');
  g.drawImage(bmp, 0, 0, c.width, c.height);
  let url = c.toDataURL('image/webp', 0.9);
  if (!url.startsWith('data:image/webp')) url = c.toDataURL('image/png');
  if (url.length > 420_000) url = c.toDataURL('image/jpeg', 0.85);
  S.d.brand.logo = url;
  const hue = dominantColour(g, c.width, c.height);
  if (hue) { S.d.brand.suggested = hue; S.d.brand.colour = hue; }
  scheduleSave();
  render();
}

/** The logo's main colour: the most common saturated hue, averaged. */
function dominantColour(g, w, h) {
  const { data } = g.getImageData(0, 0, w, h);
  const buckets = new Map();
  for (let i = 0; i < data.length; i += 16) {
    const [r, gg, b, a] = [data[i], data[i + 1], data[i + 2], data[i + 3]];
    if (a < 200) continue;
    const max = Math.max(r, gg, b), min = Math.min(r, gg, b);
    if (max - min < 40 || max < 50 || min > 225) continue; // grey, black or white
    const key = `${r >> 5}-${gg >> 5}-${b >> 5}`;
    const e = buckets.get(key) || { n: 0, r: 0, g: 0, b: 0 };
    e.n++; e.r += r; e.g += gg; e.b += b;
    buckets.set(key, e);
  }
  let best = null;
  for (const e of buckets.values()) if (!best || e.n > best.n) best = e;
  if (!best || best.n < 20) return null;
  const hex = (v) => Math.round(v / best.n).toString(16).padStart(2, '0');
  return `#${hex(best.r)}${hex(best.g)}${hex(best.b)}`.toUpperCase();
}

function applyPreset(k) {
  const H = S.d.hours;
  const set = (day, open, starts, ends) => Object.assign(H.find((h) => h.day === day), { open, starts, ends });
  if (k === 'every') DAYS.forEach((_, d) => set(d, true, '10:00', '20:00'));
  if (k === 'monsat') DAYS.forEach((_, d) => set(d, d !== 0, '10:00', '20:00'));
  if (k === 'long') { DAYS.forEach((_, d) => set(d, true, '09:00', '21:00')); set(0, true, '10:00', '14:00'); }
  if (k === 'tue') { const t = H.find((h) => h.day === 2); t.open = false; }
}

// ---------------------------------------------------------------------------
// Events: one delegated listener each for click, input and change
// ---------------------------------------------------------------------------

document.addEventListener('click', async (ev) => {
  const t = ev.target.closest('button, [data-go]');
  if (!t) return;
  if (t.tagName === 'BUTTON' && await gateway.click(t, render)) return;
  if (t.tagName === 'BUTTON' && bank.click(t)) return;
  const ds = t.dataset;
  if ('go' in ds) { go(Number(ds.go)); return; }
  if ('next' in ds) { next(); return; }
  if ('back' in ds) { flash(null); go(Math.max(0, S.step - 1), { force: true }); return; }
  if ('fixemail' in ds) { S.d.owner.email = ds.fixemail; scheduleSave(); render(); return; }
  if ('preset' in ds) { applyPreset(ds.preset); scheduleSave(); render(); return; }
  if ('copymon' in ds) {
    const mon = S.d.hours.find((h) => h.day === 1);
    S.d.hours.forEach((h) => { if (h.open) { h.starts = mon.starts; h.ends = mon.ends; } });
    scheduleSave(); render(); return;
  }
  if ('popular' in ds) {
    const have = new Set(S.d.services.map((x) => x.name.toLowerCase()));
    presetsFor(S.d.salon.kind).filter((p) => p.pop && !have.has(p.name.toLowerCase()))
      .forEach((p) => S.d.services.push({ name: p.name, category: p.category, price: String(p.price), mins: String(p.mins), repeat: p.repeat }));
    if (S.errors.services) S.errors = validate(S.step);
    scheduleSave(); render(); return;
  }
  if ('quick' in ds) {
    const p = presetsFor(S.d.salon.kind)[Number(ds.quick)];
    const i = S.d.services.findIndex((s) => s.name.toLowerCase() === p.name.toLowerCase());
    if (i >= 0) S.d.services.splice(i, 1);
    else S.d.services.push({ name: p.name, category: p.category, price: String(p.price), mins: String(p.mins), repeat: p.repeat });
    if (S.errors.services) S.errors = validate(S.step);
    // Keep the search and the scroll: the owner is mid-way through a list.
    const q = $('#svcfind')?.value || '';
    const top = $('#catalogue')?.scrollTop || 0;
    scheduleSave(); render();
    const f = $('#svcfind');
    if (f && q) { f.value = q; f.dispatchEvent(new Event('input', { bubbles: true })); }
    const c = $('#catalogue'); if (c) c.scrollTop = top;
    return;
  }
  if ('addsvc' in ds) {
    S.d.services.push({ name: '', category: '', price: '', mins: '30', repeat: null });
    render(); $$('[data-svc][data-k="name"]').at(-1)?.focus(); return;
  }
  if ('rm' in ds) { S.d.services.splice(Number(ds.rm), 1); scheduleSave(); render(); return; }
  if ('rmtag' in ds) { S.d.stylists.splice(Number(ds.rmtag), 1); scheduleSave(); render(); $('#tagin')?.focus(); return; }
  if ('colour' in ds) { S.d.brand.colour = ds.colour; scheduleSave(); render(); return; }
  if ('nologo' in ds) { S.d.brand.logo = null; S.d.brand.suggested = null; scheduleSave(); render(); return; }
  if ('couponApply' in ds) { applyCoupon(); return; }
  if ('couponRemove' in ds) { removeCoupon(); return; }
  if ('pay' in ds) { pay(); return; }
  if ('checkagain' in ds) { confirmPayment(); return; }
});

document.addEventListener('input', (ev) => {
  const t = ev.target;
  if (gateway.input(t)) return;
  if (bank.input(t)) return;
  const ds = t.dataset;
  if ('coupon' in ds) { S.couponInput = t.value.toUpperCase().replace(/[^A-Z0-9-]/g, ''); if (S.couponErr) { S.couponErr = ''; } return; }
  if ('bind' in ds) {
    let v = t.value;
    if (ds.bind === 'salon.phone' || ds.bind === 'privacy.phone') v = digits(v).slice(0, 10);
    if ('upper' in ds) v = v.toUpperCase().replace(/\s+/g, '');
    setPath(ds.bind, v);
    // Clearing an error brings the field's hint back - the email's "Did you
    // mean" lives there, and used to vanish with the error (feature test AN-4).
    if (S.errors[ds.bind]) {
      delete S.errors[ds.bind];
      const f = t.closest('.f');
      f?.classList.remove('bad'); f?.querySelector('.err')?.remove();
      const h = f?.querySelector('.hint'); if (h) h.hidden = false;
    }
    scheduleSave();
    if ('pin' in ds && /^[1-9][0-9]{5}$/.test(v)) lookupPin(v).then(() => { scheduleSave(); render(); $('#pin')?.focus(); });
    if ('gst' in ds && v.length === 15 && gstinValid(v)) {
      const st = GST_STATE[v.slice(0, 2)];
      if (st && !S.d.salon.address.state) S.d.salon.address.state = st;
      render(); $('#gst')?.focus(); $('#gst')?.setSelectionRange(15, 15);
    }
    if (ds.bind === 'owner.email') {
      const hint = t.closest('.f')?.querySelector('.hint');
      const sug = emailSuggestion(v);
      if (hint) hint.innerHTML = sug ? `<span class="suggest">Did you mean <button type="button" data-fixemail="${esc(sug)}">${esc(sug)}</button>?</span>` : 'Receipts and updates about your salon go here.';
    }
    if (ds.bind === 'salon.display_name' && STEPS[S.step].key === 'look') render();
    return;
  }
  if (t.id === 'svcfind') {
    const q = t.value.trim().toLowerCase();
    $$('#catalogue .cat').forEach((cat) => {
      let shown = 0;
      cat.querySelectorAll('[data-find]').forEach((c) => {
        const hit = !q || c.dataset.find.includes(q);
        c.hidden = !hit; if (hit) shown++;
      });
      cat.hidden = shown === 0;
      if (q && shown) cat.open = true;
    });
    return;
  }
  if ('svc' in ds) {
    const s = S.d.services[Number(ds.svc)];
    s[ds.k] = ds.k === 'name' ? t.value : digits(t.value);
    if (ds.k !== 'name') t.value = s[ds.k];
    scheduleSave();
    return;
  }
  if ('colourpick' in ds) { S.d.brand.colour = t.value.toUpperCase(); scheduleSave(); return; }
});

document.addEventListener('change', (ev) => {
  const t = ev.target;
  if (gateway.change(t, render)) return;
  if (bank.change(t)) return;
  const ds = t.dataset;
  if ('registered' in ds) { S.d.salon.registered = t.checked; scheduleSave(); render(); if (t.checked) $('#gst')?.focus(); return; }
  if ('plan' in ds) {
    S.plan = t.value; remember(); scheduleSave(); renderTracker();
    if (S.checkout && S.checkout.plan !== S.plan) S.checkout = null;
    return;
  }
  if ('cycle' in ds) {
    S.cycle = t.value === 'yearly' ? 'yearly' : 'monthly';
    S.checkout = null; remember(); scheduleSave(); render();
    return;
  }
  if ('sameLegal' in ds) { S.d.salon.same_legal = t.checked; scheduleSave(); render(); if (!t.checked) $('#lname')?.focus(); return; }
  if ('kind' in ds) { S.d.salon.kind = t.value; scheduleSave(); return; }
  if ('open' in ds) { S.d.hours.find((h) => h.day === Number(ds.open)).open = t.checked; scheduleSave(); render(); return; }
  if ('starts' in ds) { S.d.hours.find((h) => h.day === Number(ds.starts)).starts = t.value; scheduleSave(); return; }
  if ('ends' in ds) { S.d.hours.find((h) => h.day === Number(ds.ends)).ends = t.value; scheduleSave(); return; }
  if ('lang' in ds) {
    const L = new Set(S.d.languages);
    t.checked ? L.add(ds.lang) : L.delete(ds.lang);
    S.d.languages = ['en', 'hi', 'hi_Latn'].filter((x) => L.has(x));
    scheduleSave(); return;
  }
  if ('colourpick' in ds) { render(); return; }
  if ('samePrivacy' in ds) { S.d.privacy.same_as_owner = t.checked; scheduleSave(); render(); return; }
  if ('consent' in ds) { S.d.consent[ds.consent] = t.checked; S.d.consent.version = TERMS_VERSION; delete S.errors[`consent.${ds.consent}`]; scheduleSave(); return; }
  if (t.id === 'logo') { readLogo(t.files?.[0]); return; }
});

// Stylist names: Enter or comma adds one.
document.addEventListener('keydown', (ev) => {
  const t = ev.target;
  if (t.id === 'tagin' && (ev.key === 'Enter' || ev.key === ',')) {
    ev.preventDefault();
    const v = t.value.trim().replace(/,$/, '');
    if (v && S.d.stylists.length < 30 && !S.d.stylists.includes(v)) { S.d.stylists.push(v.slice(0, 60)); scheduleSave(); render(); $('#tagin')?.focus(); }
    return;
  }
  if (t.id === 'tagin' && ev.key === 'Backspace' && !t.value && S.d.stylists.length) {
    S.d.stylists.pop(); scheduleSave(); render(); $('#tagin')?.focus(); return;
  }
  if (t.id === 'coupon' && ev.key === 'Enter') { ev.preventDefault(); applyCoupon(); return; }
  // Enter moves forward, as on paper: except where Enter means something else.
  if (ev.key === 'Enter' && t.tagName === 'INPUT' && t.type !== 'checkbox' && t.type !== 'radio' && !t.closest('.svc') && !('gw' in t.dataset) && !('bank' in t.dataset)) {
    ev.preventDefault();
    next();
  }
});

// Drag and drop onto the logo box.
document.addEventListener('dragover', (ev) => { const d = ev.target.closest?.('#drop'); if (d) { ev.preventDefault(); d.classList.add('over'); } });
document.addEventListener('dragleave', (ev) => { ev.target.closest?.('#drop')?.classList.remove('over'); });
document.addEventListener('drop', (ev) => {
  const d = ev.target.closest?.('#drop');
  if (!d) return;
  ev.preventDefault();
  readLogo(ev.dataTransfer?.files?.[0]);
});

// ---------------------------------------------------------------------------
// Start
// ---------------------------------------------------------------------------

(async function boot() {
  const q = new URLSearchParams(location.search);
  // No account, no form (0124): log in first, then come straight back here.
  const session = requireLogin('/start' + location.search);
  if (!session) return;
  S.app = session.app;
  S.phone = session.phone || '';
  if (session.cycle === 'yearly') S.cycle = 'yearly';
  if (q.get('plan') && PLANS[q.get('plan')]) { S.plan = q.get('plan'); S.planFromUrl = true; }
  if (q.get('cycle') === 'yearly' || q.get('cycle') === 'monthly') S.cycle = q.get('cycle');

  $('#step').innerHTML = '<p class="hint"><span class="spin"></span> Loading your application…</p>';
  const ok = await resume();
  if (!ok) {
    $('#step').innerHTML = `<div class="alert err">We couldn’t load your application just now. Please refresh the page.</div>`;
    return;
  }
  if (!S.done) {
    if (S.planFromUrl) { S.plan = q.get('plan'); remember(); }
    if (q.get('cycle')) { S.cycle = q.get('cycle') === 'yearly' ? 'yearly' : 'monthly'; remember(); }
    const first = firstInvalid();
    S.max = Math.max(first, S.d.services.length ? 1 : 0);
    // Never chosen a plan, and not arriving from a plan button: start there.
    if (q.get('step') === 'plan' || (!S.planChosen && !S.planFromUrl)) S.step = 0;
    // A plan chosen on the pricing page is already a decision: start at "you".
    else if (first === 0 && S.planFromUrl) { S.max = 1; S.step = 1; }
    else S.step = Math.min(first, STEPS.length - 2);
  }
  render();
})();
