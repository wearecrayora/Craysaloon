'use client';

import { useActionState } from 'react';
import { platformSettingsAction, type ClientState } from '@/app/client-actions';
import { ActionForm } from '@/app/action-form';

const FIELDS: { key: string; label: string; hint?: string; area?: boolean }[] = [
  { key: 'crayora_legal_name', label: 'Legal name' },
  { key: 'crayora_address', label: 'Registered address', area: true },
  { key: 'crayora_state', label: 'State', hint: 'Odisha' },
  { key: 'crayora_state_code', label: 'GST state code', hint: 'Two digits, e.g. 21 for Odisha' },
  { key: 'crayora_gstin', label: 'GSTIN', hint: 'Leave empty if not registered' },
  { key: 'crayora_pan', label: 'PAN' },
  { key: 'crayora_email', label: 'Billing email' },
  { key: 'crayora_phone', label: 'Billing phone' },
  { key: 'crayora_gst_rate_bp', label: 'GST rate (basis points)', hint: '1800 = 18%' },
  { key: 'crayora_sac', label: 'SAC code', hint: '998314 (IT design and development) or as your CA advises' },
];

export function SettingsForm({ settings, canEdit }: { settings: Record<string, string | null>; canEdit: boolean }) {
  const [s, act, busy] = useActionState(platformSettingsAction, {} as ClientState);
  return (
    <ActionForm action={act} resetOn={s} className="card">
      <fieldset disabled={!canEdit} style={{ border: 0, padding: 0, margin: 0 }}>
        <div className="row">
          {FIELDS.map((f) => (
            <div key={f.key} style={f.area ? { gridColumn: '1 / -1' } : undefined}>
              <label htmlFor={f.key}>{f.label}</label>
              {f.area ? (
                <textarea id={f.key} name={f.key} rows={3} defaultValue={settings[f.key] ?? ''} />
              ) : (
                <input id={f.key} name={f.key} defaultValue={settings[f.key] ?? ''} placeholder={f.hint} />
              )}
            </div>
          ))}
        </div>
        <div className="actions">
          <button disabled={busy}>{busy ? 'Saving…' : 'Save'}</button>
        </div>
      </fieldset>
      {!canEdit && <p className="hint">Only a super admin can change these.</p>}
      {s.error && <div className="error">{s.error}</div>}
      {s.ok && <div className="success">{s.ok}</div>}
    </ActionForm>
  );
}
