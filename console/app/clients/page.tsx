import Link from 'next/link';
import { requireAdmin } from '@/server/auth';
import { listClients } from '@/server/client-db';
import { attentionFor, worst, type ClientRow } from '@/lib/attention';
import { formatPaise } from '@/lib/money';
import { ConsoleShell } from '@/app/shell';
import { AttentionBoard, factsFor } from '../attention';
import { WaButton } from '../wa';

export const dynamic = 'force-dynamic';

const TABS = [
  { key: 'all', label: 'All clients' },
  { key: 'attention', label: 'Needs attention' },
  { key: 'due', label: 'Renewing in 7 days' },
  { key: 'overdue', label: 'Overdue' },
  { key: 'setup', label: 'Not live yet' },
] as const;

const fmt = (iso: string | null) =>
  iso ? new Date(iso).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' }) : '—';

const BILLING: Record<string, string> = {
  unbilled: 'Not billed',
  active: 'Paid up',
  grace: 'Overdue - read-only',
  suspended: 'Suspended',
  purge_due: 'Purge due',
};

function inDays(iso: string | null): number | null {
  if (!iso) return null;
  return Math.ceil((new Date(iso).getTime() - Date.now()) / 86_400_000);
}

export default async function Page({ searchParams }: { searchParams: Promise<{ tab?: string; q?: string }> }) {
  const admin = await requireAdmin();
  const { tab = 'all', q = '' } = await searchParams;
  const all = await listClients(admin.id);
  const withAttn = all.map((c) => ({ c, a: attentionFor(c) }));

  const needle = q.trim().toLowerCase();
  const filtered = withAttn.filter(({ c, a }) => {
    if (needle && ![c.display_name, c.owner_name, c.city, c.join_code, c.owner_phone].some((v) => String(v ?? '').toLowerCase().includes(needle))) {
      return false;
    }
    const d = inDays(c.renews_at);
    if (tab === 'attention') return a.length > 0;
    if (tab === 'due') return c.billing === 'active' && d !== null && d >= 0 && d <= 7;
    if (tab === 'overdue') return ['grace', 'suspended', 'purge_due'].includes(c.billing);
    if (tab === 'setup') return c.status === 'setup';
    return true;
  });

  const live = all.filter((c) => c.status === 'active');
  // A yearly salon counts at a twelfth of what it pays a year (0138), as platform_metrics does.
  const mrr = live.reduce(
    (n, c) => n + (c.billing_cycle === 'yearly' ? Math.round(Number(c.renewal_paise ?? 0) / 12) : Number(c.monthly_price_paise ?? 0)),
    0,
  );
  const dueWeek = all.filter((c) => {
    const d = inDays(c.renews_at);
    return c.billing === 'active' && d !== null && d >= 0 && d <= 7;
  });
  const overdue = all.filter((c) => ['grace', 'suspended', 'purge_due'].includes(c.billing));
  const collected = all.reduce((n, c) => n + Number(c.paid_total_paise ?? 0), 0);
  const board = withAttn.flatMap(({ c, a }) => a.map((x) => ({ c, a: x })));

  return (
    <ConsoleShell admin={admin} active="clients">
      <h1>Clients</h1>
      <p className="hint">
        Every salon as a customer of Crayora: who they are, what they pay, what is due, and what needs a call. A red glow
        means act now; yellow means it is coming up. Each WhatsApp button opens your WhatsApp with the message already
        written - you press send.
      </p>

      <div className="kpis">
        <div className="kpi"><small>Live salons</small><strong>{live.length}</strong></div>
        <div className="kpi"><small>Monthly recurring</small><strong>{formatPaise(mrr)}</strong></div>
        <div className="kpi"><small>Renewing in 7 days</small><strong>{dueWeek.length}</strong></div>
        <div className="kpi"><small>Overdue</small><strong style={{ color: overdue.length ? 'var(--danger)' : undefined }}>{overdue.length}</strong></div>
        <div className="kpi"><small>Collected, all time</small><strong>{formatPaise(collected)}</strong></div>
      </div>

      <h2>Reminders</h2>
      <AttentionBoard items={board.sort((x, y) => (x.a.level === y.a.level ? 0 : x.a.level === 'red' ? -1 : 1))} />

      <h2>All clients</h2>
      <form className="filters" action="/clients">
        <input type="hidden" name="tab" value={tab} />
        <input name="q" defaultValue={q} placeholder="Search salon, owner, city, code, phone" aria-label="Search clients" />
        <button type="submit" className="secondary">Search</button>
      </form>
      <nav className="tabs" aria-label="Filter clients">
        {TABS.map((t) => (
          <Link key={t.key} href={`/clients?tab=${t.key}${q ? `&q=${encodeURIComponent(q)}` : ''}`} className={t.key === tab ? 'on' : ''}>
            {t.label}
          </Link>
        ))}
      </nav>

      <div className="card" style={{ overflowX: 'auto' }}>
        <table>
          <thead>
            <tr>
              <th>Salon</th>
              <th>Owner</th>
              <th>Plan</th>
              <th>Paid until</th>
              <th>Bank</th>
              <th>Customers</th>
              <th>Next step</th>
            </tr>
          </thead>
          <tbody>
            {filtered.length === 0 && (
              <tr>
                <td colSpan={7} className="hint">No clients here.</td>
              </tr>
            )}
            {filtered.map(({ c, a }) => (
              <ClientLine key={c.id} c={c} level={worst(a)} next={a[0]} />
            ))}
          </tbody>
        </table>
      </div>
    </ConsoleShell>
  );
}

function ClientLine({ c, level, next }: { c: ClientRow; level: 'red' | 'yellow' | null; next?: ReturnType<typeof attentionFor>[number] }) {
  const d = inDays(c.renews_at);
  return (
    <tr className={level ? `glow-${level}` : undefined}>
      <td>
        <Link href={`/salon/${c.id}/client`}><strong>{c.display_name}</strong></Link>
        <br />
        <small className="hint">{c.join_code} · {c.city ?? '—'} · <span className={`pill ${c.status}`}>{c.status}</span></small>
      </td>
      <td>
        {c.owner_name ?? '—'}
        <br />
        <small className="hint">{c.owner_phone ? `+91 ${String(c.owner_phone).replace(/\D/g, '').slice(-10)}` : 'no number'}</small>
      </td>
      <td>
        {c.plan ?? '—'}
        <br />
        <small className="hint">
          {c.billing_cycle === 'yearly' ? `${formatPaise(c.renewal_paise)}/year` : `${formatPaise(c.monthly_price_paise)}/month`}
        </small>
      </td>
      <td>
        {fmt(c.renews_at)}
        <br />
        <span className={`flag ${['grace', 'suspended', 'purge_due'].includes(c.billing) ? 'red' : d !== null && d <= 7 && d >= 0 ? 'yellow' : 'green'}`}>
          {BILLING[c.billing] ?? c.billing}
          {c.billing === 'active' && d !== null && d <= 7 && d >= 0 ? ` · ${d}d` : ''}
        </span>
      </td>
      <td>
        <span className={`flag ${c.bank_status === 'verified' ? 'green' : c.bank_status === 'failed' ? 'red' : 'yellow'}`}>
          {c.bank_status ?? 'none'}
        </span>
      </td>
      <td className="money">{c.customers}</td>
      <td>
        {next?.whatsapp ? (
          <WaButton small salonId={c.id} phone={c.owner_phone} template={next.whatsapp} facts={factsFor(c)} />
        ) : next ? (
          <Link href={next.href ?? `/salon/${c.id}/client`}>{next.title}</Link>
        ) : (
          <span className="hint">All good</span>
        )}
      </td>
    </tr>
  );
}
