import { requireAdmin } from '@/server/auth';
import { getPlatformSettings } from '@/server/client-db';
import { ConsoleShell } from '@/app/shell';
import { SettingsForm } from './form';

export const dynamic = 'force-dynamic';

/** Crayora's own details, printed on every invoice to a salon. Only a super admin changes them. */
export default async function Page() {
  const admin = await requireAdmin();
  const settings = await getPlatformSettings();
  const missing = !settings.crayora_gstin || !settings.crayora_address || !settings.crayora_state_code;
  return (
    <ConsoleShell admin={admin} active="settings">
      <h1>Invoice settings</h1>
      <p className="hint">
        Crayora&rsquo;s details on the tax invoice each salon gets when it pays. A new value applies to the next invoice;
        issued invoices keep what they were issued with.
      </p>
      {missing && (
        <div className="attn yellow" role="status">
          <div className="attn-dot" aria-hidden />
          <div className="attn-body">
            <div className="attn-title">Invoices are missing Crayora&rsquo;s GSTIN, address or state code</div>
            <div className="attn-detail">Fill these in so the next invoice is complete. The state code decides CGST+SGST or IGST.</div>
          </div>
        </div>
      )}
      <SettingsForm settings={settings} canEdit={admin.isSuper} />
    </ConsoleShell>
  );
}
