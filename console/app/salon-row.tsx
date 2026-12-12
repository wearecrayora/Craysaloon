'use client';

import { useActionState, useState } from 'react';
import Link from 'next/link';
import type { SalonRow as Row } from '@/server/admin-db';
import {
  activateAction,
  suspendAction,
  reactivateAction,
  type ActionState,
} from './actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

export function SalonRow({ salon, priceLabel }: { salon: Row; priceLabel: string }) {
  const [open, setOpen] = useState(false);
  const [activateState, activate, activating] = useActionState(activateAction, empty);
  const [suspendState, suspend, suspending] = useActionState(suspendAction, empty);
  const [reactivateState, reactivate, reactivating] = useActionState(reactivateAction, empty);

  const state = activateState.error ? activateState : suspendState;

  return (
    <>
      <tr>
        <td>
          <Link href={`/salon/${salon.id}`}>
            <strong>{salon.display_name}</strong>
          </Link>
          <br />
          <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>{salon.legal_name}</span>
        </td>
        <td className="code">{salon.join_code}</td>
        <td>
          <span className={`pill ${salon.status}`}>{salon.status}</span>
        </td>
        <td>
          {salon.plan ? <span style={{ textTransform: 'capitalize' }}>{salon.plan}</span> : '-'}
          {salon.monthly_price_paise && Number(salon.monthly_price_paise) > 0 && <> · {priceLabel}/mo</>}
          <br />
          <span
            style={{
              color: salon.first_paid ? 'var(--ok)' : 'var(--danger)',
              fontSize: 12,
              fontWeight: 600,
            }}
          >
            {salon.first_paid ? 'First month paid' : 'No payment yet'}
          </span>
          {salon.self_signup && (
            <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}> · from the website</span>
          )}
        </td>
        <td>
          {salon.integrations_ok}/{salon.integrations_total} tested
          <br />
          <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>
            {salon.otp_sends_7d} OTP{salon.otp_sends_7d === 1 ? '' : 's'} this week
          </span>
        </td>
        <td style={{ textAlign: 'right', whiteSpace: 'nowrap' }}>
          <Link href={`/salon/${salon.id}`} style={{ fontSize: 13, marginRight: 10, fontWeight: 600 }}>
            Set up
          </Link>
          <Link href={`/salon/${salon.id}/branding`} style={{ fontSize: 13, marginRight: 10 }}>
            Branding
          </Link>
          <Link href={`/salon/${salon.id}/catalogue`} style={{ fontSize: 13, marginRight: 10 }}>
            Catalogue
          </Link>
          <Link href={`/salon/${salon.id}/credentials`} style={{ fontSize: 13, marginRight: 10 }}>
            Credentials
          </Link>
          <Link href={`/salon/${salon.id}/privacy`} style={{ fontSize: 13, marginRight: 10 }}>
            Privacy contact
          </Link>
          <Link href={`/salon/${salon.id}/qr`} style={{ fontSize: 13, marginRight: 10 }}>
            QR pack
          </Link>
          <Link href={`/salon/${salon.id}/billing`} style={{ fontSize: 13, marginRight: 10 }}>
            Billing
          </Link>
          <Link href={`/salon/${salon.id}/support`} style={{ fontSize: 13, marginRight: 10 }}>
            Support
          </Link>
          <button type="button" className="secondary" onClick={() => setOpen((v) => !v)}>
            {open ? 'Close' : 'Manage'}
          </button>
        </td>
      </tr>

      {open && (
        <tr>
          <td colSpan={6} style={{ background: 'var(--bg-soft)' }}>
            {state.error && <div className="error">{state.error}</div>}
            {(activateState.ok || suspendState.ok) && (
              <div className="notice">{activateState.ok ?? suspendState.ok}</div>
            )}

            {salon.status === 'setup' ? (
              <ActionForm action={activate} resetOn={activateState}>
                <input type="hidden" name="salonId" value={salon.id} />
                <p className="hint" style={{ margin: '4px 0 8px' }}>
                  Activation is a deliberate act. Nothing else can do it: no payment, no timer.
                  {!salon.first_paid && (
                    <>
                      {' '}
                      <strong>No subscription payment is recorded.</strong> Activation is refused
                      until the first month is recorded on the{' '}
                      <Link href={`/salon/${salon.id}/billing`}>Billing</Link> page. Even a
                      coupon trial is a payment (at least Re 1).
                    </>
                  )}
                </p>
                <p className="hint" style={{ margin: '0 0 8px' }}>
                  Setup not finished?{' '}
                  <Link href={`/salon/${salon.id}`}>A super-admin can activate it anyway →</Link>
                </p>
                <label htmlFor={`r-${salon.id}`}>Reason (optional, recorded in the audit log)</label>
                <input id={`r-${salon.id}`} name="reason" placeholder="Razorpay account connected and tested" />
                <div className="actions">
                  <button disabled={activating}>
                    {activating ? 'Activating…' : 'Activate this salon'}
                  </button>
                </div>
              </ActionForm>
            ) : (
              <ActionForm action={suspend} resetOn={suspendState}>
                <input type="hidden" name="salonId" value={salon.id} />
                <label htmlFor={`s-${salon.id}`}>Move to</label>
                <select id={`s-${salon.id}`} name="status" defaultValue="grace">
                  <option value="grace">Grace: read-only, the salon can still be seen</option>
                  <option value="suspended">Suspended: the salon stops operating</option>
                </select>
                <label htmlFor={`sr-${salon.id}`}>Reason (required)</label>
                <input id={`sr-${salon.id}`} name="reason" placeholder="Fraud review opened, ticket 88" />
                <p className="hint" style={{ margin: '4px 0 0' }}>
                  For a decision about the salon. Non-payment needs nothing here - the billing
                  dates make the salon read-only on their own.
                </p>
                <div className="actions">
                  <button className="secondary" disabled={suspending}>
                    {suspending ? 'Applying…' : 'Change status'}
                  </button>
                </div>
              </ActionForm>
            )}

            {(salon.status === 'grace' || salon.status === 'suspended') && (
              <ActionForm action={reactivate} resetOn={reactivateState} style={{ marginTop: 18 }}>
                <input type="hidden" name="salonId" value={salon.id} />
                <strong style={{ fontSize: 14 }}>Lift the {salon.status}</strong>
                <p className="hint" style={{ margin: '4px 0 8px' }}>
                  Super-admins only, with a reason. Refused for a purged salon, or one whose
                  subscription has lapsed - record the payment first.
                </p>
                <label htmlFor={`ra-${salon.id}`}>Reason (required, audited)</label>
                <input id={`ra-${salon.id}`} name="reason" placeholder="Fraud review cleared" />
                {reactivateState.error && <div className="error">{reactivateState.error}</div>}
                {reactivateState.ok && <div className="success">{reactivateState.ok}</div>}
                <div className="actions">
                  <button className="secondary" disabled={reactivating}>
                    {reactivating ? 'Reactivating…' : 'Reactivate'}
                  </button>
                </div>
              </ActionForm>
            )}
          </td>
        </tr>
      )}
    </>
  );
}
