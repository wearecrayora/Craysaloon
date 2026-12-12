'use client';

import { useActionState } from 'react';
import { retrySignupAction, type ActionState } from '@/app/actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

/** Retry the creation of a paid salon whose automatic creation failed (0123). */
export function RetryButton({ applicationId }: { applicationId: string }) {
  const [state, retry, retrying] = useActionState(retrySignupAction, empty);
  if (state.ok) return <div className="notice">{state.ok}</div>;
  return (
    <ActionForm action={retry} resetOn={state}>
      <input type="hidden" name="applicationId" value={applicationId} />
      <button type="submit" disabled={retrying}>
        {retrying ? 'Creating…' : 'Create the salon now'}
      </button>
      {state.error && <div className="error">{state.error}</div>}
    </ActionForm>
  );
}
