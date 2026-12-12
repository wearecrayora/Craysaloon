'use client';

import { useActionState } from 'react';
import Link from 'next/link';
import { provisionAction, type ActionState } from '../actions';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

export function ProvisionForm() {
  const [state, action, pending] = useActionState(provisionAction, empty);

  if (state.joinCode) {
    return (
      <div className="card">
        <h2>{state.ok}</h2>
        <p className="hint">
          The join code below is what the customer types, and what the QR encodes. It avoids 0, 1,
          I, L and O so it survives being read off a printed sticker.
        </p>
        <p style={{ fontFamily: 'ui-monospace, monospace', fontSize: 28, letterSpacing: '.06em' }}>
          {state.joinCode}
        </p>
        <div className="notice">
          The salon exists, isolated, in <strong>setup</strong>: no customer can join it yet. Its
          checklist walks through the rest - branding and logo, the menu and stylists, its own
          Razorpay account, the privacy contact, the first month&rsquo;s payment, and switching it
          on.
        </div>
        <div className="actions">
          {state.salonId && (
            <Link href={`/salon/${state.salonId}`}>
              <button type="button">Open the setup checklist →</button>
            </Link>
          )}
          <Link href="/">
            <button type="button" className="secondary">Back to salons</button>
          </Link>
        </div>
      </div>
    );
  }

  return (
    <ActionForm action={action} resetOn={state} className="card">
      {state.error && <div className="error">{state.error}</div>}

      <h2>Identity</h2>
      <div className="row">
        <div>
          <label htmlFor="legalName">Legal name</label>
          <input id="legalName" name="legalName" required placeholder="Sharma Hair & Beauty Pvt Ltd" />
        </div>
        <div>
          <label htmlFor="displayName">Display name</label>
          <input id="displayName" name="displayName" required placeholder="Sharma Salon" />
        </div>
      </div>
      <p className="hint">
        The display name appears in every message the customer receives and in the app itself.
      </p>

      <div className="row">
        <div>
          <label htmlFor="phone">Salon phone</label>
          <input id="phone" name="phone" placeholder="Optional" />
        </div>
        <div>
          <label htmlFor="email">Email</label>
          <input id="email" name="email" type="email" placeholder="Optional" />
        </div>
      </div>
      <div className="row">
        <div>
          <label htmlFor="gstNumber">GST number</label>
          <input id="gstNumber" name="gstNumber" placeholder="Optional" />
        </div>
        <div>
          <label htmlFor="timezone">Timezone</label>
          <input id="timezone" name="timezone" defaultValue="Asia/Kolkata" />
        </div>
      </div>
      <label htmlFor="address">Address</label>
      <input id="address" name="address" placeholder="Optional" />

      <h2 style={{ marginTop: 28 }}>Owner</h2>
      <div className="row">
        <div>
          <label htmlFor="ownerName">Owner name</label>
          <input id="ownerName" name="ownerName" required />
        </div>
        <div>
          <label htmlFor="ownerPhone">Owner mobile</label>
          <input id="ownerPhone" name="ownerPhone" required placeholder="98765 43210" />
        </div>
      </div>
      <p className="hint">
        The owner signs into the same Android app with this number. There is no separate owner app.
        Most salons apply on the website instead; use this form for one you are setting up by hand.
      </p>

      <h2 style={{ marginTop: 28 }}>Commercials</h2>
      <div className="row">
        <div>
          <label htmlFor="plan">Plan</label>
          <select id="plan" name="plan" required defaultValue="">
            {/* No preselected plan: the most expensive one by default is a choice nobody made. */}
            <option value="" disabled>
              Choose the plan the salon agreed to
            </option>
            <option value="starter">Starter - ₹4,999 a month</option>
            <option value="growth">Growth - ₹8,999 a month</option>
            <option value="pro">Pro - ₹9,999 a month</option>
          </select>
        </div>
      </div>
      <p className="hint">
        There is no setup fee. Set the monthly price and record the first month&rsquo;s payment
        under Billing - activation is refused until a payment is recorded.
      </p>

      <div className="actions">
        <button disabled={pending}>{pending ? 'Provisioning…' : 'Provision salon'}</button>
        <Link href="/" style={{ fontSize: 14 }}>Cancel</Link>
      </div>
    </ActionForm>
  );
}
