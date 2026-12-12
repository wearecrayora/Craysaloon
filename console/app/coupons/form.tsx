'use client';

import { useActionState, useState } from 'react';
import { couponCreateAction, type ActionState } from '@/app/actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

const KIND_HELP: Record<string, { label: string; unit: string; placeholder: string; hint: string }> = {
  percent: {
    label: 'Percent off',
    unit: '%',
    placeholder: '20',
    hint: 'Off the first payment, after the yearly discount. 100% still charges ₹1 to check the card.',
  },
  amount: {
    label: 'Rupees off',
    unit: '₹',
    placeholder: '1000',
    hint: 'Off the first payment. The owner never pays less than ₹1.',
  },
  trial: {
    label: 'Free trial',
    unit: 'days',
    placeholder: '14',
    hint: 'The owner pays ₹1 to check the card; the salon gets this many days, then the plan price is due. At most 90.',
  },
  bonus_days: {
    label: 'Extra days',
    unit: 'days',
    placeholder: '30',
    hint: 'Full price, plus this many days on the first period. At most 365.',
  },
};

/** A new coupon (0138). Super-admins only; the database checks again. */
export function CouponForm() {
  const [state, save, saving] = useActionState(couponCreateAction, empty);
  const [kind, setKind] = useState('percent');
  const [once, setOnce] = useState(false);
  const k = KIND_HELP[kind]!;

  return (
    <ActionForm action={save} className="card" key={state.ok ?? 'new'}>
      <div className="row">
        <div>
          <label htmlFor="c-code">Code</label>
          <input
            id="c-code"
            name="code"
            required
            placeholder="DIWALI25"
            autoComplete="off"
            style={{ textTransform: 'uppercase' }}
            maxLength={32}
          />
        </div>
        <div>
          <label htmlFor="c-kind">What it gives</label>
          <select id="c-kind" name="kind" value={kind} onChange={(e) => setKind(e.target.value)}>
            {Object.entries(KIND_HELP).map(([v, h]) => (
              <option key={v} value={v}>{h.label}</option>
            ))}
          </select>
        </div>
        <div>
          <label htmlFor="c-value">How much ({k.unit})</label>
          <input id="c-value" name="value" inputMode="decimal" required placeholder={k.placeholder} />
        </div>
      </div>
      <p className="hint">{k.hint}</p>

      <div className="row">
        <fieldset style={{ border: 0, padding: 0, margin: 0 }}>
          <legend>Plans (none ticked = all)</legend>
          {['starter', 'growth', 'pro'].map((p) => (
            <label key={p} style={{ display: 'inline-flex', gap: 6, marginRight: 14, fontWeight: 400 }}>
              <input type="checkbox" name="plans" value={p} /> {p[0]!.toUpperCase() + p.slice(1)}
            </label>
          ))}
        </fieldset>
        <fieldset style={{ border: 0, padding: 0, margin: 0 }}>
          <legend>Billing (none ticked = both)</legend>
          {['monthly', 'yearly'].map((c) => (
            <label key={c} style={{ display: 'inline-flex', gap: 6, marginRight: 14, fontWeight: 400 }}>
              <input type="checkbox" name="cycles" value={c} /> {c[0]!.toUpperCase() + c.slice(1)}
            </label>
          ))}
        </fieldset>
      </div>

      <div className="row">
        <div>
          <label htmlFor="c-from">Starts on (optional)</label>
          <input id="c-from" name="validFrom" type="date" />
        </div>
        <div>
          <label htmlFor="c-until">Ends on (optional, the whole day)</label>
          <input id="c-until" name="validUntil" type="date" />
        </div>
        <div>
          <label htmlFor="c-uses">Total uses (blank = unlimited)</label>
          <input
            id="c-uses"
            name="maxRedemptions"
            type="number"
            min={1}
            placeholder="100"
            disabled={once}
          />
          <label style={{ display: 'inline-flex', gap: 6, fontWeight: 400, marginTop: 6 }}>
            <input type="checkbox" name="once" checked={once} onChange={(e) => setOnce(e.target.checked)} />
            One-time code (a single use, ever)
          </label>
        </div>
      </div>

      <div className="row">
        <div>
          <label htmlFor="c-phone">Only for this owner&rsquo;s mobile (optional)</label>
          <input id="c-phone" name="phone" inputMode="tel" placeholder="98XXXXXXXX" autoComplete="off" />
        </div>
        <div style={{ flex: 2 }}>
          <label htmlFor="c-note">Note (for us; the owner never sees it)</label>
          <input id="c-note" name="note" maxLength={300} placeholder="Diwali campaign, Instagram" />
        </div>
      </div>
      <p className="hint">
        Every code is good once per salon owner, whatever its total. A mobile-number code works only
        for an owner signed in with that number; we keep only a hash of it and the last four digits.
      </p>

      {state.error && <div className="error">{state.error}</div>}
      {state.ok && <div className="success">{state.ok}</div>}
      <div className="actions">
        <button disabled={saving}>{saving ? 'Creating…' : 'Create coupon'}</button>
      </div>
    </ActionForm>
  );
}
