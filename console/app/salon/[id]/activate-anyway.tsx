'use client';

import { useActionState } from 'react';
import { activateAnywayAction, type ActionState } from '@/app/actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

/**
 * Switch the salon on before its setup is complete - super-admins only, with a
 * reason, and everything still missing listed first (0116).
 */
export function ActivateAnyway({
  salonId,
  missing,
  optional,
}: {
  salonId: string;
  /** Required steps not done: these are what the audit entry records as skipped. */
  missing: string[];
  /** Optional steps not done: listed so nothing is a surprise, but not "skipped". */
  optional: string[];
}) {
  const [state, save, saving] = useActionState(activateAnywayAction, empty);

  if (state.ok) return <div className="notice">{state.ok}</div>;
  return (
    <ActionForm action={save} resetOn={state} className="card" id={missing.length > 0 ? 'activate' : undefined}>
      <h2 style={{ marginTop: 0 }}>Activate anyway</h2>
      <p className="hint" style={{ marginTop: 0 }}>
        Switches the salon on now, before its setup is complete. Customers can join from today.
        {missing.length > 0 && <> Required steps still missing, recorded as skipped in the audit log:</>}
      </p>
      {missing.length > 0 && (
        <ul style={{ margin: '0 0 12px', paddingLeft: 18 }}>
          {missing.map((m) => (
            <li key={m}>{m}</li>
          ))}
        </ul>
      )}
      {optional.length > 0 && (
        <p className="hint">Optional, and can be done after it is live: {optional.join(', ')}.</p>
      )}
      <input type="hidden" name="salonId" value={salonId} />
      <label htmlFor="anyway-reason">Reason (required, audited)</label>
      <input id="anyway-reason" name="reason" required placeholder="Pilot salon - fee and contact this week" />
      {state.error && <div className="error">{state.error}</div>}
      <div className="actions">
        <button disabled={saving}>{saving ? 'Activating…' : 'Activate anyway'}</button>
      </div>
    </ActionForm>
  );
}
