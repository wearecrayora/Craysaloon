import Link from 'next/link';
import { notFound } from 'next/navigation';
import { requireAdmin } from '@/server/auth';
import { getSignup } from '@/server/admin-db';
import { formatPaise } from '@/lib/money';
import { ConsoleShell } from '@/app/shell';
import { STAGE_LABEL } from '../stages';
import { LeadForm, NoteForm } from './forms';

export const dynamic = 'force-dynamic';

const when = (iso: string | null) =>
  iso ? new Date(iso).toLocaleString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit', timeZone: 'Asia/Kolkata' }) : '-';

type Json = Record<string, any>;

/** A first, friendly WhatsApp to an applicant - written, not sent; the operator presses send. */
function leadWhatsapp(a: { owner_name: string | null; owner_phone: string; paid_at: string | null; data: unknown }) {
  const salon = ((a.data as Json)?.salon?.display_name as string | undefined) ?? 'your salon';
  const first = (a.owner_name ?? '').trim().split(/\s+/)[0];
  const text = [
    `Namaste${first ? ` ${first}` : ''} 🙏`,
    a.paid_at
      ? `Thank you for choosing Cray Salon for *${salon}*! 🎉 Your payment is received. We are setting up your app now and will call you before it goes live.`
      : `This is Team Crayora. We saw your Cray Salon application for *${salon}*. Can we help you finish it? Any question is fine - just reply here.`,
    '- Team Crayora (Cray Salon)',
  ].join('\n\n');
  return `https://wa.me/91${a.owner_phone.replace(/\D/g, '').slice(-10)}?text=${encodeURIComponent(text)}`;
}

/**
 * One website application (0124, ADR-44): who the owner is, what they filled
 * in, their payment keys, and the two things Crayora does here - keep notes on
 * the lead, and send the owner a note. Activation happens on the salon page,
 * where the setup checks are.
 */
export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const admin = await requireAdmin();
  const { id } = await params;
  if (!/^[0-9a-f-]{36}$/i.test(id)) notFound();
  const a = await getSignup(id);
  if (!a) notFound();
  const d = a.data as Json;
  const salon = (d.salon ?? {}) as Json;
  const addr = (salon.address ?? {}) as Json;
  const services = Array.isArray(d.services) ? (d.services as Json[]) : [];
  const hours = Array.isArray(d.hours) ? (d.hours as Json[]) : [];
  const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  return (
    <ConsoleShell admin={admin} active="signups">
      <p><Link href="/signups">← Leads &amp; signups</Link></p>
      <h1>{salon.display_name || a.owner_name || 'Application'}</h1>
      <p className="hint">
        <span className="pill">{STAGE_LABEL[a.stage]}</span> · account made {when(a.created_at)} · last seen {when(a.last_active_at)}
      </p>

      {a.provisioned_salon_id && (
        <div className="notice">
          Salon <strong className="code">{a.join_code}</strong> is created ({a.salon_status}).{' '}
          <Link href={`/salon/${a.provisioned_salon_id}`} style={{ fontWeight: 600 }}>
            {a.salon_status === 'setup' ? 'Verify and switch it on →' : 'Open the salon →'}
          </Link>
        </div>
      )}

      <div className="card">
        <h2>Owner</h2>
        <table>
          <tbody>
            <tr><th>Name</th><td>{a.owner_name || '-'}</td></tr>
            <tr><th>Mobile</th><td>
              <a href={`tel:+91${a.owner_phone}`}>+91 {a.owner_phone}</a> ·{' '}
              <a className="wa-btn small" href={leadWhatsapp(a)} target="_blank" rel="noopener noreferrer">WhatsApp</a> (verified by OTP)
            </td></tr>
            <tr><th>Email</th><td>{a.owner_email ? <a href={`mailto:${a.owner_email}`}>{a.owner_email}</a> : '-'}</td></tr>
            <tr><th>City</th><td>{a.city || '-'}</td></tr>
            <tr><th>Plan</th><td style={{ textTransform: 'capitalize' }}>{a.plan}{a.amount_paise ? ` · ${formatPaise(a.amount_paise)} paid ${when(a.paid_at)}` : a.plan_chosen_at ? ` · chosen ${when(a.plan_chosen_at)}` : ' · not chosen yet'}</td></tr>
            {a.checkout_at && !a.paid_at && <tr><th>Reached payment</th><td>{when(a.checkout_at)}</td></tr>}
            <tr><th>Reminder emails</th><td>{a.emails_off ? 'Turned off by the owner' : `${a.reminders_sent} of 3 sent`}</td></tr>
          </tbody>
        </table>
      </div>

      <div className="card">
        <h2>Online payments</h2>
        {a.gateway_key_id ? (
          <p>
            Razorpay, <strong>{a.gateway_mode === 'live' ? 'live' : 'TEST'}</strong> mode · key{' '}
            <span className="code">{a.gateway_key_id}</span> · secret ending <span className="code">{a.gateway_last4}</span> ·
            checked with Razorpay {when(a.gateway_verified_at)}.
            {a.gateway_mode === 'test' && <><br /><strong style={{ color: 'var(--danger)' }}>Test keys take no real money. Ask for live keys before switching on.</strong></>}
          </p>
        ) : a.gateway ? (
          <p>Uses <strong>{a.gateway}</strong> - not supported yet. Waiting for it, or switching to Razorpay.</p>
        ) : (
          <p className="hint">No keys yet. The owner can add them from their dashboard until the salon is live; after that only you can, under Credentials.</p>
        )}
        {a.provisioned_salon_id && (
          <p><Link href={`/salon/${a.provisioned_salon_id}/credentials`}>Test or replace the keys →</Link></p>
        )}
      </div>

      <div className="card">
        <h2>Salon details</h2>
        {a.missing_fields.length > 0 && (
          <p className="hint">Still missing: {a.missing_fields.join(', ')}</p>
        )}
        <table>
          <tbody>
            <tr><th>Name</th><td>{salon.display_name || '-'}{salon.legal_name && salon.legal_name !== salon.display_name ? ` (${salon.legal_name})` : ''}</td></tr>
            <tr><th>Address</th><td>{[addr.line1, addr.line2, addr.city, addr.state, addr.pincode].filter(Boolean).join(', ') || '-'}</td></tr>
            <tr><th>Salon phone</th><td>{salon.phone || '-'}</td></tr>
            <tr><th>GSTIN</th><td>{salon.gst_number || '-'}</td></tr>
            <tr><th>Hours</th><td>{hours.filter((h) => h.open).map((h) => `${DAYS[h.day]} ${h.starts}-${h.ends}`).join(', ') || '-'}</td></tr>
            <tr><th>Services</th><td>{services.map((s) => `${s.name} ₹${s.price_rupees}`).join(', ') || '-'}</td></tr>
            <tr><th>Stylists</th><td>{Array.isArray(d.stylists) && d.stylists.length ? (d.stylists as string[]).join(', ') : '-'}</td></tr>
            <tr><th>Privacy contact</th><td>{[d.privacy?.name, d.privacy?.email, d.privacy?.phone].filter(Boolean).join(' · ') || '-'}</td></tr>
          </tbody>
        </table>
      </div>

      <div className="card">
        <h2>Send the owner a note</h2>
        <p className="hint">Shown at the top of their dashboard and emailed to them. Use it to ask for a fix before you switch the salon on.</p>
        {a.review_note && <p><em>Last sent {when(a.review_note_at)}:</em> {a.review_note}</p>}
        <NoteForm applicationId={a.id} />
      </div>

      <div className="card">
        <h2>Lead</h2>
        <LeadForm applicationId={a.id} status={a.lead_status} note={a.lead_note ?? ''} />
      </div>

      {a.emails.length > 0 && (
        <div className="card">
          <h2>Emails to the owner</h2>
          <table>
            <tbody>
              {a.emails.map((e, i) => (
                <tr key={i}><td>{e.kind.replace('owner_', '')}</td><td>{e.status}</td><td>{when(e.sent_at ?? e.created_at)}</td></tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </ConsoleShell>
  );
}
