// The salon's own payment gateway (0124, ADR-44; RULES 8.12 as amended).
// Used on the dashboard and as a step of the application form.
//
// Customer money settles into the SALON's own Razorpay account - never
// Crayora's - so the salon brings its own keys. They can be entered here until
// the salon is live. Then:
//   * the server checks them with Razorpay before storing anything;
//   * they go straight to Vault and are never shown again, here or anywhere;
//   * once the salon is live, only Crayora can change them.
// PayU and PhonePe are shown and not built yet: an owner who uses one can say
// so, and Crayora sees who is waiting.

import { api, withApp, esc } from './session.js';

const PROVIDERS = [
  { code: 'razorpay', name: 'Razorpay', note: 'UPI, cards, netbanking, wallets', ready: true },
  { code: 'payu', name: 'PayU', note: 'Coming soon', ready: false },
  { code: 'phonepe', name: 'PhonePe', note: 'Coming soon', ready: false },
];

/** A webhook secret nobody else has: 32 random characters, made in this browser. */
function newSecret() {
  const a = new Uint8Array(24);
  crypto.getRandomValues(a);
  return btoa(String.fromCharCode(...a)).replace(/[+/=]/g, '').slice(0, 32);
}

export function createGateway({ onSaved } = {}) {
  const G = {
    open: false, busy: false, err: '', ok: '',
    pick: 'razorpay', keyId: '', keySecret: '', hook: newSecret(), copied: '',
    interest: null,
  };

  function view(info, webhookUrl) {
    const gw = info || {};
    const added = !!gw.added;
    const date = gw.verified_at ? new Date(gw.verified_at).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' }) : '';
    let status = '';
    if (added) {
      status = `<div class="gw-status ${gw.mode === 'test' ? 'warn' : 'ok'}">
        <b>Razorpay keys added</b> · ${gw.mode === 'live' ? 'live' : 'TEST'} mode · key <span class="code">${esc(gw.key_id || '')}</span>
        · secret ending <span class="code">${esc(gw.last4 || '')}</span>${date ? ` · checked with Razorpay on ${esc(date)}` : ''}
        ${gw.mode === 'test' ? '<br>These are test keys: no real money can be taken with them. Add your live keys before your salon goes live.' : ''}
      </div>`;
    } else if (gw.provider === 'payu' || gw.provider === 'phonepe') {
      status = `<div class="gw-status warn">You told us you use <b>${gw.provider === 'payu' ? 'PayU' : 'PhonePe'}</b>. We’ll let you know when it’s ready. Until then you can use Razorpay.</div>`;
    }

    if (gw.locked) {
      return `${status}<p class="hint">Your salon is live, so its payment keys are locked. To change them, write to <a href="mailto:crayoratech@gmail.com">crayoratech@gmail.com</a> and we’ll do it with you.</p>`;
    }
    if (added && !G.open) {
      return `${status}<p class="hint" style="margin-top:12px"><button class="linkbtn" type="button" data-gw-open>Replace these keys</button></p>`;
    }
    if (!G.open) {
      return `${status}<button class="btn" type="button" data-gw-open>Add your payment keys</button>`;
    }

    const p = PROVIDERS.find((x) => x.code === G.pick);
    return `${status}
      <div class="gw-pick" role="radiogroup" aria-label="Payment gateway">
        ${PROVIDERS.map((x) => `<label class="${x.ready ? '' : 'soon'}">
          <input type="radio" name="gw" value="${x.code}" data-gw-pick ${G.pick === x.code ? 'checked' : ''}>
          <b>${x.name}</b><small>${x.note}</small></label>`).join('')}
      </div>
      ${G.err ? `<div class="alert err" role="alert">${G.err}</div>` : ''}
      ${G.ok ? `<div class="alert ok" role="status">${G.ok}</div>` : ''}
      ${!p.ready ? `<p class="hint">${p.name} isn’t connected yet. Tell us you use it and we’ll let you know the day it is.
          Meanwhile, a free Razorpay account takes about a day to open.</p>
          <button class="btn" type="button" data-gw-interest="${p.code}" ${G.busy ? 'disabled' : ''}>I use ${p.name}, tell me when it’s ready</button>`
      : `<ol class="gw-steps">
          <li><span>In your <a href="https://dashboard.razorpay.com/app/website-app-settings/api-keys" target="_blank" rel="noopener">Razorpay dashboard</a>, open <b>Account &amp; Settings → API keys</b> and generate a key. Copy both values.</span></li>
          <li><span>Paste them here:</span>
            <div class="fields" style="margin-top:10px">
              <div class="f full"><label for="gwkey">Key ID <span class="star">*</span></label>
                <input type="text" id="gwkey" autocomplete="off" spellcheck="false" placeholder="rzp_live_…" value="${esc(G.keyId)}" data-gw="keyId"></div>
              <div class="f full"><label for="gwsecret">Key secret <span class="star">*</span></label>
                <input type="password" id="gwsecret" autocomplete="new-password" spellcheck="false" value="${esc(G.keySecret)}" data-gw="keySecret">
                <div class="hint">Stored encrypted. Nobody can read it back, not even our team.</div></div>
            </div></li>
          <li><span>Then open <b>Account &amp; Settings → Webhooks → Add new webhook</b> and enter:</span>
            <div class="copyrow"><span class="lbl">Webhook URL</span><code>${esc(webhookUrl || '')}</code>
              <button class="linkbtn" type="button" data-copy="${esc(webhookUrl || '')}">${G.copied === 'url' ? 'Copied' : 'Copy'}</button></div>
            <div class="copyrow"><span class="lbl">Secret</span><code>${esc(G.hook)}</code>
              <button class="linkbtn" type="button" data-copy="${esc(G.hook)}" data-which="hook">${G.copied === 'hook' ? 'Copied' : 'Copy'}</button></div>
            <div class="copyrow"><span class="lbl">Active events</span><code>payment.captured</code></div>
            <p class="hint">This is how a customer’s payment reaches your app the moment it’s made. Save the webhook in Razorpay before you continue.</p></li>
        </ol>
        <button class="btn accent" type="button" data-gw-save ${G.busy ? 'disabled' : ''}>${G.busy ? '<span class="spin"></span> Checking with Razorpay' : 'Check and save keys'}</button>
        ${added ? '<button class="linkbtn" type="button" data-gw-cancel style="margin-left:14px">Cancel</button>' : ''}`}`;
  }

  /** Returns true if it handled the event (and the page should re-render). */
  async function click(t, rerender) {
    const ds = t.dataset;
    if ('gwOpen' in ds) { G.open = true; G.err = ''; G.ok = ''; rerender(); return true; }
    if ('gwCancel' in ds) { G.open = false; rerender(); return true; }
    if ('copy' in ds) {
      try { await navigator.clipboard.writeText(ds.copy); } catch { /* the text is on screen */ }
      G.copied = ds.which || 'url';
      rerender();
      return true;
    }
    if ('gwInterest' in ds) {
      G.busy = true; rerender();
      const r = await api('gateway_interest', { ...withApp(), provider: ds.gwInterest });
      G.busy = false;
      G.ok = r.ok ? 'Thanks, noted. We’ll let you know.' : '';
      G.err = r.ok ? '' : 'Couldn’t save that. Please try again.';
      if (r.ok) onSaved?.();
      rerender();
      return true;
    }
    if ('gwSave' in ds) {
      G.err = ''; G.ok = '';
      if (!/^rzp_(live|test)_[A-Za-z0-9]{8,32}$/.test(G.keyId.trim())) { G.err = 'The Key ID starts with rzp_live_ or rzp_test_. Copy it again from Razorpay.'; rerender(); return true; }
      if (G.keySecret.trim().length < 8) { G.err = 'Paste the key secret too.'; rerender(); return true; }
      G.busy = true; rerender();
      const r = await api('gateway_save', {
        ...withApp(), provider: 'razorpay',
        key_id: G.keyId.trim(), key_secret: G.keySecret.trim(), webhook_secret: G.hook,
      });
      G.busy = false;
      if (r.ok) {
        // The secret leaves this page's memory as soon as it is stored.
        G.keySecret = ''; G.keyId = ''; G.open = false; G.hook = newSecret();
        G.ok = '';
        onSaved?.(r.body);
      } else {
        G.err = r.body.error === 'keys_rejected' ? 'Razorpay didn’t accept these keys. Check that the Key ID and secret are a pair, from the same mode (live or test).'
          : r.body.error === 'locked' ? 'Your salon is live, so its keys can only be changed by our team. Write to crayoratech@gmail.com.'
          : r.body.error === 'razorpay_unreachable' ? 'We couldn’t reach Razorpay just now. Please try again in a minute.'
          : r.status === 401 ? 'Your session ended. Log in again.'
          : 'Those keys couldn’t be saved. Check them and try again.';
      }
      rerender();
      return true;
    }
    return false;
  }

  function input(t) {
    if ('gw' in t.dataset) { G[t.dataset.gw] = t.value; return true; }
    return false;
  }

  function change(t, rerender) {
    if ('gwPick' in t.dataset) { G.pick = t.value; G.err = ''; G.ok = ''; rerender(); return true; }
    return false;
  }

  return { view, click, input, change, state: G };
}
