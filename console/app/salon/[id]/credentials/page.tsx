import Link from 'next/link';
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
import { ConsoleShell } from '@/app/shell';

export const dynamic = 'force-dynamic';

const LABEL: Record<string, { name: string; what: string }> = {
  razorpay: {
    name: 'Razorpay',
    what: "The salon's OWN account. Customer money settles there, never to Crayora.",
  },
  message_central: {
    name: 'Message Central',
    what: 'Optional, and only for SMS and WhatsApp reminders from the salon’s own account (off while the paid fallback is off). Login codes never use it: they all go out from Crayora’s 2Factor account.',
  },
  whatsapp: {
    name: 'WhatsApp Business',
    what: 'Sends through the salon’s Message Central account (WhatsApp Now). Its number, approval and templates are set under SMS and WhatsApp below. Pending approval never blocks activation.',
  },
  rcs: {
    name: 'RCS',
    what: 'Verified agent, carrier-dependent. Tried above WhatsApp when the handset supports it.',
  },
};

export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const admin = await requireAdmin();
  const salon = await getSalon(id);
  if (!salon) notFound();
  const rows = await listIntegrations(id);
  const webhookToken = await getWebhookToken(id);
  const [keys, templates] = await Promise.all([listMessageKeys(), listWhatsappTemplates(id)]);
  const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL ?? '';
  const webhookUrl = webhookToken
    ? `${supabaseUrl}/functions/v1/rzp-webhook/${webhookToken}`
    : null;

  return (
    <>

      <ConsoleShell admin={admin} salon={salon} active="credentials">
        <h1>Credentials — {salon.display_name}</h1>
        <p className="hint">
          Every message and every rupee moves through the salon’s own provider accounts. These are
          stored encrypted and are <strong>write-only</strong>: there is no screen, endpoint or
          database function that reads one back. Rotation replaces; it never reveals.{' '}
          <strong>Only Crayora can set or change these.</strong> The salon owner cannot see or
          change them anywhere in the app - the database refuses every path, and CI fails if one
          is ever added.
        </p>

        <div className="notice">
          <strong>Message Central is checked on save:</strong> the pair is verified with Message
          Central before it is stored - no SMS is sent - and shows <code>ok</code> if it passes.{' '}
          <strong>Razorpay, WhatsApp and RCS are not tested yet</strong>: they stay{' '}
          <code>untested</code> after a save until their Test connection is built. Nothing here
          pretends otherwise.
        </div>

        {webhookUrl && (
          <div className="card">
            <h2>This salon&rsquo;s Razorpay webhook URL</h2>
            <p className="hint" style={{ marginTop: 0 }}>
              Paste this into the salon&rsquo;s Razorpay dashboard (Settings &rarr; Webhooks),
              with the <code>payment.captured</code> event and the webhook secret you entered
              below. <strong>The URL is per salon</strong>: it is how a notification is tied to
              this salon without trusting anything in its body.
            </p>
            <p
              style={{
                fontFamily: 'ui-monospace, SFMono-Regular, Menlo, monospace',
                fontSize: 13,
                wordBreak: 'break-all',
                background: 'var(--bg-soft)',
                padding: 12,
                borderRadius: 6,
                margin: 0,
              }}
            >
              {webhookUrl}
            </p>
          </div>
        )}

        {rows.map((row) => (
          <CredentialForm
            key={row.provider}
            salonId={id}
            row={row}
            label={LABEL[row.provider]?.name ?? row.provider}
            blurb={LABEL[row.provider]?.what ?? ''}
          />
        ))}

        <MessagingForm
          salonId={id}
          messageCentral={rows.find((r) => r.provider === 'message_central')}
          whatsapp={rows.find((r) => r.provider === 'whatsapp')}
          keys={keys}
          templates={templates}
        />
      </ConsoleShell>
    </>
  );
}
