// The salon's bank account (0131): where its Razorpay money settles.
//
// Used by the application form and the account dashboard. The full number is
// typed twice, sent once, and never shown again - the server answers with the
// last four digits only. The IFSC fills in the bank and branch as it is typed,
// from Razorpay's free IFSC directory (through our own server). Once saved,
// Crayora checks the account with a Re 1 deposit when that is set up, or by
// hand from a cancelled cheque.

import { api } from './session.js';

const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const IFSC = /^[A-Z]{4}0[A-Z0-9]{6}$/;
const ACCOUNT = /^[0-9]{9,18}$/;

const ERRORS = {
  bad_account: 'An account number is 9 to 18 digits. Check it against your passbook or cheque.',
  bad_ifsc: 'An IFSC is 11 characters, like SBIN0001234. It is printed on your cheque.',
  unknown_ifsc: 'No bank branch has this IFSC. Check it against your cheque.',
  bad_holder: 'Enter the account holder’s name, as the bank has it.',
  bad_type: 'Choose savings or current.',
  locked: 'Your salon is live, so the bank account can only be changed by our team. Write to us and we will help.',
  not_found: 'Your session has ended. Please log in again.',
};

const STATUS = {
  verified: ['ok', '✓ Verified'],
  pending: ['wait', 'Checking with your bank…'],
  failed: ['bad', 'Could not verify'],
  unverified: ['wait', 'Saved. We will verify it'],
};

/**
 * @param {{ session: () => ({ application_id: string, token: string }) | null, onChange?: () => void }} opts
 */
export function createBank({ session, onChange = () => {} }) {
  const st = {
    bank: null,        // as the server describes it: last4, ifsc, status, ...
    loaded: false,
    editing: false,
    form: { holder: '', account: '', account2: '', ifsc: '', type: 'current' },
    branch: null,      // { bank, branch, city } from the IFSC lookup
    ifscNote: '',
    error: '',
    busy: false,
    poll: null,
  };

  async function load() {
    const s = session();
    if (!s) return;
    const r = await api('bank_status', s);
    st.loaded = true;
    if (r.ok) {
      st.bank = r.body.bank || null;
      st.editing = !st.bank;
      if (st.bank?.status === 'pending') schedulePoll();
    }
    onChange();
  }

  function schedulePoll() {
    clearTimeout(st.poll);
    st.poll = setTimeout(load, 8000);
  }

  async function lookup(code) {
    st.branch = null;
    st.ifscNote = '';
    const s = session();
    if (!s || !IFSC.test(code)) return;
    st.ifscNote = 'Looking up the branch…';
    onChange();
    const r = await api('ifsc', { ...s, ifsc: code });
    if (st.form.ifsc !== code) return; // typed on
    if (r.ok) {
      st.branch = { bank: r.body.bank, branch: r.body.branch, city: r.body.city };
      st.ifscNote = '';
    } else {
      st.ifscNote = r.body?.error === 'unknown_ifsc' ? ERRORS.unknown_ifsc : 'We could not look this up right now. You can still save it.';
    }
    onChange();
  }

  async function save() {
    const f = st.form;
    const account = f.account.replace(/\s+/g, '');
    st.error = '';
    if (f.holder.trim().length < 2) st.error = ERRORS.bad_holder;
    else if (!ACCOUNT.test(account)) st.error = ERRORS.bad_account;
    else if (account !== f.account2.replace(/\s+/g, '')) st.error = 'The two account numbers do not match. Type it again in the second box.';
    else if (!IFSC.test(f.ifsc)) st.error = ERRORS.bad_ifsc;
    if (st.error) { onChange(); return; }
    st.busy = true;
    onChange();
    const r = await api('bank_save', {
      ...session(),
      holder_name: f.holder.trim(),
      account_number: account,
      ifsc: f.ifsc,
      account_type: f.type,
      bank_name: st.branch?.bank || '',
      branch: st.branch ? [st.branch.branch, st.branch.city].filter(Boolean).join(', ') : '',
    });
    st.busy = false;
    if (r.ok) {
      st.bank = r.body.bank;
      st.editing = false;
      st.form = { holder: '', account: '', account2: '', ifsc: '', type: 'current' };
      st.branch = null;
      if (st.bank?.status === 'pending') schedulePoll();
    } else {
      st.error = ERRORS[r.body?.error] || 'We could not save this just now. Please try again.';
    }
    onChange();
  }

  function view({ locked = false } = {}) {
    const b = st.bank;
    if (!st.loaded) return '<p class="hint"><span class="spin"></span> Loading…</p>';
    const card = b
      ? `<div class="bank-card">
          <div class="bank-top">
            <div><b>${esc(b.bank_name || 'Bank account')}</b><small>${esc(b.branch || b.ifsc)}</small></div>
            <span class="bank-flag ${STATUS[b.status]?.[0] || 'wait'}">${STATUS[b.status]?.[1] || esc(b.status)}</span>
          </div>
          <div class="bank-num num">•••• •••• ${esc(b.last4)}</div>
          <div class="bank-meta">${esc(b.holder_name)} · ${b.account_type === 'savings' ? 'Savings' : 'Current'} · ${esc(b.ifsc)}</div>
          ${b.status === 'verified' && b.registered_name ? `<p class="hint" style="margin:10px 0 0">The bank has it under <b>${esc(b.registered_name)}</b>.</p>` : ''}
          ${b.status === 'failed' ? `<p class="err" style="margin:10px 0 0">${esc(b.failure_reason || 'The bank did not confirm this account.')} Check the number and IFSC, or send us a photo of a cancelled cheque.</p>` : ''}
          ${b.status === 'unverified' ? `<p class="hint" style="margin:10px 0 0">${esc(b.failure_reason ? `${b.failure_reason}.` : 'We will verify it before your salon goes live.')} A photo of a cancelled cheque on WhatsApp makes it quicker.</p>` : ''}
          ${!locked && !st.editing ? '<button class="linkbtn" type="button" data-bank-edit>Change account</button>' : ''}
        </div>`
      : '';
    if (!st.editing || locked) return card || (locked ? '<p class="hint">No bank account on file. Write to us to add one.</p>' : '');
    const f = st.form;
    const br = st.branch;
    return `${card}
      <div class="fields bank-form">
        <div class="f full"><label for="bk-holder">Account holder name <span class="star">*</span></label>
          <input type="text" id="bk-holder" data-bank="holder" value="${esc(f.holder)}" autocomplete="off" placeholder="As printed on your cheque or passbook"></div>
        <div class="f"><label for="bk-acc">Account number <span class="star">*</span></label>
          <input type="text" id="bk-acc" data-bank="account" value="${esc(f.account)}" inputmode="numeric" autocomplete="off" maxlength="22"></div>
        <div class="f"><label for="bk-acc2">Type it again <span class="star">*</span></label>
          <input type="text" id="bk-acc2" data-bank="account2" value="${esc(f.account2)}" inputmode="numeric" autocomplete="off" maxlength="22"></div>
        <div class="f"><label for="bk-ifsc">IFSC <span class="star">*</span></label>
          <input type="text" id="bk-ifsc" data-bank="ifsc" value="${esc(f.ifsc)}" maxlength="11" autocomplete="off" style="text-transform:uppercase" placeholder="SBIN0001234">
          <div class="hint">${br ? `<span class="ok-line">✓ ${esc(br.bank)}, ${esc([br.branch, br.city].filter(Boolean).join(', '))}</span>` : esc(st.ifscNote || 'Printed on your cheque. We fill in the bank and branch.')}</div></div>
        <div class="f"><span class="lbl">Account type <span class="star">*</span></span>
          <div class="seg" role="radiogroup">
            ${[['current', 'Current'], ['savings', 'Savings']].map(([v, l]) =>
              `<label><input type="radio" name="bk-type" value="${v}" data-bank-type ${f.type === v ? 'checked' : ''}><span>${l}</span></label>`).join('')}
          </div></div>
      </div>
      ${st.error ? `<div class="alert err" role="alert">${esc(st.error)}</div>` : ''}
      <div style="display:flex;gap:12px;flex-wrap:wrap;margin-top:14px">
        <button class="btn" type="button" data-bank-save ${st.busy ? 'disabled' : ''}>${st.busy ? '<span class="spin"></span> Saving' : 'Save bank account'}</button>
        ${b ? '<button class="btn ghost small" type="button" data-bank-cancel>Cancel</button>' : ''}
      </div>
      <p class="hint" style="margin-top:12px">🔒 Stored encrypted. We show only the last 4 digits, and we never take money from this account.</p>`;
  }

  return {
    load,
    view,
    get bank() { return st.bank; },
    get loaded() { return st.loaded; },
    /** Returns true if the click was ours. */
    click(t) {
      if ('bankSave' in t.dataset) { save(); return true; }
      if ('bankEdit' in t.dataset) { st.editing = true; onChange(); return true; }
      if ('bankCancel' in t.dataset) { st.editing = false; st.error = ''; onChange(); return true; }
      return false;
    },
    input(t) {
      const k = t.dataset.bank;
      if (!k) return false;
      let v = t.value;
      if (k === 'account' || k === 'account2') { v = v.replace(/[^0-9 ]/g, ''); t.value = v; }
      if (k === 'ifsc') {
        v = v.toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 11);
        t.value = v;
        if (v.length === 11) lookup(v);
        else if (st.branch || st.ifscNote) { st.branch = null; st.ifscNote = ''; }
      }
      st.form[k] = v;
      return true;
    },
    change(t) {
      if ('bankType' in t.dataset) { st.form.type = t.value; return true; }
      return false;
    },
  };
}
