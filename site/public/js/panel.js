// The salon panel (6 Dec 2026): the owner - or a manager - runs the salon from
// a browser, signed in exactly as in the app's "Sign in as salon owner / staff"
// door. Salon code first, then the number, then the 2Factor code; the session
// is a Supabase session for the salon's own login, so every read and write
// below is the SAME database function the app calls, with the same rules.
// Nothing here decides what anyone may do: the database refuses, this page
// only says so.
//
// The session lives in this browser's localStorage, like the account page's.
// Nothing about it ever goes in a URL or a log.

import { PUBLISHABLE_KEY } from './config.js';
import { esc, cleanPhone, prettyPhone } from './session.js';
import { codeBoxes } from './otp.js';

const BASE = 'https://khabztodwqamgywsfeel.supabase.co';
const LS = 'cray-panel-v1';
const DEVICE = 'cray-device-v1';
const MOBILE = /^[6-9][0-9]{9}$/;
const CODE_RE = /^CRAY-[A-HJKMNP-Z2-9]{6}$/;
const TZ = 'Asia/Kolkata';

const $ = (s) => document.querySelector(s);
const main = $('#panel');

// ---------------------------------------------------------------------------
// Formatting: Indian grouping, never animated
// ---------------------------------------------------------------------------

const money = (paise) => '₹' + Math.round(Number(paise || 0) / 100).toLocaleString('en-IN');
const count = (n) => Number(n || 0).toLocaleString('en-IN');
const time = (iso) => new Date(iso).toLocaleTimeString('en-IN', { timeZone: TZ, hour: 'numeric', minute: '2-digit' });
const dayLabel = (iso) => new Date(iso).toLocaleDateString('en-IN', { timeZone: TZ, day: 'numeric', month: 'short', year: 'numeric' });
const todayIso = () => new Intl.DateTimeFormat('en-CA', { timeZone: TZ }).format(new Date());
const STATUS = {
  pending: 'Pending', confirmed: 'Confirmed', in_progress: 'In progress', completed: 'Completed',
  cancelled: 'Cancelled', no_show: 'No-show',
};

function deviceKey() {
  let k = localStorage.getItem(DEVICE);
  if (!k) {
    k = crypto.randomUUID();
    localStorage.setItem(DEVICE, k);
  }
  return k;
}

// ---------------------------------------------------------------------------
// Session
// ---------------------------------------------------------------------------

function loadSession() {
  try {
    const s = JSON.parse(localStorage.getItem(LS) || 'null');
    return s?.access && s?.refresh ? s : null;
  } catch {
    return null;
  }
}
function saveSession(s) { localStorage.setItem(LS, JSON.stringify(s)); }
function dropSession() { localStorage.removeItem(LS); }

/** The JWT's own claims: who the database will treat this session as. */
function claimsOf(token) {
  try {
    const p = token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/');
    return JSON.parse(decodeURIComponent(escape(atob(p + '==='.slice((p.length + 3) % 4)))));
  } catch {
    return {};
  }
}

let SESSION = loadSession();

async function fresh() {
  if (!SESSION) throw new Error('signed_out');
  if (SESSION.expires_at - 60 > Date.now() / 1000) return SESSION.access;
  const r = await fetch(`${BASE}/auth/v1/token?grant_type=refresh_token`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', apikey: PUBLISHABLE_KEY },
    body: JSON.stringify({ refresh_token: SESSION.refresh }),
  });
  if (!r.ok) {
    signOut(true);
    throw new Error('signed_out');
  }
  const b = await r.json();
  SESSION = { ...SESSION, access: b.access_token, refresh: b.refresh_token, expires_at: b.expires_at };
  saveSession(SESSION);
  return SESSION.access;
}

async function signOut(expired = false) {
  const s = SESSION;
  SESSION = null;
  dropSession();
  if (s && !expired) {
    fetch(`${BASE}/auth/v1/logout?scope=local`, {
      method: 'POST',
      headers: { apikey: PUBLISHABLE_KEY, authorization: `Bearer ${s.access}` },
    }).catch(() => {});
  }
  S.view = 'signin';
  S.step = 'code';
  S.flash = expired ? 'Your session ended. Please sign in again.' : 'You are signed out.';
  render();
}

// ---------------------------------------------------------------------------
// Calls: PostgREST and the Edge Functions, nothing else
// ---------------------------------------------------------------------------

class Refused extends Error {
  constructor(status, body) {
    super(body?.message || body?.error || `http_${status}`);
    this.status = status;
    this.body = body || {};
  }
}

async function call(url, { method = 'POST', body, auth = true, keyBearer = false } = {}) {
  const headers = { apikey: PUBLISHABLE_KEY, 'content-type': 'application/json' };
  if (auth) headers.authorization = `Bearer ${await fresh()}`;
  // The Edge Functions gateway wants a bearer even with nobody signed in; the
  // publishable key is what the signup page sends too.
  else if (keyBearer) headers.authorization = `Bearer ${PUBLISHABLE_KEY}`;
  let r;
  try {
    r = await fetch(url, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  } catch {
    throw new Refused(0, { error: 'network' });
  }
  let b = null;
  try { b = await r.json(); } catch { /* empty */ }
  if (r.status === 401 && auth) {
    signOut(true);
    throw new Refused(401, b);
  }
  if (!r.ok) throw new Refused(r.status, b);
  return b;
}

const rpc = (fn, params = {}, auth = true) => call(`${BASE}/rest/v1/rpc/${fn}`, { body: params, auth });
const rest = (path) => call(`${BASE}/rest/v1/${path}`, { method: 'GET' });
const edge = (fn, body, auth = false) => call(`${BASE}/functions/v1/${fn}`, { body, auth, keyBearer: !auth });

/** Edge Functions answer refusals with a shaped body; read it rather than throw. */
async function edgeCall(fn, body, auth) {
  try {
    return { ok: true, body: await edge(fn, body, auth) };
  } catch (e) {
    return { ok: false, status: e.status, body: e.body || {} };
  }
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

const S = {
  view: SESSION ? 'today' : 'signin',
  // sign-in
  step: 'code', code: '', salon: null, phone: '', challenge: null, until: 0,
  busy: false, problem: '', flash: '',
  // panel
  role: SESSION ? claimsOf(SESSION.access).app_role : null,
  salonName: SESSION?.salon_name || '',
  dash: null, day: todayIso(), bookings: null,
  customers: null, cursor: null, more: false, search: '',
  logins: null, add: null,
  // 0127: who is due (every plan), what earns (Growth, Pro).
  features: null, due: null, insights: null, days: 30, exporting: false,
  error: '',
};

let ticker = null;

// ---------------------------------------------------------------------------
// Sign-in: the app's staff door, in a browser
// ---------------------------------------------------------------------------

function signinView() {
  const step = S.step;
  const problem = S.problem ? `<div class="alert err">${esc(S.problem)}</div>` : '';
  const flash = S.flash ? `<div class="alert ok">${esc(S.flash)}</div>` : '';
  let body = '';
  if (step === 'code') {
    body = `
      <h1>Sign in to your salon</h1>
      <p class="sub">For salon owners and managers. Start with your salon code - it is on your QR poster and in the app.</p>
      ${flash}${problem}
      <form data-form="code" class="fields one">
        <div class="f full"><label for="code">Salon code</label>
          ${codeBoxes({ id: 'code', kind: 'code', prefix: 'CRAY-', label: 'Salon code, the six characters after CRAY-', value: S.code })}
          <p class="hint">Six letters and numbers. You can paste the whole code.</p></div>
        <button class="btn accent" ${S.busy ? 'disabled' : ''}>Continue</button>
      </form>`;
  } else if (step === 'phone') {
    body = `
      <h1>${esc(S.salon?.display_name || 'Your salon')}</h1>
      <p class="sub">Your own mobile number - the one your salon added as its owner or a manager.</p>
      ${problem}
      <form data-form="phone" class="fields one">
        <div class="f full"><label for="phone">Mobile number</label>
          <div class="prefix"><span>+91</span><input type="tel" id="phone" name="phone" inputmode="numeric" autocomplete="tel-national"
               value="${esc(S.phone)}" required></div></div>
        <button class="btn accent" ${S.busy ? 'disabled' : ''}>Send code</button>
        <button class="linkbtn" type="button" data-act="back-code">Use a different salon code</button>
      </form>`;
  } else {
    const left = Math.max(0, Math.round((S.until - Date.now()) / 1000));
    body = `
      <h1>Enter the code</h1>
      <p class="sub">Sent by SMS to ${esc(prettyPhone(S.phone))}.</p>
      ${problem}
      <form data-form="otp" class="fields one">
        <div class="f full"><label for="otp">Code</label>
          ${codeBoxes({ id: 'otp', label: '6-digit code' })}</div>
        <button class="btn accent" ${S.busy ? 'disabled' : ''}>Sign in</button>
        <p class="hint" id="countdown">${left > 0 ? `Expires in ${left}s` : `<button class="linkbtn" type="button" data-act="resend">Send a new code</button>`}</p>
        <button class="linkbtn" type="button" data-act="back-phone">Change number</button>
      </form>`;
  }
  return `<div class="solo"><img class="solo-art" src="/img/i8/chair.webp" alt="" width="112" height="112">
    <div class="card-step">${body}</div>
    <p class="solo-foot">Applying for a new salon? <a href="/login">Your application account is here</a>.</p></div>`;
}

const SIGNIN_ERRORS = {
  not_staff: 'This number is not an owner or manager login of this salon. Check the number, or ask your salon owner to add it.',
  wrong_code: 'That code did not match.',
  expired: 'That code has expired. Send a new one.',
  too_many_attempts: 'Too many tries. Send a new code.',
  rate_limited: 'Too many codes for this number just now. Wait a few minutes and try again.',
  salon_unavailable: 'This salon is not open for sign-in right now. Write to crayoratech@gmail.com.',
  invalid_phone: 'That is not a valid mobile number.',
  already_bound: 'This number cannot sign in here. Write to crayoratech@gmail.com.',
  account_conflict: 'We could not sign you in. Write to crayoratech@gmail.com.',
  send_failed: 'The code could not be sent. Try again in a minute.',
  network: 'We could not reach the server. Check your connection.',
};
const problemOf = (e) => SIGNIN_ERRORS[e] || 'That did not work. Please try again.';

async function submitCode(raw) {
  const code = raw.toUpperCase().replace(/[^A-Z0-9]/g, '').replace(/^CRAY/, '');
  S.code = `CRAY-${code}`;
  if (!CODE_RE.test(S.code)) { S.problem = 'A salon code looks like CRAY-AB2C3D.'; return render(); }
  S.busy = true; S.problem = ''; S.flash = ''; render();
  try {
    const salon = await rpc('resolve_join_code', { p_code: S.code, p_device_key: deviceKey() }, false);
    if (!salon?.salon_id) { S.problem = 'We could not find a salon with that code.'; return; }
    S.salon = salon;
    S.step = 'phone';
  } catch (e) {
    S.problem = e.status === 429 ? problemOf('rate_limited') : 'We could not find a salon with that code.';
  } finally {
    S.busy = false;
    render();
  }
}

async function sendCode() {
  S.busy = true; S.problem = ''; render();
  try {
    // The salon is known BEFORE any code is sent (RULES: code before login):
    // the intent ties this number to the code just entered.
    await rpc('start_join', { p_code: S.code, p_phone: S.phone, p_device_key: deviceKey() }, false);
    const r = await edgeCall('otp-send', { phone: S.phone });
    if (!r.ok || !r.body?.challenge_id) {
      S.problem = problemOf(r.status === 429 ? 'rate_limited' : r.body?.error);
      return;
    }
    S.challenge = r.body.challenge_id;
    S.until = Date.now() + (r.body.expires_in || 120) * 1000;
    S.step = 'otp';
    startTicker();
  } catch (e) {
    S.problem = problemOf(e.status === 429 ? 'rate_limited' : e.body?.error || 'network');
  } finally {
    S.busy = false;
    render();
    $('#otp')?.focus();
  }
}

async function verify(code) {
  S.busy = true; S.problem = ''; render();
  const r = await edgeCall('otp-verify', { challenge_id: S.challenge, code, as: 'staff' });
  S.busy = false;
  if (!r.ok || !r.body?.access_token) {
    const e = r.body?.error;
    S.problem = e === 'wrong_code' && r.body?.attempts_left != null
      ? `That code did not match. ${r.body.attempts_left} ${r.body.attempts_left === 1 ? 'try' : 'tries'} left.`
      : problemOf(e);
    return render();
  }
  const role = claimsOf(r.body.access_token).app_role;
  SESSION = {
    access: r.body.access_token, refresh: r.body.refresh_token, expires_at: r.body.expires_at,
    salon_name: S.salon?.display_name || '',
  };
  if (role !== 'owner' && role !== 'manager') {
    // A stylist's login is real, but this panel is the owner's and manager's.
    await signOut();
    S.flash = '';
    S.problem = 'The website panel is for owners and managers. Stylists use the Cray Salon app.';
    return render();
  }
  saveSession(SESSION);
  S.role = role;
  S.salonName = SESSION.salon_name;
  S.view = 'today';
  stopTicker();
  render();
  loadView();
}

function startTicker() {
  stopTicker();
  ticker = setInterval(() => {
    const el = $('#countdown');
    if (!el) return stopTicker();
    const left = Math.max(0, Math.round((S.until - Date.now()) / 1000));
    el.innerHTML = left > 0 ? `Expires in ${left}s` : `<button class="linkbtn" type="button" data-act="resend">Send a new code</button>`;
    if (left === 0) stopTicker();
  }, 1000);
}
function stopTicker() { if (ticker) clearInterval(ticker); ticker = null; }

// ---------------------------------------------------------------------------
// The panel
// ---------------------------------------------------------------------------

// Icons are inline and stroke-only, drawn in the text colour: never the
// brand's, never a status colour.
const ICON = {
  today: '<path d="M8 2v4M16 2v4M3 10h18"/><rect x="3" y="4" width="18" height="18" rx="2"/>',
  due: '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5M12 7v5l3 2"/>',
  bookings: '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
  customers: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.9M16 3.1a4 4 0 0 1 0 7.8"/>',
  insights: '<path d="M3 3v18h18"/><path d="M7 15l4-4 3 3 5-6"/>',
  ratings: '<path d="m12 2 3.1 6.3 6.9 1-5 4.9 1.2 6.8L12 17.8 5.8 21l1.2-6.8-5-4.9 6.9-1z"/>',
  team: '<path d="M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21v-1a6 6 0 0 1 6-6h4a6 6 0 0 1 6 6v1"/>',
  more: '<circle cx="5" cy="12" r="1.5"/><circle cx="12" cy="12" r="1.5"/><circle cx="19" cy="12" r="1.5"/>',
};
const icon = (k) => `<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICON[k]}</svg>`;

const TABS = [
  { key: 'today', label: 'Today', short: 'Today', dock: true },
  { key: 'due', label: 'Due for a visit', short: 'Due', dock: true },
  { key: 'bookings', label: 'Bookings', short: 'Bookings', dock: true },
  { key: 'customers', label: 'Customers', short: 'Customers', dock: true },
  { key: 'insights', label: 'What earns', short: 'What earns', feature: 'insights' },
  { key: 'ratings', label: 'Ratings', short: 'Ratings' },
  { key: 'team', label: 'Team', short: 'Team', owner: true },
];
const tabVisible = (t) => (!t.owner || S.role === 'owner') && (!t.feature || (S.features || []).includes(t.feature));

function shell(inner) {
  const tabs = TABS.filter(tabVisible);
  const docked = tabs.filter((t) => t.dock);
  const rest = tabs.filter((t) => !t.dock);
  const inRest = rest.some((t) => t.key === S.view);
  return `<div class="pn">
    <nav class="pn-tabs" aria-label="Panel">
      ${tabs.map((t) => `<button type="button" data-tab="${t.key}"
        ${S.view === t.key ? 'aria-current="page" class="on"' : ''}>${t.label}</button>`).join('')}
    </nav>
    ${S.error ? `<div class="alert err">${esc(S.error)}</div>` : ''}
    ${inner}
  </div>
  <nav class="pn-dock" aria-label="Panel">
    ${docked.map((t) => `<button type="button" data-tab="${t.key}" ${S.view === t.key ? 'aria-current="page" class="on"' : ''}>
      ${icon(t.key)}<span>${t.short}</span></button>`).join('')}
    ${rest.length ? `<button type="button" data-act="dock-more" aria-expanded="${S.moreOpen ? 'true' : 'false'}" aria-controls="pn-more" ${inRest ? 'class="on"' : ''}>
      ${icon('more')}<span>More</span></button>` : ''}
  </nav>
  ${S.moreOpen ? `<div class="pn-sheet-back" data-act="dock-close"></div>
  <div class="pn-sheet" id="pn-more" role="dialog" aria-label="More">
    ${rest.map((t) => `<button type="button" data-tab="${t.key}" ${S.view === t.key ? 'aria-current="page" class="on"' : ''}>${icon(t.key)}<span>${t.label}</span></button>`).join('')}
  </div>` : ''}`;
}

const skeleton = '<div class="pn-skel" aria-label="Loading"><i></i><i></i><i></i></div>';

function stat(label, value, note = '') {
  return `<div class="pn-stat"><span>${label}</span><b class="num">${value}</b>${note ? `<small>${note}</small>` : ''}</div>`;
}

function todayView() {
  const d = S.dash;
  if (!d) return shell(skeleton);
  const t = d.today || {}; const b = d.bookings_today || {}; const m = d.month || {};
  const msg = d.messaging || {};
  const cohorts = Array.isArray(d.cohorts) ? d.cohorts : [];
  const drift = Array.isArray(d.drift_days) ? d.drift_days : [];
  return shell(`
    <h1 class="pn-h">Today <small>${dayLabel(new Date().toISOString())}</small></h1>
    ${drift.length ? `<div class="alert warn">Some past days' numbers disagree with the payments recorded (${drift.length}). Crayora has been alerted; the money itself is correct.</div>` : ''}
    <div class="pn-stats">
      ${stat('Completed revenue', money(t.revenue_paise))}
      ${stat('Visits completed', count(t.completed))}
      ${stat('Average bill', t.avg_bill_paise ? money(t.avg_bill_paise) : '-')}
      ${stat('Bookings today', count(b.live), `${count(b.cancelled)} cancelled · ${count(b.no_show)} no-show`)}
    </div>
    <h2 class="pn-h2">This month</h2>
    <div class="pn-stats">
      ${stat('New customers', count(m.new_customers))}
      ${stat('Repeat customers', count(m.repeat_customers))}
      ${stat('Wallet credit collected', money(m.wallet_collected_paise))}
      ${stat('Outstanding credit', money(d.outstanding_credit_paise), 'What customers can still spend with you')}
      ${stat('Bookings from reminders', count(msg.reminder_bookings ?? m.reminder_bookings), `${count(msg.reminders_sent)} reminders sent`)}
      ${stat('Customers who joined', count(m.binds))}
    </div>
    ${cohorts.length ? cohortTable(cohorts) : ''}
    <h2 class="pn-h2">Today's bookings</h2>
    <div id="today-list">${S.bookings && S.day === todayIso() ? bookingList(S.bookings, false) : skeleton}</div>
  `);
}

function cohortTable(rows) {
  const pct = (n, of) => (of ? `${Math.round((Number(n || 0) * 100) / of)}%` : '-');
  return `<h2 class="pn-h2">Do customers come back?</h2>
    <p class="hint">Of the customers whose first visit was in each month, how many returned within 30, 60 and 90 days.</p>
    <div class="pn-table-wrap"><table class="pn-table">
      <thead><tr><th>First visit</th><th>Wallet</th><th class="r">Customers</th><th class="r">30 days</th><th class="r">60 days</th><th class="r">90 days</th></tr></thead>
      <tbody>${rows.map((c) => `<tr><td>${new Date(c.month).toLocaleDateString('en-IN', { month: 'short', year: 'numeric' })}</td>
        <td>${c.segment === 'wallet' ? 'With wallet' : 'Without'}</td><td class="r num">${count(c.n)}</td>
        <td class="r num">${pct(c.d30, c.n)}</td><td class="r num">${pct(c.d60, c.n)}</td><td class="r num">${pct(c.d90, c.n)}</td></tr>`).join('')}</tbody>
    </table></div>`;
}

function bookingList(rows, actions) {
  if (!rows.length) return '<p class="pn-empty">No bookings on this day.</p>';
  return `<ul class="pn-list">${rows.map((r) => {
    const services = (r.booking_items || []).filter((i) => i.kind === 'service').map((i) => i.name_snapshot).filter(Boolean).join(', ');
    const addOns = (r.booking_items || []).filter((i) => i.kind === 'add_on').map((i) => i.name_snapshot).filter(Boolean);
    const cancellable = actions && ['pending', 'confirmed'].includes(r.status);
    return `<li class="pn-row st-${esc(r.status)}">
      <div class="pn-time num">${time(r.starts_at)}</div>
      <div class="pn-main"><b>${esc(r.customers?.name || 'Walk-in')}</b>
        <span>${esc(services || 'Service')}${addOns.length ? ` + ${esc(addOns.join(', '))}` : ''}${r.staff?.name ? ` · ${esc(r.staff.name)}` : ''}</span></div>
      <div class="pn-side"><span class="pill">${STATUS[r.status] || esc(r.status)}</span>
        <b class="num">${money(r.total_paise)}</b>
        ${cancellable ? `<button class="linkbtn danger" type="button" data-cancel="${esc(r.id)}">Cancel</button>` : ''}</div>
    </li>`;
  }).join('')}</ul>`;
}

function bookingsView() {
  return shell(`
    <h1 class="pn-h">Bookings</h1>
    <div class="pn-bar">
      <button class="btn ghost" type="button" data-day="-1" aria-label="Previous day">←</button>
      <input type="date" id="day" value="${esc(S.day)}" aria-label="Day">
      <button class="btn ghost" type="button" data-day="1" aria-label="Next day">→</button>
      ${S.day !== todayIso() ? '<button class="linkbtn" type="button" data-day="0">Today</button>' : ''}
    </div>
    <p class="hint">New bookings, walk-ins and finishing a visit are done in the app, where the stylist is.</p>
    <div id="list">${S.bookings ? bookingList(S.bookings, true) : skeleton}</div>
  `);
}

function customersView() {
  const rows = S.customers;
  return shell(`
    <h1 class="pn-h">Customers</h1>
    <form class="pn-bar" data-form="search" role="search">
      <input type="search" name="q" value="${esc(S.search)}" placeholder="Name or number" aria-label="Search customers">
      <button class="btn ghost">Search</button>
      ${S.role === 'owner' ? `<button class="btn ghost" type="button" data-act="customers-csv" ${S.exporting ? 'disabled' : ''}>${S.exporting ? 'Preparing…' : 'Download all (CSV)'}</button>` : ''}
    </form>
    ${rows ? (rows.length ? `<div class="pn-table-wrap"><table class="pn-table">
      <thead><tr><th>Name</th><th>Number</th><th>Last visit</th><th class="r">Visits</th><th class="r">Wallet</th></tr></thead>
      <tbody>${rows.map((c) => `<tr><td>${esc(c.name || '-')}</td><td class="num">${esc(c.phone ? prettyPhone(c.phone) : '-')}</td>
        <td>${c.last_visit_at ? dayLabel(c.last_visit_at) : 'Not yet'}</td><td class="r num">${count(c.visit_count)}</td>
        <td class="r num">${money(c.balance_paise)}</td></tr>`).join('')}</tbody></table></div>
      ${S.more ? '<button class="btn ghost" type="button" data-act="more">Show more</button>' : ''}`
      : '<p class="pn-empty">No customers found.</p>') : skeleton}
  `);
}

// A spreadsheet opens a cell that starts with = + - @ as a formula. A customer's
// name is typed by the customer, so every cell is quoted, and one that a
// spreadsheet would run is prefixed with an apostrophe (CSV injection).
function csvCell(v) {
  let t = v == null ? '' : String(v);
  if (/^[=+\-@\t\r]/.test(t)) t = `'${t}`;
  return `"${t.replace(/"/g, '""')}"`;
}

function download(name, header, rows) {
  const text = '\ufeff' + [header, ...rows].map((r) => r.map(csvCell).join(',')).join('\r\n');
  const url = URL.createObjectURL(new Blob([text], { type: 'text/csv;charset=utf-8' }));
  const a = Object.assign(document.createElement('a'), { href: url, download: name });
  document.body.append(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

const DUE_STATE = { due: 'Due', soon: 'This week', lapsed: 'Lapsed' };

function dueView() {
  const rows = S.due;
  const n = (st) => (rows || []).filter((r) => r.state === st).length;
  return shell(`
    <h1 class="pn-h">Due for a visit</h1>
    <p class="hint">Customers whose usual gap since their last visit is up, or will be this week. A call from the counter wins more of them back than any message. Anyone who has already booked is not here.</p>
    ${rows ? (rows.length ? `
      <div class="pn-bar">
        <span class="hint num">${count(n('due'))} due · ${count(n('soon'))} this week · ${count(n('lapsed'))} lapsed</span>
        <button class="btn ghost" type="button" data-act="due-csv">Download (CSV)</button>
      </div>
      <div class="pn-table-wrap"><table class="pn-table">
        <thead><tr><th>Name</th><th>Number</th><th>Status</th><th>Last visit</th><th>Due</th><th class="r">Visits</th></tr></thead>
        <tbody>${rows.map((c) => `<tr class="st-${esc(c.state)}"><td>${esc(c.name || '-')}</td>
          <td class="num">${c.phone ? `<a href="tel:+91${esc(String(c.phone).replace(/\D+/g, '').slice(-10))}">${esc(prettyPhone(c.phone))}</a>` : '-'}</td>
          <td><span class="pill">${DUE_STATE[c.state] || esc(c.state)}</span></td>
          <td>${c.last_visit_at ? dayLabel(c.last_visit_at) : '-'}</td>
          <td>${c.due_on ? dayLabel(`${c.due_on}T12:00:00+05:30`) : '-'}</td>
          <td class="r num">${count(c.visits)}</td></tr>`).join('')}</tbody></table></div>`
      : '<p class="pn-empty">Nobody is due right now.</p>') : skeleton}
  `);
}

function ratingsView() {
  const r = S.ratings;
  const stars = (n) => `<span class="stars" aria-label="${n} of 5 stars">${'★'.repeat(n)}<i>${'★'.repeat(5 - n)}</i></span>`;
  const owner = S.role === 'owner';
  return shell(`
    <h1 class="pn-h">Ratings <small>last 90 days</small></h1>
    <p class="hint">Customers are asked after each visit. A rating of 3 or less also comes to you straight away, so you can put it right. Everyone who rates is offered your public review link - whatever they gave. Asking only happy customers is against Google's rules.</p>
    ${r ? `
      <div class="pn-stats">
        ${stat('Average', r.average != null ? Number(r.average).toFixed(1) : '-')}
        ${stat('Ratings', count(r.count))}
        ${stat('3 stars or fewer', count(r.low), 'Worth a call')}
      </div>
      <h2 class="pn-h2">Public review link</h2>
      ${owner ? `<form data-form="review-url" class="pn-bar">
          <input type="url" name="url" inputmode="url" placeholder="https://g.page/r/…" value="${esc(r.review_url || '')}" aria-label="Public review link">
          <button class="btn" ${S.savingUrl ? 'disabled' : ''}>Save</button>
        </form>
        ${S.urlProblem ? `<div class="alert err">${esc(S.urlProblem)}</div>` : r.saved ? '<div class="alert ok" role="status">Review link saved.</div>' : ''}
        <p class="hint">Usually your Google review link: on Google Maps, open your business, then Share → "Ask for reviews". Leave it empty to offer none.</p>`
      : `<p>${r.review_url ? `<a href="${esc(r.review_url)}" target="_blank" rel="noopener">${esc(r.review_url)}</a>` : 'Not set. The owner sets it here.'}</p>`}
      <h2 class="pn-h2">Recent</h2>
      ${(r.recent || []).length ? `<ul class="pn-list">${r.recent.map((x) => `
        <li class="pn-row${x.stars <= 3 ? ' low' : ''}"><div class="pn-main"><b>${esc(x.name || '-')}</b>${x.comment ? `<span>${esc(x.comment)}</span>` : ''}</div>
          <div class="pn-side">${stars(Number(x.stars) || 0)}<small class="hint">${x.at ? dayLabel(x.at) : ''}</small></div></li>`).join('')}</ul>`
      : '<p class="pn-empty">No ratings yet.</p>'}`
    : skeleton}
  `);
}

function insightsView() {
  const i = S.insights;
  const table = (title, head, rows) => rows.length ? `<h2 class="pn-h2">${title}</h2>
    <div class="pn-table-wrap"><table class="pn-table"><thead><tr>${head.map((h, k) => `<th${k ? ' class="r"' : ''}>${h}</th>`).join('')}</tr></thead>
    <tbody>${rows.map((r) => `<tr>${r.map((c, k) => `<td${k ? ' class="r num"' : ''}>${c}</td>`).join('')}</tr>`).join('')}</tbody></table></div>` : '';
  const take = i?.add_on_take_up || {};
  const wb = i?.win_back || {};
  return shell(`
    <h1 class="pn-h">What earns</h1>
    <div class="pn-bar">${[7, 30, 90].map((d) => `<button type="button" class="btn ${S.days === d ? 'accent' : 'ghost'}" data-days="${d}">${d} days</button>`).join('')}</div>
    ${!i ? skeleton : !Number(take.visits) && !Number(wb.sent) ? '<p class="pn-empty">Nothing completed in this period yet.</p>' : `
      <div class="pn-stats">
        ${stat('Visits with an add-on', `${count(take.with_add_on)} of ${count(take.visits)}`)}
        ${(S.features || []).includes('win_back') ? stat('Win-back', `${count(wb.returned)} came back`, `of ${count(wb.sent)} sent`) : ''}
      </div>
      ${table('By stylist', ['Stylist', 'Visits', 'Revenue', 'Tips'], (i.by_stylist || []).map((r) => [esc(r.name || 'Not assigned'), count(r.visits), money(r.revenue_paise), money(r.tips_paise)]))}
      ${table('Top services', ['Service', 'Times', 'Revenue'], (i.top_services || []).map((r) => [esc(r.name), count(r.count), money(r.revenue_paise)]))}
      ${table('Top add-ons', ['Add-on', 'Times', 'Revenue'], (i.top_add_ons || []).map((r) => [esc(r.name), count(r.count), money(r.revenue_paise)]))}
      ${table('Top customers', ['Customer', 'Visits', 'Spent'], (i.top_customers || []).map((r) => [esc(r.name || '-'), count(r.visits), money(r.spend_paise)]))}
    `}
  `);
}

const ROLE = { owner: 'Owner', manager: 'Manager', staff: 'Stylist' };
const LOGIN_ERRORS = {
  number_in_use: 'That number already signs in to a salon. That login has to be switched off first.',
  plan_limit: 'Your plan has room for no more staff logins. Switch one off, or ask Crayora about a bigger plan.',
  bad_phone: 'That is not a valid mobile number.',
  name_required: 'Enter their name.',
  bad_role: 'Choose a role.',
  rate_limited: 'Too many codes for this number. Wait a few minutes and try again.',
  wrong_code: 'That code did not match. Ask them to read it again.',
  expired: 'That code has expired. Send a new one.',
  too_many_attempts: 'Too many tries. Send a new code.',
  send_failed: 'The code could not be sent. Try again in a minute.',
  salon_unavailable: 'Your salon cannot add logins right now. Write to crayoratech@gmail.com.',
  owner_login: 'Your own login cannot be switched off.',
};
const loginProblem = (e) => LOGIN_ERRORS[e] || 'That did not work. Please try again.';

function teamView() {
  const a = S.add;
  const rows = S.logins;
  const form = !a ? `<button class="btn accent" type="button" data-act="add-open">Add a login</button>`
    : a.challenge ? `
      <form class="card-step pn-add" data-form="add-verify">
        <h2>Enter ${esc(a.name)}'s code</h2>
        <p class="sub">We sent a code to ••••${esc(a.phone.slice(-4))}. Ask ${esc(a.name)} to read it out, and type it here.</p>
        ${a.problem ? `<div class="alert err">${esc(a.problem)}</div>` : ''}
        <div class="f"><label for="add-code">Their code</label>
          ${codeBoxes({ id: 'add-code', name: 'code', label: 'Their 6-digit code', autocomplete: 'off' })}</div>
        <div class="nav-row"><button class="btn accent" ${a.busy ? 'disabled' : ''}>Verify</button>
          <button class="linkbtn" type="button" data-act="add-resend">Send a new code</button>
          <button class="linkbtn" type="button" data-act="add-cancel">Cancel</button></div>
      </form>`
    : `
      <form class="card-step pn-add" data-form="add-send">
        <h2>Add a login</h2>
        <p class="sub">A login is added only for a number its owner has with them: we text them a code, and they read it out to you.</p>
        ${a.problem ? `<div class="alert err">${esc(a.problem)}</div>` : ''}
        <div class="fields">
          <div class="f"><label for="add-name">Name</label><input type="text" id="add-name" name="name" autocomplete="off" maxlength="80" value="${esc(a.name)}" required></div>
          <div class="f"><label for="add-phone">Their mobile number</label>
            <div class="prefix"><span>+91</span><input type="tel" id="add-phone" name="phone" inputmode="numeric" autocomplete="off" value="${esc(a.phone)}" required></div></div>
          <div class="f full"><span class="lbl">Role</span><div class="seg">
            <label><input type="radio" name="role" value="staff" ${a.role !== 'manager' ? 'checked' : ''}><span>Stylist - sees the day, starts and finishes services</span></label>
            <label><input type="radio" name="role" value="manager" ${a.role === 'manager' ? 'checked' : ''}><span>Manager - runs the day, the menu and the team</span></label>
          </div></div>
        </div>
        <div class="nav-row"><button class="btn accent" ${a.busy ? 'disabled' : ''}>Send them a code</button>
          <button class="linkbtn" type="button" data-act="add-cancel">Cancel</button></div>
      </form>`;
  return shell(`
    <h1 class="pn-h">Team logins</h1>
    <p class="hint">Managers and stylists sign in to the app with the salon code and their own number.</p>
    ${form}
    ${rows ? `<ul class="pn-list">${rows.map((l) => `<li class="pn-row">
      <div class="pn-main"><b>${esc(l.name)}</b><span>${ROLE[l.role] || esc(l.role)} · ••••${esc(l.phone_last4)} ·
        ${!l.active ? 'Switched off' : l.signed_in ? 'Can sign in' : 'Not signed in yet'}</span></div>
      <div class="pn-side">${l.role === 'owner' ? '' : `<label class="switch"><input type="checkbox" data-login="${esc(l.id)}" ${l.active ? 'checked' : ''}
        aria-label="${l.active ? 'Switch off' : 'Switch on'} ${esc(l.name)}"></label>`}</div>
    </li>`).join('')}</ul>` : skeleton}
  `);
}

// ---------------------------------------------------------------------------
// Loading
// ---------------------------------------------------------------------------

function fail(e) {
  if (e?.status === 401) return;
  S.error = e?.status === 0 ? 'We could not reach the server. Check your connection.' : 'Something did not load. Please try again.';
  render();
}

async function loadBookings() {
  const start = new Date(`${S.day}T00:00:00+05:30`);
  const end = new Date(start.getTime() + 86400000);
  const select = 'id,starts_at,status,total_paise,customers(name),staff(name),booking_items(name_snapshot,kind)';
  S.bookings = await rest(`bookings?select=${encodeURIComponent(select)}&and=(starts_at.gte.${encodeURIComponent(start.toISOString())},starts_at.lt.${encodeURIComponent(end.toISOString())})&order=starts_at`);
}

async function loadCustomers(append = false) {
  const last = append && S.customers?.length ? S.customers[S.customers.length - 1] : null;
  const rows = await rpc('list_customers', {
    p_search: S.search.trim() || null,
    p_cursor_last_visit: last?.last_visit_at ?? null,
    p_cursor_id: last?.id ?? null,
    p_limit: 31,
  });
  S.more = rows.length > 30;
  const page = rows.slice(0, 30);
  S.customers = append ? [...(S.customers || []), ...page] : page;
}

async function loadView() {
  S.error = '';
  try {
    if (S.view === 'today') {
      S.day = todayIso();
      const [dash] = await Promise.all([rpc('owner_dashboard'), loadBookings()]);
      S.dash = dash;
    } else if (S.view === 'bookings') {
      S.bookings = null; render();
      await loadBookings();
    } else if (S.view === 'customers') {
      S.customers = null; render();
      await loadCustomers();
    } else if (S.view === 'team') {
      S.logins = await rpc('list_staff_logins');
    } else if (S.view === 'due') {
      S.due = null; render();
      S.due = await rpc('due_customers', { p_limit: 500 });
    } else if (S.view === 'insights') {
      S.insights = null; render();
      S.insights = await rpc('owner_insights', { p_days: S.days });
    } else if (S.view === 'ratings') {
      S.ratings = null; render();
      S.ratings = await rpc('rating_summary', { p_days: 90 });
    }
    // What the plan carries decides which tabs show; the server refuses the
    // rest whatever is shown (0125).
    if (!S.features) S.features = await rpc('my_features').catch(() => []);
    if (!S.salonName) {
      const b = await rpc('my_branding').catch(() => null);
      S.salonName = b?.display_name || '';
      if (SESSION) { SESSION.salon_name = S.salonName; saveSession(SESSION); }
    }
  } catch (e) {
    return fail(e);
  }
  render();
}

// ---------------------------------------------------------------------------
// Render and events
// ---------------------------------------------------------------------------

function render() {
  const signedIn = !!SESSION && S.view !== 'signin';
  $('#brand-name').innerHTML = `${esc(signedIn && S.salonName ? S.salonName : 'Cray Salon')}<small>Salon panel</small>`;
  $('#top-right').innerHTML = signedIn
    ? `<span class="long">${ROLE[S.role] || ''} · </span><button class="linkbtn" type="button" data-act="signout">Sign out</button>`
    : '<a href="mailto:crayoratech@gmail.com" aria-label="Email crayoratech@gmail.com for help"><span class="addr">crayoratech@gmail.com</span><span class="short">Help</span></a>';
  if (!signedIn) { main.innerHTML = signinView(); return; }
  main.innerHTML = ({ today: todayView, due: dueView, bookings: bookingsView, customers: customersView,
    insights: insightsView, ratings: ratingsView, team: teamView }[S.view] || todayView)();
}

document.addEventListener('submit', async (ev) => {
  const form = ev.target.closest('form[data-form]');
  if (!form) return;
  ev.preventDefault();
  const kind = form.dataset.form;
  const v = (n) => form.elements[n]?.value ?? '';
  if (kind === 'code') return submitCode(v('code'));
  if (kind === 'phone') {
    S.phone = cleanPhone(v('phone'));
    if (!MOBILE.test(S.phone)) { S.problem = problemOf('invalid_phone'); return render(); }
    return sendCode();
  }
  if (kind === 'otp') {
    const code = v('otp').replace(/\D+/g, '');
    if (code.length < 4) return;
    return verify(code);
  }
  if (kind === 'search') { S.search = v('q'); S.customers = null; render(); return loadCustomers().then(render, fail); }
  if (kind === 'add-send') {
    S.add = { ...S.add, name: v('name').trim(), phone: cleanPhone(v('phone')), role: form.elements.role.value };
    return addSend();
  }
  if (kind === 'add-verify') return addVerify(v('code').replace(/\D+/g, ''));
  if (kind === 'review-url') {
    const url = v('url').trim();
    if (url && !/^https:\/\/[^\s<>"]+$/.test(url)) { S.urlProblem = 'That does not look like an https:// link.'; return render(); }
    S.savingUrl = true; S.urlProblem = ''; render();
    try {
      const r = await rpc('set_review_url', { p_url: url || null });
      if (!r?.ok) S.urlProblem = r?.reason === 'bad_url' ? 'That does not look like an https:// link.' : 'That could not be saved. Please try again.';
      else S.ratings = { ...S.ratings, review_url: r.review_url, saved: true };
    } catch (e) { S.savingUrl = false; return fail(e); }
    S.savingUrl = false; return render();
  }
});

async function addSend() {
  const a = S.add;
  if (!a.name) { a.problem = loginProblem('name_required'); return render(); }
  if (!MOBILE.test(a.phone)) { a.problem = loginProblem('bad_phone'); return render(); }
  a.busy = true; a.problem = ''; render();
  const r = await edgeCall('staff-login', { action: 'send', name: a.name, phone: a.phone, role: a.role }, true);
  a.busy = false;
  if (!r.ok || !r.body?.challenge_id) { a.problem = loginProblem(r.body?.error); return render(); }
  a.challenge = r.body.challenge_id;
  render();
  $('#add-code')?.focus();
}

async function addVerify(code) {
  const a = S.add;
  if (code.length < 4) return;
  a.busy = true; a.problem = ''; render();
  const r = await edgeCall('staff-login', { action: 'verify', challenge_id: a.challenge, code }, true);
  a.busy = false;
  if (!r.ok || !r.body?.ok) {
    const e = r.body?.error;
    a.problem = loginProblem(e);
    // Refusals about the person, not the code, go back to the details.
    if (!['wrong_code', 'expired', 'too_many_attempts'].includes(e)) a.challenge = null;
    return render();
  }
  S.add = null;
  S.error = '';
  S.logins = await rpc('list_staff_logins').catch(() => S.logins);
  render();
  main.insertAdjacentHTML('afterbegin', `<div class="alert ok pn-toast">${esc(a.name)} can now sign in.</div>`);
}

// Every customer, for the owner's own records - the salon is the data
// fiduciary, and its list is its own. Pages of 100 through the same tenant-
// scoped function the screen uses; capped so a mistake cannot loop forever.
async function exportCustomers() {
  if (S.exporting) return;
  S.exporting = true; render();
  try {
    const all = [];
    let last = null;
    for (let page = 0; page < 100; page += 1) {
      const rows = await rpc('list_customers', {
        p_search: null, p_cursor_last_visit: last?.last_visit_at ?? null, p_cursor_id: last?.id ?? null, p_limit: 100,
      });
      all.push(...rows);
      if (rows.length < 100) break;
      last = rows[rows.length - 1];
    }
    download(`customers-${todayIso()}.csv`, ['Name', 'Number', 'Last visit', 'Visits', 'Wallet (Rs)'],
      all.map((c) => [c.name, c.phone, c.last_visit_at ? c.last_visit_at.slice(0, 10) : '', c.visit_count,
        (Number(c.balance_paise || 0) / 100).toFixed(2)]));
  } catch (e) {
    fail(e);
  } finally {
    S.exporting = false; render();
  }
}

document.addEventListener('click', async (ev) => {
  if (ev.target.closest('[data-act="dock-close"]')) { S.moreOpen = false; return render(); }
  const b = ev.target.closest('button');
  if (!b) return;
  const act = b.dataset.act;
  if (b.dataset.tab) { S.view = b.dataset.tab; S.moreOpen = false; render(); scrollTo(0, 0); return loadView(); }
  if (act === 'dock-more') { S.moreOpen = !S.moreOpen; return render(); }
  if (act === 'signout') return signOut();
  if (act === 'back-code') { S.step = 'code'; S.problem = ''; return render(); }
  if (act === 'back-phone') { S.step = 'phone'; S.problem = ''; stopTicker(); return render(); }
  if (act === 'resend') return sendCode();
  if (act === 'more') { try { await loadCustomers(true); } catch (e) { return fail(e); } return render(); }
  if (b.dataset.days) { S.days = Number(b.dataset.days); return loadView(); }
  if (act === 'due-csv') {
    return download(`due-${todayIso()}.csv`, ['Name', 'Number', 'Status', 'Last visit', 'Due on', 'Visits'],
      (S.due || []).map((c) => [c.name, c.phone, DUE_STATE[c.state] || c.state,
        c.last_visit_at ? c.last_visit_at.slice(0, 10) : '', c.due_on || '', c.visits]));
  }
  if (act === 'customers-csv') return exportCustomers();
  if (act === 'add-open') { S.add = { name: '', phone: '', role: 'staff', problem: '' }; return render(); }
  if (act === 'add-cancel') { S.add = null; return render(); }
  if (act === 'add-resend') { S.add.challenge = null; return addSend(); }
  if (b.dataset.day !== undefined) {
    const n = Number(b.dataset.day);
    if (n === 0) S.day = todayIso();
    else {
      const d = new Date(`${S.day}T12:00:00+05:30`);
      d.setUTCDate(d.getUTCDate() + n);
      S.day = new Intl.DateTimeFormat('en-CA', { timeZone: TZ }).format(d);
    }
    return loadView();
  }
  if (b.dataset.cancel) {
    const reason = prompt('Cancel this booking? The customer is told. Reason (optional):', '');
    if (reason === null) return;
    b.disabled = true;
    try {
      await rpc('cancel_booking', { p_client_action_id: crypto.randomUUID(), p_booking_id: b.dataset.cancel, p_reason: reason.trim() || null });
      await loadBookings();
      render();
    } catch (e) {
      fail(e);
    }
  }
});

document.addEventListener('change', async (ev) => {
  const t = ev.target;
  if (t.id === 'day' && t.value) { S.day = t.value; return loadView(); }
  if (t.dataset.login) {
    t.disabled = true;
    try {
      const r = await rpc('set_staff_login_active', { p_user_id: t.dataset.login, p_active: t.checked });
      if (!r?.ok) S.error = loginProblem(r?.reason);
      S.logins = await rpc('list_staff_logins');
    } catch (e) {
      return fail(e);
    }
    render();
  }
});

render();
if (SESSION) loadView();

// The More sheet closes on Escape, as any sheet does.
document.addEventListener('keydown', (ev) => {
  if (ev.key === 'Escape' && S.moreOpen) { S.moreOpen = false; render(); }
});
