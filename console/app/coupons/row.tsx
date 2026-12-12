'use client';

import { useActionState, useState } from 'react';
import { couponActiveAction, type ActionState } from '@/app/actions';
import type { Coupon } from '@/server/admin-db';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

/** Switch a coupon off (or back on), with an optional reason (0138). */
export function CouponSwitch({ coupon }: { coupon: Coupon }) {
  const [open, setOpen] = useState(false);
  const [state, save, saving] = useActionState(couponActiveAction, empty);

  if (state.ok) return <span className="pill">{state.ok}</span>;
  if (!open) {
    return (
      <button type="button" className="secondary" onClick={() => setOpen(true)}>
        {coupon.active ? 'Switch off' : 'Switch on'}
      </button>
    );
  }
  return (
    <ActionForm action={save} resetOn={state} style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
      <input type="hidden" name="couponId" value={coupon.id} />
      <input type="hidden" name="active" value={coupon.active ? 'false' : 'true'} />
      <label htmlFor={`cp-${coupon.id}`} className="sr-only">Why</label>
      <input id={`cp-${coupon.id}`} name="reason" placeholder="Why (audited)" style={{ maxWidth: 200 }} />
      <button type="submit" disabled={saving}>
        {saving ? 'Saving…' : coupon.active ? 'Switch off now' : 'Switch on'}
      </button>
      <button type="button" className="secondary" onClick={() => setOpen(false)}>Cancel</button>
      {state.error && <div className="error">{state.error}</div>}
    </ActionForm>
  );
}
