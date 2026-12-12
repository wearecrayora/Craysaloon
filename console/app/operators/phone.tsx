'use client';

import { useActionState } from 'react';
import { setOperatorPhoneAction, type ActionState } from '@/app/actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

/**
 * Your own mobile (0124). The website has one login page for salon owners and
 * for Crayora: after the OTP, this number is sent here. It signs you in to
 * nothing - this console still asks for Access, your password and your
 * authenticator.
 */
export function OperatorPhoneForm({ hasPhone }: { hasPhone: boolean }) {
  const [state, save, saving] = useActionState(setOperatorPhoneAction, empty);
  return (
    <ActionForm action={save} resetOn={state} style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
      <label htmlFor="op-phone" className="sr-only">Your mobile number</label>
      <input id="op-phone" name="phone" inputMode="numeric" maxLength={14}
        placeholder={hasPhone ? 'Set - type a new one, or leave empty to remove' : '98765 43210'} style={{ maxWidth: 300 }} />
      <button type="submit" disabled={saving}>{saving ? 'Saving…' : 'Save'}</button>
      {state.ok && <span className="success">{state.ok}</span>}
      {state.error && <div className="error">{state.error}</div>}
    </ActionForm>
  );
}
