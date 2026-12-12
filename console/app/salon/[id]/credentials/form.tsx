'use client';

import { useActionState, useRef } from 'react';
import type { IntegrationRow } from '@/server/admin-db';
import { setSecretAction, type ActionState } from '@/app/actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

const STATUS: Record<IntegrationRow['status'], { pill: string; note: string }> = {
  missing: { pill: 'Not set', note: 'Nothing saved yet.' },
  untested: { pill: 'Saved, not checked', note: 'Saved, but not checked with the provider. Save it again to check it.' },
  ok: { pill: 'Working', note: 'Checked with the provider when it was saved.' },
  failing: { pill: 'Not working', note: 'The provider refused it. Payments or messages on this channel are stopped until it is replaced.' },
};

export function CredentialForm({
  salonId,
  row,
  label,
  blurb,
}: {
  salonId: string;
  row: IntegrationRow;
  label: string;
  blurb: string;
}) {
  const [state, save, saving] = useActionState(setSecretAction, empty);
  const secretRef = useRef<HTMLInputElement>(null);

  return (
    <ActionForm
      resetOn={state}
      action={(fd) => {
        save(fd);
        // Clear the field the moment it is submitted. Leaving a credential
        // sitting in a DOM node after it has been stored is a screen-share or
        // a devtools tab away from being read, and there is no reason to keep
        // it: the value can never be shown again anyway.
        if (secretRef.current) secretRef.current.value = '';
      }}
      className="card"
    >
      <input type="hidden" name="salonId" value={salonId} />
      <input type="hidden" name="provider" value={row.provider} />

      <div style={{ display: 'flex', alignItems: 'baseline', gap: 10 }}>
        <h2 style={{ margin: 0 }}>{label}</h2>
        <span className={`pill ${row.status === 'ok' ? 'active' : row.status === 'failing' ? 'suspended' : 'setup'}`}>
          {STATUS[row.status].pill}
        </span>
        {row.has_secret && row.last4 && (
          <span style={{ color: 'var(--ink-soft)', fontSize: 13, fontFamily: 'ui-monospace, monospace' }}>
            ••••{row.last4}
          </span>
        )}
        {row.last_tested_at && (
          <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>
            checked {new Date(row.last_tested_at).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' })}
          </span>
        )}
      </div>
      <p className="hint" style={{ margin: '6px 0 0' }}>{blurb}</p>
      <p className="hint" style={{ margin: '2px 0 12px' }}>{STATUS[row.status].note}</p>

      {row.provider === 'message_central' && (
        <p className="hint" style={{ marginTop: 0 }}>
          Both values are in the salon&rsquo;s Message Central dashboard. They are checked when you
          save, without sending an SMS.
        </p>
      )}
      {row.provider === 'razorpay' && (
        <p className="hint" style={{ marginTop: 0 }}>
          In the salon&rsquo;s Razorpay dashboard: Account &amp; Settings, then API Keys. Use live
          keys (rzp_live_) for a salon that is going live. They are checked with Razorpay when you
          save.
        </p>
      )}

      {state.error && <div className="error">{state.error}</div>}
      {state.ok && <div className="success">{state.ok}</div>}

      <div className="row">
        <div>
          <label htmlFor={`secret-${row.provider}`}>
            {row.provider === 'message_central'
              ? row.has_secret
                ? 'Replace the auth token'
                : 'Auth token'
              : row.provider === 'razorpay'
                ? row.has_secret
                  ? 'Replace the key secret'
                  : 'Key secret'
                : row.has_secret
                  ? 'Replace the secret'
                  : 'Secret'}
          </label>
          <input
            id={`secret-${row.provider}`}
            name="secret"
            ref={secretRef}
            type="password"
            autoComplete="off"
            spellCheck={false}
            placeholder={
              row.provider === 'message_central'
                ? 'The long value starting eyJ…'
                : row.has_secret
                  ? 'Paste a new value to replace it'
                  : 'Paste it here'
            }
          />
        </div>
        <div>
          <label htmlFor={`pk-${row.provider}`}>
            {row.provider === 'razorpay'
              ? 'Key ID'
              : row.provider === 'message_central'
                ? 'Customer ID'
                : 'Account ID'}
          </label>
          <input
            id={`pk-${row.provider}`}
            name="publicKeyId"
            defaultValue={row.public_key_id ?? ''}
            autoComplete="off"
            placeholder={
              row.provider === 'message_central'
                ? 'C-…'
                : row.provider === 'razorpay'
                  ? 'rzp_live_…'
                  : 'Not secret'
            }
            required={row.provider === 'message_central'}
          />
        </div>
      </div>

      {row.provider === 'razorpay' && (
        <>
          <label htmlFor={`webhook-${row.provider}`}>
            {row.has_secret ? 'Replace the webhook secret' : 'Webhook secret'}
          </label>
          <input
            id={`webhook-${row.provider}`}
            name="webhookSecret"
            type="password"
            autoComplete="off"
            spellCheck={false}
            placeholder="Any long random text; use the same in Razorpay"
            required
          />
          <p className="hint" style={{ margin: '4px 0 0' }}>
            You choose this one. Enter the same text on the salon&rsquo;s webhook in Razorpay (see
            below). Without it, payment notifications cannot be trusted, so wallets would never be
            topped up.
          </p>
        </>
      )}

      {(row.provider === 'whatsapp' || row.provider === 'rcs') && (
        <>
          <label htmlFor={`sender-${row.provider}`}>Sender</label>
          <input
            id={`sender-${row.provider}`}
            name="senderId"
            defaultValue={row.sender_id ?? ''}
            autoComplete="off"
            placeholder="Sender / agent id"
          />
        </>
      )}

      <div className="actions">
        <button disabled={saving}>
          {saving ? 'Checking and saving…' : row.has_secret ? 'Replace' : 'Save'}
        </button>
        {row.has_secret && (
          <span style={{ fontSize: 13, color: 'var(--ink-soft)' }}>
            Saving a new one replaces the old one.
          </span>
        )}
      </div>
    </ActionForm>
  );
}
