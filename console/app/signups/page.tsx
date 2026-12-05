import Link from 'next/link';
import { requireAdmin } from '@/server/auth';
import { listSignups, type SignupRow } from '@/server/admin-db';
import { formatPaise } from '@/lib/money';
import { ConsoleShell } from '@/app/shell';
import { RetryButton } from './retry';

export const dynamic = 'force-dynamic';

const LABEL: Record<SignupRow['status'], string> = {
  draft: 'Filling in',
  payment_pending: 'At payment',
  paid: 'Paid - not created',
  provisioned: 'Salon created',
};

const when = (iso: string) =>
  new Date(iso).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' });

/**
 * Salons that applied on the website (0123). The database creates the salon in
 * setup the moment Razorpay confirms the payment; this page is the queue - who
 * is still filling in, who paid, and any paid application whose creation failed,
 * which is the one thing here that needs a person.
 */
export default async function Page() {
  const admin = await requireAdmin();
  const rows = await listSignups();
  const stuck = rows.filter((r) => r.status === 'paid');

  return (
    <ConsoleShell admin={admin} active="signups">
      <h1>Website signups</h1>
      <p className="hint">
        Owners apply and pay their first month on the website. The salon is created in{' '}
        <em>setup</em> as soon as Razorpay confirms the payment, with their menu, hours and stylists.
        Activation stays with you: connect the salon&rsquo;s own Razorpay account, check the branding,
        then switch it on.
      </p>

      {stuck.length > 0 && (
        <div className="error">
          <strong>
            {stuck.length} paid application{stuck.length === 1 ? '' : 's'} could not be created
            automatically.
          </strong>{' '}
          The owner has paid. Read the reason, fix it with them if needed, then create the salon.
        </div>
      )}

      {rows.length === 0 ? (
        <div className="card">
          <p className="hint" style={{ margin: 0 }}>No applications yet.</p>
        </div>
      ) : (
        <div className="card">
          <table>
            <thead>
              <tr>
                <th>Salon</th>
                <th>Owner</th>
                <th>Plan</th>
                <th>Status</th>
                <th>Last change</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.id}>
                  <td>
                    <strong>{r.salon_name || 'Not named yet'}</strong>
                    <br />
                    <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>
                      {r.city || '-'} · {r.services} service{r.services === 1 ? '' : 's'}
                    </span>
                  </td>
                  <td>
                    {r.owner_name || '-'}
                    <br />
                    <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>
                      mobile ending {r.owner_phone_last4}
                    </span>
                  </td>
                  <td style={{ textTransform: 'capitalize' }}>
                    {r.plan}
                    {r.amount_paise && (
                      <>
                        <br />
                        <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>
                          {formatPaise(r.amount_paise)}
                        </span>
                      </>
                    )}
                  </td>
                  <td>
                    <span
                      className={`pill ${r.status === 'provisioned' ? 'active' : r.status === 'paid' ? 'suspended' : 'setup'}`}
                    >
                      {LABEL[r.status]}
                    </span>
                    {r.razorpay_payment_id && (
                      <>
                        <br />
                        <span className="code" style={{ fontSize: 12 }}>{r.razorpay_payment_id}</span>
                      </>
                    )}
                    {r.status === 'paid' && r.last_error && (
                      <div className="hint" style={{ color: 'var(--danger)', marginTop: 4, maxWidth: 360 }}>
                        {r.last_error}
                      </div>
                    )}
                  </td>
                  <td style={{ whiteSpace: 'nowrap' }}>{when(r.updated_at)}</td>
                  <td style={{ textAlign: 'right' }}>
                    {r.status === 'provisioned' && r.provisioned_salon_id ? (
                      <Link href={`/salon/${r.provisioned_salon_id}`} style={{ fontWeight: 600 }}>
                        {r.join_code} - set up →
                      </Link>
                    ) : r.status === 'paid' ? (
                      <RetryButton applicationId={r.id} />
                    ) : null}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </ConsoleShell>
  );
}
