'use client';

import { useActionState } from 'react';
import {
  bankCheckAction,
  bankManualAction,
  bankPennyDropAction,
  bankSaveAction,
  cancelLinkAction,
  clientNoteAction,
  closeFollowUpAction,
  createLinkAction,
  loginEmailAction,
  revealBankAction,
  syncLinkAction,
  taxIdsAction,
  type ClientState,
} from '@/app/client-actions';
import { WaButton } from '@/app/wa';
import type { WaFacts } from '@/lib/whatsapp';
import { ActionForm } from '@/app/action-form';

const empty: ClientState = {};

function Result({ s }: { s: ClientState }) {
  if (s.error) return <div className="error">{s.error}</div>;
  if (s.ok) return <div className="notice">{s.ok}</div>;
  return null;
}

export function NoteForm({ salonId }: { salonId: string }) {
  const [s, act, busy] = useActionState(clientNoteAction, empty);
  return (
    <ActionForm action={act} resetOn={s} className="card">
      <input type="hidden" name="salonId" value={salonId} />
      <div className="row">
        <div>
          <label htmlFor="n-kind">What was it</label>
          <select id="n-kind" name="kind" defaultValue="call">
            <option value="call">Phone call</option>
            <option value="whatsapp">WhatsApp</option>
            <option value="email">Email</option>
            <option value="meeting">Meeting / visit</option>
            <option value="payment_followup">Payment follow-up</option>
            <option value="note">Note</option>
          </select>
        </div>
        <div>
          <label htmlFor="n-follow">Remind me on (optional)</label>
          <input id="n-follow" name="followUpOn" type="date" />
        </div>
      </div>
      <label htmlFor="n-body">What happened, what was promised</label>
      <textarea id="n-body" name="body" rows={3} placeholder="Spoke to the owner. Will pay on Friday by UPI." />
      <div className="actions">
        <button disabled={busy}>{busy ? 'Saving…' : 'Save'}</button>
      </div>
      <Result s={s} />
    </ActionForm>
  );
}

export function DoneButton({ salonId, noteId }: { salonId: string; noteId: string }) {
  const [s, act, busy] = useActionState(closeFollowUpAction, empty);
  return (
    <ActionForm action={act} resetOn={s} style={{ display: 'inline' }}>
      <input type="hidden" name="salonId" value={salonId} />
      <input type="hidden" name="noteId" value={noteId} />
      <button className="secondary" disabled={busy} style={{ padding: '4px 10px' }}>
        {s.ok ? 'Done' : 'Mark done'}
      </button>
    </ActionForm>
  );
}

export function LinkForm({ salonId, amountPaise, months, facts, phone }: { salonId: string; amountPaise: number; months: number; facts: WaFacts; phone: string | null }) {
  const [s, act, busy] = useActionState(createLinkAction, empty);
  return (
    <ActionForm action={act} resetOn={s} className="card">
      <input type="hidden" name="salonId" value={salonId} />
      <p className="hint" style={{ marginTop: 0 }}>
        A Razorpay link on Crayora&rsquo;s account. The owner gets it by email at once; send it on WhatsApp too. When it
        is paid, the period extends by itself and the invoice is emailed - nothing to record by hand.
      </p>
      <div className="row">
        <div>
          <label htmlFor="l-amount">Amount (₹)</label>
          <input id="l-amount" name="amount" inputMode="decimal" defaultValue={amountPaise ? String(amountPaise / 100) : ''} />
        </div>
        <div>
          <label htmlFor="l-months">Months it covers</label>
          <input id="l-months" name="months" type="number" min={1} max={24} defaultValue={months} />
        </div>
        <div>
          <label htmlFor="l-days">Link works for (days)</label>
          <input id="l-days" name="expireDays" type="number" min={1} max={30} defaultValue={7} />
        </div>
        <div>
          <label htmlFor="l-desc">Description (optional)</label>
          <input id="l-desc" name="description" placeholder="January renewal" />
        </div>
      </div>
      <div className="actions">
        <button disabled={busy}>{busy ? 'Creating…' : 'Create payment link'}</button>
      </div>
      <Result s={s} />
      {s.url && (
        <div className="actions">
          <code>{s.url}</code>
          <WaButton salonId={salonId} phone={phone} template="payment_link" facts={{ ...facts, payUrl: s.url }} label="Send on WhatsApp" />
        </div>
      )}
    </ActionForm>
  );
}

export function LinkButtons({ linkId, open }: { linkId: string; open: boolean }) {
  const [sync, doSync, syncing] = useActionState(syncLinkAction, empty);
  const [cancel, doCancel, cancelling] = useActionState(cancelLinkAction, empty);
  return (
    <span style={{ display: 'inline-flex', gap: 6, flexWrap: 'wrap', alignItems: 'center' }}>
      <ActionForm action={doSync} resetOn={sync}>
        <input type="hidden" name="linkId" value={linkId} />
        <button className="secondary" disabled={syncing} style={{ padding: '4px 10px' }}>
          {syncing ? 'Checking…' : 'Check with Razorpay'}
        </button>
      </ActionForm>
      {open && (
        <ActionForm action={doCancel} resetOn={cancel}>
          <input type="hidden" name="linkId" value={linkId} />
          <button className="secondary" disabled={cancelling} style={{ padding: '4px 10px' }}>
            Cancel
          </button>
        </ActionForm>
      )}
      {(sync.ok || sync.error) && <small className={sync.error ? 'error' : 'hint'}>{sync.error ?? sync.ok}</small>}
      {(cancel.ok || cancel.error) && <small className={cancel.error ? 'error' : 'hint'}>{cancel.error ?? cancel.ok}</small>}
    </span>
  );
}

export function BankForms({
  salonId,
  hasBank,
  status,
  isSuper,
}: {
  salonId: string;
  hasBank: boolean;
  status: string | null;
  isSuper: boolean;
}) {
  const [save, doSave, saving] = useActionState(bankSaveAction, empty);
  const [drop, doDrop, dropping] = useActionState(bankPennyDropAction, empty);
  const [check, doCheck, checking] = useActionState(bankCheckAction, empty);
  const [manual, doManual, marking] = useActionState(bankManualAction, empty);
  const [reveal, doReveal, revealing] = useActionState(revealBankAction, empty);

  return (
    <>
      {hasBank && status !== 'verified' && (
        <div className="card">
          <div className="actions" style={{ marginTop: 0 }}>
            <ActionForm action={doDrop} resetOn={drop}>
              <input type="hidden" name="salonId" value={salonId} />
              <button disabled={dropping || status === 'pending'}>{dropping ? 'Sending Re 1…' : 'Verify with Razorpay (Re 1)'}</button>
            </ActionForm>
            {status === 'pending' && (
              <ActionForm action={doCheck} resetOn={check}>
                <input type="hidden" name="salonId" value={salonId} />
                <button className="secondary" disabled={checking}>{checking ? 'Asking…' : 'Check result'}</button>
              </ActionForm>
            )}
          </div>
          <Result s={drop} />
          <Result s={check} />
          <ActionForm action={doManual} resetOn={manual}>
            <input type="hidden" name="salonId" value={salonId} />
            <label htmlFor="b-how">Or verify by hand - how did you check it?</label>
            <input id="b-how" name="how" placeholder="Cancelled cheque photo on WhatsApp, name and number match" />
            <div className="actions">
              <button className="secondary" disabled={marking}>Mark verified</button>
            </div>
            <Result s={manual} />
          </ActionForm>
        </div>
      )}

      {hasBank && isSuper && (
        <ActionForm action={doReveal} resetOn={reveal} className="card">
          <input type="hidden" name="salonId" value={salonId} />
          <label htmlFor="b-why">See the full account number (super admin; recorded with your reason)</label>
          <input id="b-why" name="reason" placeholder="Owner asked us to confirm it on a call" />
          <div className="actions">
            <button className="secondary" disabled={revealing}>Show once</button>
            {reveal.revealed && <code style={{ fontSize: 16, letterSpacing: 1 }}>{reveal.revealed}</code>}
          </div>
          <Result s={{ error: reveal.error }} />
        </ActionForm>
      )}

      <details className="card">
        <summary style={{ cursor: 'pointer', fontWeight: 600 }}>{hasBank ? 'Change the bank account' : 'Add the bank account'}</summary>
        <ActionForm action={doSave} resetOn={save}>
          <input type="hidden" name="salonId" value={salonId} />
          <div className="row">
            <div>
              <label htmlFor="b-holder">Account holder (as the bank has it)</label>
              <input id="b-holder" name="holder" autoComplete="off" />
            </div>
            <div>
              <label htmlFor="b-acc">Account number</label>
              <input id="b-acc" name="account" inputMode="numeric" autoComplete="off" />
            </div>
            <div>
              <label htmlFor="b-ifsc">IFSC</label>
              <input id="b-ifsc" name="ifsc" style={{ textTransform: 'uppercase' }} autoComplete="off" />
            </div>
            <div>
              <label htmlFor="b-type">Type</label>
              <select id="b-type" name="type" defaultValue="current">
                <option value="current">Current</option>
                <option value="savings">Savings</option>
              </select>
            </div>
            <div>
              <label htmlFor="b-bank">Bank (optional)</label>
              <input id="b-bank" name="bankName" />
            </div>
            <div>
              <label htmlFor="b-branch">Branch (optional)</label>
              <input id="b-branch" name="branch" />
            </div>
          </div>
          <label htmlFor="b-reason">Where these details came from</label>
          <input id="b-reason" name="reason" placeholder="Cancelled cheque sent on WhatsApp" />
          <div className="actions">
            <button disabled={saving}>{saving ? 'Saving…' : 'Save'}</button>
          </div>
          <Result s={save} />
        </ActionForm>
      </details>
    </>
  );
}

export function TaxIdsForm({ salonId, pan, tan, udyam }: { salonId: string; pan: string | null; tan: string | null; udyam: string | null }) {
  const [s, act, busy] = useActionState(taxIdsAction, empty);
  return (
    <ActionForm action={act} resetOn={s}>
      <input type="hidden" name="salonId" value={salonId} />
      <div className="row">
        <div>
          <label htmlFor="t-pan">PAN</label>
          <input id="t-pan" name="pan" defaultValue={pan ?? ''} placeholder="ABCDE1234F" style={{ textTransform: 'uppercase' }} />
        </div>
        <div>
          <label htmlFor="t-tan">TAN</label>
          <input id="t-tan" name="tan" defaultValue={tan ?? ''} placeholder="ABCD12345E" style={{ textTransform: 'uppercase' }} />
        </div>
        <div>
          <label htmlFor="t-udyam">Udyam (MSME)</label>
          <input id="t-udyam" name="udyam" defaultValue={udyam ?? ''} placeholder="UDYAM-OD-00-0000000" style={{ textTransform: 'uppercase' }} />
        </div>
      </div>
      <div className="actions">
        <button className="secondary" disabled={busy}>Save tax IDs</button>
      </div>
      <Result s={s} />
    </ActionForm>
  );
}

export function LoginEmail({ salonId, userId, email }: { salonId: string; userId: string; email: string | null }) {
  const [s, act, busy] = useActionState(loginEmailAction, empty);
  return (
    <ActionForm action={act} resetOn={s} style={{ display: 'flex', gap: 6, alignItems: 'center', flexWrap: 'wrap' }}>
      <input type="hidden" name="salonId" value={salonId} />
      <input type="hidden" name="userId" value={userId} />
      <input name="email" type="email" defaultValue={email ?? ''} placeholder="email for alerts" aria-label="Login email" style={{ minWidth: 180 }} />
      <button className="secondary" disabled={busy} style={{ padding: '6px 10px' }}>Save</button>
      {(s.ok || s.error) && <small className={s.error ? 'error' : 'hint'}>{s.error ?? s.ok}</small>}
    </ActionForm>
  );
}
