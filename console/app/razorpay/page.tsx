import Link from 'next/link';
import { requireAdmin } from '@/server/auth';
import { listRazorpayEvents } from '@/server/client-db';
import { formatPaise } from '@/lib/money';
import { ConsoleShell } from '@/app/shell';

export const dynamic = 'force-dynamic';

const when = (iso: string) =>
  new Date(iso).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit', timeZone: 'Asia/Kolkata' });

/** Every event Razorpay sent to Crayora's own account, and what the server did with it. */
export default async function Page() {
  const admin = await requireAdmin();
  const events = await listRazorpayEvents(300);
  const failed = events.filter((e) => e.outcome?.startsWith('error'));

  return (
    <ConsoleShell admin={admin} active="razorpay">
      <h1>Razorpay events</h1>
      <p className="hint">
        What Razorpay told us about Crayora&rsquo;s own account: subscription payments, payment links and bank checks.
        Each is checked with Razorpay before anything is recorded. Salons&rsquo; own customer payments are not here.
      </p>
      {failed.length > 0 && (
        <div className="attn red" role="status">
          <div className="attn-dot" aria-hidden />
          <div className="attn-body">
            <div className="attn-title">{failed.length} event{failed.length === 1 ? '' : 's'} could not be handled</div>
            <div className="attn-detail">Razorpay retries these by itself. If one stays red for a day, look at its outcome below.</div>
          </div>
        </div>
      )}
      <div className="card" style={{ overflowX: 'auto' }}>
        {events.length === 0 ? (
          <p className="hint" style={{ margin: 0 }}>
            Nothing yet. Point the Razorpay webhook at the crayora-rzp-webhook function to start.
          </p>
        ) : (
          <table>
            <thead>
              <tr>
                <th>Received</th>
                <th>Event</th>
                <th>Salon</th>
                <th>Amount</th>
                <th>Payment</th>
                <th>What we did</th>
              </tr>
            </thead>
            <tbody>
              {events.map((e) => (
                <tr key={e.id} className={e.outcome?.startsWith('error') ? 'glow-red' : undefined}>
                  <td>{when(e.received_at)}</td>
                  <td>
                    <span className={`flag ${/failed|dispute/.test(e.event) ? 'red' : /paid|captured|completed/.test(e.event) ? 'green' : 'yellow'}`}>
                      {e.event}
                    </span>
                  </td>
                  <td>{e.salon_id ? <Link href={`/salon/${e.salon_id}/client`}>{e.salon_name ?? 'salon'}</Link> : '—'}</td>
                  <td className="money">{e.amount_paise ? formatPaise(e.amount_paise) : '—'}</td>
                  <td><small>{e.payment_id ?? '—'}</small></td>
                  <td><small>{e.outcome ?? 'received'}</small></td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </ConsoleShell>
  );
}
