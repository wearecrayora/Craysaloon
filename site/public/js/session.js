// The owner's session on this site (0124, ADR-44), shared by the login page,
// the dashboard and the application form.
//
// The session IS the application's token: a random 32-byte value the server
// stores only as a hash, valid 30 days from its last use. It lives in this
// browser's localStorage and nowhere else - never in a cookie, a URL or a log.

import { SIGNUP_URL, PUBLISHABLE_KEY } from './config.js';

// The key 0123's form used, so a browser that was mid-application keeps it.
const LS_KEY = 'cray-signup-v1';

export async function api(action, payload = {}) {
  try {
    const r = await fetch(SIGNUP_URL, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        apikey: PUBLISHABLE_KEY,
        authorization: `Bearer ${PUBLISHABLE_KEY}`,
      },
      body: JSON.stringify({ action, ...payload }),
    });
    let body = {};
    try { body = await r.json(); } catch { /* empty */ }
    return { status: r.status, ok: r.ok, body };
  } catch {
    return { status: 0, ok: false, body: { error: 'network' } };
  }
}

/** { app: {id, token}, phone, plan } or null. */
export function getSession() {
  try {
    const s = JSON.parse(localStorage.getItem(LS_KEY) || 'null');
    return s?.app?.id && s?.app?.token ? s : null;
  } catch {
    return null;
  }
}

export function setSession(next) {
  const cur = getSession() || {};
  localStorage.setItem(LS_KEY, JSON.stringify({ ...cur, ...next }));
}

export function clearSession() {
  localStorage.removeItem(LS_KEY);
}

export const withApp = (s = getSession()) => ({ application_id: s?.app?.id, token: s?.app?.token });

/** Sends a logged-out visitor to the login page, remembering where they were going. */
export function requireLogin(next) {
  const s = getSession();
  if (s) return s;
  location.replace(`/login?next=${encodeURIComponent(next)}`);
  return null;
}

export async function logout() {
  const s = getSession();
  if (s) await api('logout', withApp(s));
  clearSession();
  location.replace('/login?bye=1');
}

export const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
export const digits = (v) => String(v ?? '').replace(/\D+/g, '');
export const rupees = (n) => '₹' + Number(n || 0).toLocaleString('en-IN');
export const prettyPhone = (p) => (p && p.length === 10 ? `+91 ${p.slice(0, 5)} ${p.slice(5)}` : p || '');
/** "98200 11111", "+91 98200-11111", "098200 11111" -> "9820011111". */
export const cleanPhone = (v) => digits(v).replace(/^91(?=\d{10}$)/, '').replace(/^0(?=\d{10}$)/, '');
