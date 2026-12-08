import { notFound } from 'next/navigation';
import { requireAdmin } from '@/server/auth';
import {
  getSalon,
  getWebhookToken,
  listIntegrations,
  listMessageKeys,
  listWhatsappTemplates,
} from '@/server/admin-db';
import { CredentialForm } from './form';
import { MessagingForm } from './messaging';
import { CopyText } from './copy';
import { ConsoleShell } from '@/app/shell';

export const dynamic = 'force-dynamic';

const LABEL: Record<string, { name: string; what: string }> = {
  razorpay: {
    name: 'Razorpay',
    what: 'The salon’s own Razorpay account. Customer top-ups and payments go straight to the salon, never to Crayora.',
  },
  message_central: {
    name: 'Message Central',
    what: 'The salon’s own SMS and WhatsApp account, used only for reminders when a push is not seen. Login codes never use it.',
  },
  whatsapp: {
    name: 'WhatsApp Business',
    what: 'Sends through the salon’s Message Central account. The number and template approval are set below.',
  },
  rcs: {
    name: 'RCS',
    what: 'Rich text messages from a verified business sender, on phones and networks that support it.',
  },
};

/**
 * A salon's provider keys (RULES 8.12: only Crayora sets them). Razorpay is the
 * one that matters today; the paid message channels are switched off for every
 * salon (0108), so they sit folded away until that changes.
 */
export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const admin = await requireAdmin();
  const salon = await getSalon(id);
  if (!salon) notFound();
  const rows = await listIntegrations(id);
  const webhookToken = await getWebhookToken(id);
  const [keys, templates] = await Promise.all([listMessageKeys(), listWhatsappTemplates(id)]);
  const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL ?? '';
  const webhookUrl = webhookToken ? `${supabaseUrl}/functions/v1/rzp-webhook/${webhookToken}` : null;

  const razorpay = rows.find((r) => r.provider === 'razorpay');
  const others = rows.filter((r) => r.provider !== 'razorpay');
  const card = (row: (typeof rows)[number]) => (
    <CredentialForm
      key={row.provider}
      salonId={id}
      row={row}
      label={LABEL[row.provider]?.name ?? row.provider}
      blurb={LABEL[row.provider]?.what ?? ''}
    />
  );

  return (
    <ConsoleShell admin={admin} salon={salon} active="credentials">
      <h1>Payment keys · {salon.display_name}</h1>
      <p className="hint">
        The salon&rsquo;s own Razorpay keys, so customers pay the salon directly. Keys are saved
        encrypted and can never be shown again, only replaced. Only Crayora can set them; the
        salon owner cannot see or change them.
      </p>

      {razorpay && card(razorpay)}

      {webhookUrl && (
        <div className="card">
          <h2 style={{ marginTop: 0 }}>Razorpay webhook</h2>
          <p className="hint" style={{ marginTop: 0 }}>
            This tells the app when a customer&rsquo;s payment succeeds, so their wallet is topped
            up. Set it once in the salon&rsquo;s Razorpay dashboard:
          </p>
          <ol style={{ margin: '0 0 12px', paddingLeft: 20, lineHeight: 1.7 }}>
            <li>Open Razorpay, then Account &amp; Settings, then Webhooks, and add a new webhook.</li>
            <li>Paste the address below as the Webhook URL. It belongs to this salon only.</li>
            <li>Enter the same webhook secret you saved above.</li>
            <li>Tick the <strong>payment.captured</strong> event and save.</li>
          </ol>
          <CopyText value={webhookUrl} />
        </div>
      )}

      <details className="card">
        <summary style={{ cursor: 'pointer' }}>
          <strong>SMS and WhatsApp</strong>{' '}
          <span className="pill setup" style={{ marginLeft: 6 }}>Switched off</span>
          <span className="hint" style={{ display: 'block', margin: '6px 0 0', fontWeight: 400 }}>
            Reminders go out as free push notifications only. Paid SMS and WhatsApp are off for
            every salon, so nothing here is needed. Anything saved is kept for when they are
            switched back on.
          </span>
        </summary>
        <div style={{ marginTop: 16 }}>
          {others.map(card)}
          <MessagingForm
            salonId={id}
            messageCentral={rows.find((r) => r.provider === 'message_central')}
            whatsapp={rows.find((r) => r.provider === 'whatsapp')}
            keys={keys}
            templates={templates}
          />
        </div>
      </details>
    </ConsoleShell>
  );
}
