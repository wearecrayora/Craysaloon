import Link from 'next/link';
import { notFound } from 'next/navigation';
import { requireAdmin } from '@/server/auth';
import { getClient, listClients } from '@/server/client-db';
import { attentionFor } from '@/lib/attention';
import { formatPaise } from '@/lib/money';
import type { WaFacts } from '@/lib/whatsapp';
import { ConsoleShell } from '@/app/shell';
import { AttentionBoard } from '@/app/attention';
import { WaButton, WaComposer } from '@/app/wa';
import { BankForms, DoneButton, LinkButtons, LinkForm, LoginEmail, NoteForm, TaxIdsForm } from './forms';

export const dynamic = 'force-dynamic';

const fmt = (iso: string | null | undefined) =>
  iso ? new Date(iso).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' }) : '—';
const fmtTime = (iso: string | null | undefined) =>
  iso ? new Date(iso).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit', timeZone: 'Asia/Kolkata' }) : '—';

const NOTE_KIND: Record<string, string> = {
  note: 'Note',
  call: 'Call',
  whatsapp: 'WhatsApp',
  email: 'Email',
  meeting: 'Meeting',
  payment_followup: 'Payment follow-up',
};

const LINK_STATUS: Record<string, string> = {
  creating: 'Creating',
  created: 'Waiting for payment',
  partially_paid: 'Part paid',
  paid: 'Paid',
  expired: 'Expired',
  cancelled: 'Cancelled',
  failed: 'Razorpay refused',
};

export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const admin = await requireAdmin();
  const d = await getClient(id);
  if (!d) notFound();
  const row = (await listClients(admin.id)).find((c) => c.id === id);
  const attention = row ? attentionFor(row).map((a) => ({ c: row, a })) : [];

  const p = d.profile;
  const openLink = d.links.find((l) => l.status === 'created' && l.short_url);
  const lastInvoice = d.invoices[0];
  const facts: WaFacts = {
    ownerName: d.owner.name,
    salonName: p.display_name,
    joinCode: p.join_code,
    plan: p.plan,
    amountPaise: p.renewal_paise ?? p.monthly_price_paise,
    renewsAt: p.renews_at,
    payUrl: openLink?.short_url ?? null,
    invoiceNumber: lastInvoice?.number ?? null,
    last4: d.bank?.last4 ?? null,
    bankReason: d.bank?.failure_reason ?? null,
  };
  const initial =
    p.billing === 'grace' || p.billing === 'suspended' || p.billing === 'purge_due'
      ? 'overdue'
      : p.status === 'setup'
        ? 'setup_pending'
        : d.bank?.status === 'failed'
          ? 'bank_check'
          : openLink
            ? 'renewal_due'
            : 'payment_link';
  const collected = d.payments.reduce((n, x) => n + Number(x.amount_paise), 0);
  const followUps = d.notes.filter((n) => n.follow_up_on && !n.done_at);

  return (
    <ConsoleShell admin={admin} salon={{ id, display_name: p.display_name }} active="client">
      <h1>{p.display_name}</h1>
      <p className="hint">
        {p.legal_name ?? '—'} · code {p.join_code} · <span className={`pill ${p.status}`}>{p.status}</span> · client since{' '}
        {fmt(p.created_at)}
        {p.application_id && (
          <>
            {' '}· <Link href={`/signups/${p.application_id}`}>their application</Link>
          </>
        )}
      </p>

      {attention.length > 0 && <AttentionBoard items={attention} />}

      <div className="kpis">
        <div className="kpi"><small>Plan</small><strong>{p.plan ?? '—'}</strong></div>
        {p.billing_cycle === 'yearly' ? (
          <div className="kpi"><small>Yearly</small><strong>{formatPaise(p.renewal_paise)}</strong></div>
        ) : (
          <div className="kpi"><small>Monthly</small><strong>{formatPaise(p.monthly_price_paise)}</strong></div>
        )}
        <div className="kpi"><small>Paid until</small><strong>{fmt(p.renews_at)}</strong></div>
        <div className="kpi"><small>Paid to Crayora</small><strong>{formatPaise(collected)}</strong></div>
        <div className="kpi"><small>Their customers</small><strong>{d.counts.customers}</strong></div>
        <div className="kpi"><small>Their visits, 30 days</small><strong>{d.counts.visits_30d}</strong></div>
      </div>

      <div className="grid-2">
        <section>
          <h2>Message the owner</h2>
          <div className="card">
            <p className="hint" style={{ marginTop: 0 }}>
              {d.owner.name ?? 'Owner'} · {d.owner.phone ? `+91 ${d.owner.phone.replace(/\D/g, '').slice(-10)}` : 'no number'} ·{' '}
              {d.owner.email ?? 'no email'}
            </p>
            <WaComposer salonId={id} phone={d.owner.phone} facts={facts} initial={initial} />
          </div>
        </section>

        <section>
          <h2>Notes and follow-ups</h2>
          <NoteForm salonId={id} />
          {followUps.length > 0 && (
            <div className="card">
              <strong>Open follow-ups</strong>
              <ul className="timeline">
                {followUps.map((n) => (
                  <li key={n.id}>
                    <span className={`flag ${n.follow_up_on! < new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' }) ? 'red' : 'yellow'}`}>
                      {fmt(n.follow_up_on)}
                    </span>{' '}
                    {n.body} <DoneButton salonId={id} noteId={n.id} />
                  </li>
                ))}
              </ul>
            </div>
          )}
        </section>
      </div>

      <h2>Renewal payment links</h2>
      <LinkForm salonId={id} amountPaise={Number(p.renewal_paise ?? p.monthly_price_paise ?? 0)} months={p.billing_cycle === 'yearly' ? 12 : 1} facts={facts} phone={d.owner.phone} />
      {d.links.length > 0 && (
        <div className="card" style={{ overflowX: 'auto' }}>
          <table>
            <thead>
              <tr>
                <th>Created</th>
                <th>Amount</th>
                <th>Status</th>
                <th>Link</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {d.links.map((l) => (
                <tr key={l.id} className={l.status === 'created' ? 'glow-yellow' : l.status === 'failed' ? 'glow-red' : undefined}>
                  <td>{fmtTime(l.created_at)}</td>
                  <td className="money">{formatPaise(l.amount_paise)} · {l.months} mo</td>
                  <td>
                    {LINK_STATUS[l.status] ?? l.status}
                    {l.status === 'created' && l.expire_by && <small className="hint"> · until {fmt(l.expire_by)}</small>}
                    {l.failure_reason && <small className="hint"> · {l.failure_reason}</small>}
                  </td>
                  <td>{l.short_url ? <a href={l.short_url} target="_blank" rel="noopener noreferrer">{l.short_url.replace('https://', '')}</a> : '—'}</td>
                  <td>
                    {l.status === 'created' && l.short_url && (
                      <WaButton small salonId={id} phone={d.owner.phone} template="payment_link" facts={{ ...facts, payUrl: l.short_url }} label="WhatsApp" />
                    )}{' '}
                    {['created', 'partially_paid', 'expired'].includes(l.status) && <LinkButtons linkId={l.id} open={l.status !== 'expired'} />}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      <h2>Payments and invoices</h2>
      <div className="card" style={{ overflowX: 'auto' }}>
        {d.payments.length === 0 ? (
          <p className="hint" style={{ margin: 0 }}>No payments yet. Offline payments are recorded under <Link href={`/salon/${id}/billing`}>Billing</Link>.</p>
        ) : (
          <table>
            <thead>
              <tr>
                <th>Paid</th>
                <th>Amount</th>
                <th>Covers</th>
                <th>How</th>
                <th>Invoice</th>
              </tr>
            </thead>
            <tbody>
              {d.payments.map((x) => {
                const inv = d.invoices.find((i) => i.number === x.invoice_number);
                return (
                  <tr key={x.id}>
                    <td>{fmt(x.paid_on ?? x.created_at)}</td>
                    <td className="money">{formatPaise(x.amount_paise)}</td>
                    <td>{fmt(x.period_start)} - {fmt(x.period_end)}</td>
                    <td>
                      {x.source === 'razorpay' ? 'Razorpay' : 'Offline'} <small className="hint">{x.reference}</small>
                      {x.reverses_id && <small className="hint"> (reversal)</small>}
                    </td>
                    <td>{inv ? <Link href={`/salon/${id}/client/invoice/${inv.id}`}>{inv.number}</Link> : '—'}</td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        )}
        {lastInvoice && (
          <div className="actions">
            <WaButton salonId={id} phone={d.owner.phone} template="payment_received" facts={facts} label="Thank them on WhatsApp" />
          </div>
        )}
      </div>

      <div className="grid-2">
        <section>
          <h2>Bank account</h2>
          <div className="card">
            {d.bank ? (
              <table>
                <tbody>
                  <tr><th style={{ textAlign: 'left' }}>Holder</th><td>{d.bank.holder_name}</td></tr>
                  <tr><th style={{ textAlign: 'left' }}>Account</th><td>•••• {d.bank.last4} · {d.bank.account_type}</td></tr>
                  <tr><th style={{ textAlign: 'left' }}>IFSC</th><td>{d.bank.ifsc} · {d.bank.bank_name ?? ''} {d.bank.branch ?? ''}</td></tr>
                  <tr>
                    <th style={{ textAlign: 'left' }}>Status</th>
                    <td>
                      <span className={`flag ${d.bank.status === 'verified' ? 'green' : d.bank.status === 'failed' ? 'red' : 'yellow'}`}>{d.bank.status}</span>
                      {d.bank.method && <small className="hint"> · {d.bank.method === 'penny_drop' ? 'Re 1 check' : 'by hand'}</small>}
                      {d.bank.verified_at && <small className="hint"> · {fmt(d.bank.verified_at)}</small>}
                    </td>
                  </tr>
                  {d.bank.registered_name && (
                    <tr><th style={{ textAlign: 'left' }}>Name at the bank</th><td>{d.bank.registered_name}{d.bank.name_match_score != null && ` (match ${d.bank.name_match_score}%)`}</td></tr>
                  )}
                  {d.bank.failure_reason && <tr><th style={{ textAlign: 'left' }}>Why</th><td>{d.bank.failure_reason}</td></tr>}
                </tbody>
              </table>
            ) : (
              <p className="hint" style={{ margin: 0 }}>No bank account yet. Owners add it in the signup wizard, or add it below.</p>
            )}
          </div>
          <BankForms salonId={id} hasBank={!!d.bank} status={d.bank?.status ?? null} isSuper={admin.isSuper} />
        </section>

        <section>
          <h2>Business details</h2>
          <div className="card">
            <table>
              <tbody>
                <tr><th style={{ textAlign: 'left' }}>Legal name</th><td>{p.legal_name ?? '—'}</td></tr>
                <tr><th style={{ textAlign: 'left' }}>Address</th><td>{p.address ?? '—'}</td></tr>
                <tr><th style={{ textAlign: 'left' }}>Salon phone / email</th><td>{p.phone ?? '—'} · {p.email ?? '—'}</td></tr>
                <tr><th style={{ textAlign: 'left' }}>GSTIN</th><td>{p.gst_number ?? 'Not registered'} <small className="hint">(change under Billing)</small></td></tr>
                <tr><th style={{ textAlign: 'left' }}>Live since</th><td>{fmt(p.activated_at)}</td></tr>
              </tbody>
            </table>
            <TaxIdsForm salonId={id} pan={p.pan_number} tan={p.tan_number} udyam={p.udyam_number} />
          </div>

          <h2>Logins and their emails</h2>
          <div className="card">
            <p className="hint" style={{ marginTop: 0 }}>
              With an email, a login hears about the big moments: welcome, billing, read-only, access removed.
            </p>
            <table>
              <tbody>
                {d.logins.map((u) => (
                  <tr key={u.id} style={{ opacity: u.active ? 1 : 0.55 }}>
                    <td>
                      <strong>{u.name}</strong> <small className="hint">{u.role}{u.active ? '' : ' · off'}</small>
                      <br />
                      <small className="hint">•••• {u.phone.slice(-4)}</small>
                    </td>
                    <td><LoginEmail salonId={id} userId={u.id} email={u.email} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>
      </div>

      <h2>History</h2>
      <div className="grid-2">
        <div className="card">
          <strong>Notes, calls and messages</strong>
          {d.notes.length === 0 ? (
            <p className="hint">Nothing yet.</p>
          ) : (
            <ul className="timeline">
              {d.notes.map((n) => (
                <li key={n.id}>
                  <small>{fmtTime(n.created_at)} · {NOTE_KIND[n.kind] ?? n.kind} · {n.author ?? '—'}</small>
                  <div style={{ whiteSpace: 'pre-wrap' }}>{n.body}</div>
                  {n.follow_up_on && <small>Follow-up {fmt(n.follow_up_on)}{n.done_at ? ' · done' : ''}</small>}
                </li>
              ))}
            </ul>
          )}
        </div>
        <div className="card">
          <strong>Razorpay events</strong>
          {d.events.length === 0 ? (
            <p className="hint">None yet.</p>
          ) : (
            <ul className="timeline">
              {d.events.map((e) => (
                <li key={e.id}>
                  <small>{fmtTime(e.received_at)}</small>
                  <div>
                    <span className={`flag ${/failed|dispute/.test(e.event) ? 'red' : /paid|captured|processed/.test(e.event) ? 'green' : 'yellow'}`}>{e.event}</span>{' '}
                    {e.amount_paise && formatPaise(e.amount_paise)} <small className="hint">{e.outcome}</small>
                  </div>
                </li>
              ))}
            </ul>
          )}
        </div>
      </div>
    </ConsoleShell>
  );
}
