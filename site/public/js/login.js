// One door for everyone (0124, ADR-44):
//   * a new salon owner creates an account - name, mobile, city - and proves
//     the number with an OTP;
//   * a returning owner logs in with the number alone;
//   * a Crayora operator's number, once proven, is sent to the console - which
//     asks for its own password and authenticator. This page gives them nothing.
// Which of the three you are is only known AFTER the OTP, so the page tells
// nobody anything about a number they cannot receive SMS on.

import { CONSOLE_URL, SUPPORT_EMAIL, TURNSTILE_SITE_KEY } from './config.js';
import { api, getSession, setSession, esc, digits, cleanPhone, prettyPhone } from './session.js';
import { codeBoxes } from './otp.js';

const $ = (s) => document.querySelector(s);
const MOBILE = /^[6-9][0-9]{9}$/;
const q = new URLSearchParams(location.search);

/** Only our own pages: never an open redirect. */
function nextUrl() {
  let n = q.get('next') || '';
  if (n === 'start') n = '/start';
  if (!/^\/(start|account)(\?[A-Za-z0-9=&_-]*)?$/.test(n)) n = '/account';
  const plan = q.get('plan');
  if (plan && /^(starter|growth|pro)$/.test(plan) && n.startsWith('/start') && !n.includes('plan=')) {
    n += (n.includes('?') ? '&' : '?') + `plan=${plan}`;
  }
  // 0138: monthly or yearly, as chosen on the pricing page.
  const cycle = q.get('cycle');
  if ((cycle === 'yearly' || cycle === 'monthly') && n.startsWith('/start') && !n.includes('cycle=')) {
    n += (n.includes('?') ? '&' : '?') + `cycle=${cycle}`;
  }
  return n;
}

const S = {
  mode: q.get('next')?.includes('start') || q.get('plan') ? 'create' : 'login',
  name: '', phone: '', city: '',
  challenge: null, until: 0, code: '',
  stage: 'details',          // details | code | profile | admin
  busy: false,
  errors: {},
  flash: q.get('bye') ? { kind: 'ok', text: 'You are logged out.' } : null,
  turnstile: '',
};

function field(id, label, input, err, hint = '') {
  return `<div class="f full ${err ? 'bad' : ''}">
    <label for="${id}">${label} <span class="star" aria-hidden="true">*</span></label>
    ${input}
    ${err ? `<div class="err">${esc(err)}</div>` : hint ? `<div class="hint">${hint}</div>` : ''}
  </div>`;
}

function render() {
  const f = S.flash ? `<div class="alert ${S.flash.kind}" role="alert">${S.flash.text}</div>` : '';
  let body = '';

  if (S.stage === 'admin') {
    body = `<h1>Crayora console</h1>
      <p class="sub">This number belongs to a Crayora operator. The console has its own login, with your password and authenticator.</p>
      <a class="btn accent" href="${CONSOLE_URL}">Go to the console <span class="arrow" aria-hidden="true">→</span></a>`;
  } else if (S.stage === 'profile') {
    body = `<h1>Welcome to Cray Salon</h1>
      <p class="sub">Your number is verified. Tell us who you are, and we’ll set up your account.</p>
      <div class="fields">
        ${field('name', 'Your full name', `<input type="text" id="name" autocomplete="name" value="${esc(S.name)}" placeholder="Asha Rao">`, S.errors.name)}
        ${field('city', 'City', `<input type="text" id="city" autocomplete="address-level2" value="${esc(S.city)}" placeholder="Bhubaneswar">`, S.errors.city, 'Where your salon is.')}
      </div>
      <div class="nav-row"><div class="left"></div>
        <button class="btn accent" type="button" data-profile ${S.busy ? 'disabled' : ''}>${S.busy ? '<span class="spin"></span> Saving' : 'Continue <span class="arrow" aria-hidden="true">→</span>'}</button></div>`;
  } else if (S.stage === 'code') {
    const left = Math.max(0, Math.ceil((S.until - Date.now()) / 1000));
    body = `<h1>Enter the code</h1>
      <p class="sub">We sent a 6-digit code to <b>${esc(prettyPhone(S.phone))}</b>. <button class="linkbtn" type="button" data-change>Change number</button></p>
      <div class="otp-row">
        ${field('otp', 'Code', codeBoxes({ id: 'otp', label: '6-digit code', value: S.code }), S.errors.otp)}
        <button class="btn accent" type="button" data-verify ${S.busy ? 'disabled' : ''}>${S.busy ? '<span class="spin"></span> Checking' : 'Verify'}</button>
      </div>
      <p class="hint">Didn’t get it? <button class="linkbtn" type="button" id="resend" data-resend ${left ? 'disabled' : ''}>${left ? `Resend in ${left}s` : 'Send a new code'}</button></p>
      <div id="ts" style="margin-top:12px"></div>`;
  } else {
    const create = S.mode === 'create';
    body = `<div class="tabs" role="tablist">
        <button role="tab" type="button" data-mode="create" aria-selected="${create}">Create account</button>
        <button role="tab" type="button" data-mode="login" aria-selected="${!create}">Log in</button>
      </div>
      <h1>${create ? 'Start your salon’s app' : 'Welcome back'}</h1>
      <p class="sub">${create ? 'Create your account. Then fill in your salon’s details and choose a plan, at your own pace. Everything is saved as you go.' : 'Log in with your mobile number to see your application or your live salon.'}</p>
      <div class="fields">
        ${create ? field('name', 'Your full name', `<input type="text" id="name" autocomplete="name" value="${esc(S.name)}" placeholder="Asha Rao">`, S.errors.name) : ''}
        ${field('phone', 'Mobile number', `<div class="prefix"><span>+91</span><input type="tel" id="phone" inputmode="numeric" autocomplete="tel-national" maxlength="14" placeholder="98765 43210" value="${esc(S.phone)}"></div>`, S.errors.phone, 'We’ll send a 6-digit code by SMS.')}
        ${create ? field('city', 'City', `<input type="text" id="city" autocomplete="address-level2" value="${esc(S.city)}" placeholder="Bhubaneswar">`, S.errors.city, 'Where your salon is.') : ''}
      </div>
      <div id="ts" style="margin-top:18px"></div>
      <div class="nav-row"><div class="left"></div>
        <button class="btn accent" type="button" data-send ${S.busy ? 'disabled' : ''}>${S.busy ? '<span class="spin"></span> Sending' : 'Send code <span class="arrow" aria-hidden="true">→</span>'}</button></div>`;
  }
  $('#box').innerHTML = f + body;
  if (S.stage === 'details' || S.stage === 'code') mountTurnstile();
}

// ---- Turnstile (only when a site key is configured) -------------------------
let tsLoaded = null;
function mountTurnstile() {
  if (!TURNSTILE_SITE_KEY) return;
  tsLoaded ??= new Promise((res) => {
    const s = document.createElement('script');
    s.src = 'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';
    s.async = true; s.onload = res; s.onerror = res;
    document.head.appendChild(s);
  });
  tsLoaded.then(() => {
    const el = $('#ts');
    if (!el || !window.turnstile || el.childElementCount) return;
    // The site is light only; Turnstile's default 'auto' follows the phone's
    // dark mode and drew a black box on the white card (12 Dec 2026).
    window.turnstile.render(el, { sitekey: TURNSTILE_SITE_KEY, theme: 'light', callback: (t) => { S.turnstile = t; },
      'expired-callback': () => { S.turnstile = ''; } });
  });
}

// ---- actions ----------------------------------------------------------------
function readInputs() {
  if ($('#name')) S.name = $('#name').value;
  if ($('#city')) S.city = $('#city').value;
  if ($('#phone')) S.phone = cleanPhone($('#phone').value);
}

async function send() {
  readInputs();
  const e = {};
  if (S.mode === 'create' && S.name.trim().length < 2) e.name = 'Enter your full name.';
  if (!MOBILE.test(S.phone)) e.phone = 'Enter your 10-digit mobile number.';
  if (S.mode === 'create' && S.city.trim().length < 2) e.city = 'Enter your city.';
  S.errors = e;
  if (Object.keys(e).length) { render(); return; }
  if (TURNSTILE_SITE_KEY && !S.turnstile) { S.flash = { kind: 'err', text: 'Please complete the check above first.' }; render(); return; }

  S.busy = true; S.flash = null; render();
  const r = await api('otp_send', { phone: S.phone, turnstile: S.turnstile });
  S.busy = false;
  S.turnstile = '';
  if (!r.ok) {
    S.flash = { kind: 'err', text: r.status === 429 ? 'Too many codes asked for this number. Please wait 10 minutes and try again.'
      : r.status === 403 ? 'We couldn’t confirm you’re not a bot. Please try again.'
      : r.body.error === 'invalid_phone' ? 'That doesn’t look like an Indian mobile number.'
      : 'We couldn’t send the code just now. Please try again in a minute.' };
    render();
    return;
  }
  S.challenge = r.body.challenge_id;
  S.until = Date.now() + 30_000;
  S.code = '';
  S.stage = 'code';
  S.flash = { kind: 'info', text: 'Code sent. It can take up to a minute to arrive.' };
  render();
  $('#otp')?.focus();
  tick();
}

let timer = null;
function tick() {
  clearInterval(timer);
  timer = setInterval(() => {
    const el = $('#resend');
    if (!el) { clearInterval(timer); return; }
    const left = Math.max(0, Math.ceil((S.until - Date.now()) / 1000));
    el.disabled = left > 0;
    el.textContent = left ? `Resend in ${left}s` : 'Send a new code';
    if (!left) clearInterval(timer);
  }, 1000);
}

async function verify() {
  const code = digits(S.code);
  if (code.length !== 6) { S.errors = { otp: 'Enter all 6 digits.' }; render(); $('#otp')?.focus(); return; }
  S.busy = true; S.errors = {}; S.flash = null; render();
  const r = await api('otp_verify', {
    challenge_id: S.challenge, phone: S.phone, code,
    name: S.mode === 'create' ? S.name.trim() : '', city: S.mode === 'create' ? S.city.trim() : '',
  });
  S.busy = false;
  if (!r.ok) {
    const e = r.body.error;
    if (e === 'already_owner') {
      S.stage = 'details';
      S.flash = { kind: 'err', text: `This number is already a login for a salon on Cray Salon. Use the Cray Salon app to sign in, or write to <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a> to start another salon.` };
    } else if (e === 'wrong_code') {
      S.errors = { otp: `That code isn’t right.${r.body.attempts_left ? ` ${r.body.attempts_left} tries left.` : ''}` };
    } else if (e === 'too_many_attempts' || e === 'expired') {
      S.stage = 'details';
      S.flash = { kind: 'err', text: e === 'expired' ? 'That code has expired. Send a new one.' : 'Too many wrong tries. Send a new code.' };
    } else {
      S.flash = { kind: 'err', text: 'We couldn’t check the code just now. Please try again.' };
    }
    render();
    return;
  }
  if (r.body.admin) {
    S.stage = 'admin';
    render();
    setTimeout(() => location.assign(r.body.console_url || CONSOLE_URL), 1500);
    return;
  }
  setSession({ app: { id: r.body.application_id, token: r.body.token }, phone: S.phone });
  if (r.body.needs_profile) {
    S.stage = 'profile';
    S.flash = { kind: 'ok', text: 'Number verified.' };
    render();
    $('#name')?.focus();
    return;
  }
  location.replace(nextUrl());
}

async function saveProfile() {
  readInputs();
  const e = {};
  if (S.name.trim().length < 2) e.name = 'Enter your full name.';
  if (S.city.trim().length < 2) e.city = 'Enter your city.';
  S.errors = e;
  if (Object.keys(e).length) { render(); return; }
  S.busy = true; render();
  const s = getSession();
  const r = await api('profile', { application_id: s.app.id, token: s.app.token, name: S.name.trim(), city: S.city.trim() });
  S.busy = false;
  if (!r.ok) { S.flash = { kind: 'err', text: 'We couldn’t save that. Please try again.' }; render(); return; }
  location.replace(nextUrl());
}

// ---- events -----------------------------------------------------------------
document.addEventListener('click', (ev) => {
  const t = ev.target.closest('button');
  if (!t) return;
  const ds = t.dataset;
  if ('mode' in ds) { readInputs(); S.mode = ds.mode; S.errors = {}; S.flash = null; render(); $(S.mode === 'create' ? '#name' : '#phone')?.focus(); }
  else if ('send' in ds || 'resend' in ds) send();
  else if ('verify' in ds) verify();
  else if ('change' in ds) { S.stage = 'details'; S.flash = null; render(); $('#phone')?.focus(); }
  else if ('profile' in ds) saveProfile();
});

document.addEventListener('input', (ev) => {
  if (ev.target.id === 'otp') {
    S.code = digits(ev.target.value).slice(0, 6);
    ev.target.value = S.code;
    if (S.code.length === 6 && !S.busy) verify();
  }
});

document.addEventListener('keydown', (ev) => {
  if (ev.key !== 'Enter' || ev.target.tagName !== 'INPUT') return;
  ev.preventDefault();
  if (S.stage === 'details') send();
  else if (S.stage === 'code') verify();
  else if (S.stage === 'profile') saveProfile();
});

// Already logged in on this browser: straight on.
if (getSession() && !q.get('bye')) location.replace(nextUrl());
else render();
