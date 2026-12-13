'use client';

import { useActionState } from 'react';
import { activateAction, type ActionState } from '@/app/actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

/**
 * The ordinary switch-on, on the setup page itself once every required step is
 * done - the same action as the salon list's "Activate this salon" (the
 * checklist's link used to open Billing, which has no such button).
 */
export function ActivateNow({ salonId }: { salonId: string }) {
  const [state, activate, activating] = useActionState(activateAction, empty);

  if (state.ok) return <div className="notice success">{state.ok}</div>;
  return (
    <ActionForm action={activate} resetOn={state} className="card" id="activate">
      <h2 style={{ marginTop: 0 }}>Activate the salon</h2>
      <p className="hint" style={{ marginTop: 0 }}>
        Every required step is done. Activation is a deliberate act: customers can join from the
        moment it is switched on, and the owner gets the go-live email.
      </p>
      <input type="hidden" name="salonId" value={salonId} />
      <label htmlFor="activate-reason">Reason (optional, recorded in the audit log)</label>
      <input id="activate-reason" name="reason" placeholder="Razorpay account connected and tested" />
      {state.error && <div className="error">{state.error}</div>}
      <div className="actions">
        <button disabled={activating}>{activating ? 'Activating…' : 'Activate this salon'}</button>
      </div>
    </ActionForm>
  );
}
