import Link from 'next/link';
import { requireAdmin } from '@/server/auth';
import { listSalons } from '@/server/admin-db';
import { listClients } from '@/server/client-db';
import { attentionFor } from '@/lib/attention';
import { AttentionBoard } from './attention';
import { formatPaise } from '@/lib/money';
import { SalonRow } from './salon-row';
import { ConsoleShell } from '@/app/shell';

export const dynamic = 'force-dynamic';

export default async function Page() {
  const admin = await requireAdmin();
  const salons = await listSalons();
  // The reminders: what needs a person today, across every client (0131).
  const clients = await listClients(admin.id);
  const attention = clients
    .flatMap((c) => attentionFor(c).map((a) => ({ c, a })))
    .sort((x, y) => (x.a.level === y.a.level ? 0 : x.a.level === 'red' ? -1 : 1));

  return (
    <>

      <ConsoleShell admin={admin} active="salons">
        <h1>Salons</h1>
        <h2 style={{ marginTop: 8 }}>Needs you today</h2>
        <AttentionBoard items={attention.slice(0, 12)} />
        {attention.length > 12 && (
          <p className="hint">
            {attention.length - 12} more on the <Link href="/clients">Clients</Link> page.
          </p>
        )}
        <p className="hint">
          {salons.length === 0
            ? 'No salons yet. Provisioning one creates the tenant, its join code and its owner in a single transaction.'
            : `${salons.length} salon${salons.length === 1 ? '' : 's'}. A salon in setup cannot bind customers, even if its QR has leaked.`}
        </p>

        <details className="card" open={salons.length === 0}>
          <summary style={{ cursor: 'pointer', fontWeight: 600 }}>How this console works</summary>
          <ol style={{ margin: '12px 0 0', paddingLeft: 20, lineHeight: 1.75 }}>
            <li>
              Most salons <strong>apply on the website</strong> and pay their first month there; the
              salon appears here in <em>setup</em> the moment Razorpay confirms the payment (see{' '}
              <Link href="/signups">Signups</Link>). You can also <strong>provision</strong> one
              yourself under <Link href="/provision">New salon</Link>. Either way nobody can join it
              yet.
            </li>
            <li>
              Open the salon&rsquo;s <strong>Set up</strong> checklist (click its name below). It shows
              what is done, what is missing, and links to each page: branding and logo, the menu
              and stylists, the salon&rsquo;s own Razorpay account, the privacy contact and the
              first subscription payment. Customer OTPs need nothing per salon: they all go out
              from Crayora&rsquo;s 2Factor account.
            </li>
            <li>
              <strong>Switch it on</strong> under Billing and activation once the required steps are
              ticked. Then download the <strong>QR pack</strong> for the counter.
            </li>
            <li>
              The <strong>owner</strong> installs the app, enters the salon code, then their own
              number. Managers and stylists are added under the salon&rsquo;s <strong>Logins</strong>{' '}
              and sign in the same way.
            </li>
            <li>
              Any change made here - prices, stylists, branding, rules - reaches every phone within
              minutes. No app update is ever needed.
            </li>
          </ol>
          <p className="hint" style={{ marginBottom: 0 }}>
            Everything you do here is recorded against your name. Credentials can be replaced but
            never read back.
          </p>
        </details>

        {salons.length > 0 && (
          <div className="card">
            <table>
              <thead>
                <tr>
                  <th>Salon</th>
                  <th>Code</th>
                  <th>Status</th>
                  <th>Plan &amp; payment</th>
                  <th>Integrations</th>
                  <th />
                </tr>
              </thead>
              <tbody>
                {salons.map((s) => (
                  <SalonRow key={s.id} salon={s} priceLabel={formatPaise(s.monthly_price_paise)} />
                ))}
              </tbody>
            </table>
          </div>
        )}
      </ConsoleShell>
    </>
  );
}
