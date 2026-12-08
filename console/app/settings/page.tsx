import { requireAdmin } from '@/server/auth';
import { getPlatformSettings } from '@/server/client-db';
import { ConsoleShell } from '@/app/shell';
import { SettingsForm } from './form';

export const dynamic = 'force-dynamic';

/** Crayora's own details, printed on every invoice to a salon. Only a super admin changes them. */
export default async function Page() {
  const admin = await requireAdmin();
  const settings = await getPlatformSettings();
  // GSTIN and the GST fields are optional: Crayora is not GST-registered (8 Dec 2026), and an
  // invoice without a GSTIN carries no tax lines and no GST wording. Only name and address are needed.
  const missing = !settings.crayora_legal_name || !settings.crayora_address;
  return (
    <ConsoleShell admin={admin} active="settings">
      <h1>Invoice settings</h1>
      <p className="hint">
        Crayora&rsquo;s details on the invoice each salon gets when it pays. A new value applies to the next invoice;
        issued invoices keep what they were issued with.
      </p>
      {missing && (
        <div className="attn yellow" role="status">
          <div className="attn-dot" aria-hidden />
          <div className="attn-body">
            <div className="attn-title">Invoices are missing Crayora&rsquo;s legal name or address</div>
            <div className="attn-detail">Fill these in so the next invoice is complete. Leave the GST fields empty until Crayora registers for GST.</div>
          </div>
        </div>
      )}
      <SettingsForm settings={settings} canEdit={admin.isSuper} />
    </ConsoleShell>
  );
}
