import Link from 'next/link';
import { requireAdmin } from '@/server/auth';
import { listCoupons, type Coupon } from '@/server/admin-db';
import { formatPaise } from '@/lib/money';
import { ConsoleShell } from '@/app/shell';
import { CouponForm } from './form';
import { CouponSwitch } from './row';

export const dynamic = 'force-dynamic';

const day = (iso: string | null) =>
  iso ? new Date(iso).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' }) : null;

function gives(c: Coupon): string {
  switch (c.kind) {
    case 'percent':
      return `${(c.percent_bp ?? 0) / 100}% off`;
    case 'amount':
      return `${formatPaise(c.amount_off_paise ?? 0)} off`;
    case 'trial':
      return `${c.trial_days}-day free trial (₹1 card check)`;
    case 'bonus_days':
      return `${c.bonus_days} extra days`;
  }
}

function limits(c: Coupon): string[] {
  const out: string[] = [];
  if (c.plans?.length) out.push(c.plans.join(', '));
  if (c.cycles?.length) out.push(`${c.cycles.join(', ')} only`);
  if (c.valid_from) out.push(`from ${day(c.valid_from)}`);
  if (c.valid_until) out.push(`until ${day(c.valid_until)}`);
  if (c.max_redemptions === 1) out.push('one-time');
  else if (c.max_redemptions) out.push(`${c.max_redemptions} uses`);
  if (c.phone_last4) out.push(`only ••••${c.phone_last4}`);
  return out;
}

function status(c: Coupon): string {
  if (!c.active) return 'Switched off';
  const now = Date.now();
  if (c.valid_until && new Date(c.valid_until).getTime() < now) return 'Expired';
  if (c.valid_from && new Date(c.valid_from).getTime() > now) return 'Not started';
  if (c.max_redemptions && c.redeemed >= c.max_redemptions) return 'Used up';
  return 'Live';
}

/**
 * Coupon codes for the website's payment step (0138, ADR-45). A code takes
 * money or adds days on the FIRST payment only; the database holds every
 * rule (dates, plans, cycle, uses, one owner) and the Re 1 floor.
 */
export default async function Page() {
  const admin = await requireAdmin();
  const coupons = await listCoupons(admin.id);

  return (
    <ConsoleShell admin={admin} active="coupons">
      <h1>Coupons</h1>
      <p className="hint">
        Codes a salon owner types on the website&rsquo;s last step, just before paying. A code
        applies to the first payment only: a discount, extra days, or a free trial that still
        charges ₹1 to check the card. Each owner can use a code once. Creating and switching codes
        is for super-admins, and both are in the audit log.
      </p>

      {admin.isSuper ? (
        <>
          <h2>New coupon</h2>
          <CouponForm />
        </>
      ) : (
        <p className="hint">Only a super-admin can create or switch off a coupon.</p>
      )}

      <h2>All coupons</h2>
      {coupons.length === 0 ? (
        <p className="hint">No coupons yet.</p>
      ) : (
        <div className="card">
          <table>
            <thead>
              <tr>
                <th>Code</th>
                <th>Gives</th>
                <th>Limits</th>
                <th>Used</th>
                <th>Status</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {coupons.map((c) => (
                <tr key={c.id}>
                  <td className="code">
                    {c.code}
                    {c.note && <div className="hint" style={{ margin: 0 }}>{c.note}</div>}
                  </td>
                  <td>{gives(c)}</td>
                  <td>{limits(c).join(' · ') || 'None'}</td>
                  <td>
                    {c.redeemed}
                    {c.max_redemptions ? ` of ${c.max_redemptions}` : ''}
                    {c.held > 0 && <span className="hint"> (+{c.held} at checkout)</span>}
                    {c.discount_given_paise > 0 && (
                      <div className="hint" style={{ margin: 0 }}>{formatPaise(c.discount_given_paise)} given</div>
                    )}
                    {c.used_by.length > 0 && (
                      <details>
                        <summary className="hint">Who</summary>
                        <ul style={{ margin: 0, paddingLeft: 18 }}>
                          {c.used_by.map((u, i) => (
                            <li key={i}>
                              {u.salon_id ? <Link href={`/salon/${u.salon_id}/client`}>{u.salon ?? 'Salon'}</Link> : (u.salon ?? 'Application')}
                              {' · '}
                              {formatPaise(u.amount_paise)} · {day(u.at)}
                            </li>
                          ))}
                        </ul>
                      </details>
                    )}
                  </td>
                  <td>
                    <span className="pill">{status(c)}</span>
                  </td>
                  <td>{admin.isSuper && <CouponSwitch coupon={c} />}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </ConsoleShell>
  );
}
