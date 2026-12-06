import Link from 'next/link';
import { requireAdmin } from '@/server/auth';
import { listSignups, type SignupRow, type SignupStage } from '@/server/admin-db';
import { formatPaise } from '@/lib/money';
import { ConsoleShell } from '@/app/shell';
import { RetryButton } from './retry';
import { STAGE_LABEL } from './stages';

export const dynamic = 'force-dynamic';

const PILL: Record<SignupStage, string> = {
  account: 'setup', plan: 'setup', wizard: 'setup', ready: 'grace', checkout: 'grace',
  paid: 'suspended', review: 'grace', live: 'active',
};

const FILTERS: { key: string; label: string; match: (r: SignupRow) => boolean }[] = [
  { key: 'review', label: 'To review', match: (r) => r.stage === 'review' || r.stage === 'paid' },
  { key: 'abandoned', label: 'Abandoned', match: (r) => ['plan', 'wizard', 'ready', 'checkout'].includes(r.stage) && r.lead_status !== 'not_interested' },
  { key: 'new', label: 'New accounts', match: (r) => r.stage === 'account' && r.lead_status !== 'not_interested' },
  { key: 'live', label: 'Live', match: (r) => r.stage === 'live' },
  { key: 'all', label: 'All', match: () => true },
];

const ago = (iso: string) => {
  const m = Math.round((Date.now() - new Date(iso).getTime()) / 60000);
  if (m < 60) return `${Math.max(m, 1)} min ago`;
  if (m < 60 * 24) return `${Math.round(m / 60)} h ago`;
  return `${Math.round(m / 1440)} d ago`;
};

const pretty = (p: string) => `+91 ${p.slice(0, 5)} ${p.slice(5)}`;

/**
 * Every salon owner who made an account on the website (0124, ADR-44), as a
 * lead: the stage they reached, when they were last there, and how to reach
 * them. Abandoned applications get up to three reminder emails on their own;
 * a call is still what wins them.
 */
export default async function Page({ searchParams }: { searchParams: Promise<{ f?: string }> }) {
  const admin = await requireAdmin();
  const q = await searchParams;
  const all = await listSignups();
  const counts: Record<string, number> = Object.fromEntries(FILTERS.map((f) => [f.key, all.filter(f.match).length]));
  const active = FILTERS.find((f) => f.key === q.f) ?? FILTERS.find((f) => f.key === ((counts.review ?? 0) > 0 ? 'review' : 'abandoned'))!;
  const rows = all.filter(active.match);
  const stuck = all.filter((r) => r.status === 'paid');

  return (
    <ConsoleShell admin={admin} active="signups">
      <h1>Leads &amp; signups</h1>
      <p className="hint">
        Everyone who created an account on the website. A paid salon is created in <em>setup</em> and
        waits for you: verify the owner, test their Razorpay keys, then switch it on from the salon page.
        Abandoned applications get at most three reminder emails automatically.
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

      <nav className="filters" aria-label="Filter">
        {FILTERS.map((f) => (
          <Link key={f.key} href={`/signups?f=${f.key}`} aria-current={f.key === active.key ? 'page' : undefined}
            className={f.key === active.key ? 'on' : ''}>
            {f.label} <span className="count">{counts[f.key]}</span>
          </Link>
        ))}
      </nav>

      {rows.length === 0 ? (
        <div className="card">
          <p className="hint" style={{ margin: 0 }}>Nobody here.</p>
        </div>
      ) : (
        <div className="card">
          <table>
            <thead>
              <tr>
                <th>Owner</th>
                <th>Salon</th>
                <th>Stage</th>
                <th>Last seen</th>
                <th>Lead</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => (
                <tr key={r.id}>
                  <td>
                    <strong>{r.owner_name || 'No name yet'}</strong>
                    <br />
                    <a href={`tel:+91${r.owner_phone}`}>{pretty(r.owner_phone)}</a>
                    {' · '}
                    <a href={`https://wa.me/91${r.owner_phone}`} target="_blank" rel="noreferrer">WhatsApp</a>
                    {r.owner_email && (
                      <>
                        <br />
                        <a href={`mailto:${r.owner_email}`} style={{ fontSize: 12 }}>{r.owner_email}</a>
                      </>
                    )}
                  </td>
                  <td>
                    {r.salon_name || <span className="hint">Not named yet</span>}
                    <br />
                    <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>
                      {r.city || '-'} · <span style={{ textTransform: 'capitalize' }}>{r.plan}</span>
                      {r.amount_paise ? ` · ${formatPaise(r.amount_paise)}` : ''}
                    </span>
                  </td>
                  <td>
                    <span className={`pill ${PILL[r.stage]}`}>{STAGE_LABEL[r.stage]}</span>
                    <br />
                    <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>
                      {['wizard', 'plan'].includes(r.stage) && `${r.missing} left · `}
                      {r.gateway_mode ? `Razorpay ${r.gateway_mode}` : r.gateway ? `uses ${r.gateway}` : 'no keys'}
                    </span>
                    {r.status === 'paid' && r.last_error && (
                      <div className="hint" style={{ color: 'var(--danger)', marginTop: 4, maxWidth: 320 }}>
                        {r.last_error}
                      </div>
                    )}
                  </td>
                  <td style={{ whiteSpace: 'nowrap' }}>
                    {ago(r.last_active_at)}
                    {r.reminders_sent > 0 && (
                      <>
                        <br />
                        <span style={{ color: 'var(--ink-soft)', fontSize: 12 }}>
                          {r.reminders_sent} reminder{r.reminders_sent === 1 ? '' : 's'}
                        </span>
                      </>
                    )}
                  </td>
                  <td>
                    {r.lead_status === 'open' ? 'Open' : r.lead_status === 'contacted' ? 'Contacted' : 'Not interested'}
                    {r.lead_note && (
                      <div className="hint" style={{ maxWidth: 220, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                        {r.lead_note}
                      </div>
                    )}
                  </td>
                  <td style={{ textAlign: 'right', whiteSpace: 'nowrap' }}>
                    {r.status === 'paid' ? (
                      <RetryButton applicationId={r.id} />
                    ) : (
                      <Link href={`/signups/${r.id}`} style={{ fontWeight: 600 }}>
                        {r.stage === 'review' ? 'Review →' : 'Open →'}
                      </Link>
                    )}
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
