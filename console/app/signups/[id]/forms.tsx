'use client';

import { useActionState } from 'react';
import { sendSignupNoteAction, setLeadAction, type ActionState } from '@/app/actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

/** Crayora's own view of the lead: status and a private note (audited). */
export function LeadForm({ applicationId, status, note }: { applicationId: string; status: string; note: string }) {
  const [state, save, saving] = useActionState(setLeadAction, empty);
  return (
    <ActionForm action={save} resetOn={state} style={{ display: 'grid', gap: 10 }}>
      <input type="hidden" name="applicationId" value={applicationId} />
      <label htmlFor="lead-status">Status</label>
      <select id="lead-status" name="status" defaultValue={status}>
        <option value="open">Open</option>
        <option value="contacted">Contacted</option>
        <option value="not_interested">Not interested (stops reminder emails)</option>
      </select>
      <label htmlFor="lead-note">Private note</label>
      <textarea id="lead-note" name="note" rows={3} defaultValue={note} placeholder="Called on 6 Dec, will finish after Diwali" />
      <div>
        <button type="submit" disabled={saving}>{saving ? 'Saving…' : 'Save'}</button>
      </div>
      {state.ok && <div className="success">{state.ok}</div>}
      {state.error && <div className="error">{state.error}</div>}
    </ActionForm>
  );
}

/** A note the OWNER sees, on their dashboard and by email. */
export function NoteForm({ applicationId }: { applicationId: string }) {
  const [state, send, sending] = useActionState(sendSignupNoteAction, empty);
  if (state.ok) return <div className="notice">{state.ok}</div>;
  return (
    <ActionForm action={send} resetOn={state} style={{ display: 'grid', gap: 10 }}>
      <input type="hidden" name="applicationId" value={applicationId} />
      <label htmlFor="owner-note">Message to the owner</label>
      <textarea id="owner-note" name="note" rows={4} required minLength={5} maxLength={2000}
        placeholder="Your Razorpay keys are test keys. Please add your live keys from your dashboard so we can switch you on." />
      <div>
        <button type="submit" disabled={sending}>{sending ? 'Sending…' : 'Send to the owner'}</button>
      </div>
      {state.error && <div className="error">{state.error}</div>}
    </ActionForm>
  );
}
