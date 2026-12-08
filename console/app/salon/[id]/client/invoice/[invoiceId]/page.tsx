import { notFound } from 'next/navigation';
import { requireAdmin } from '@/server/auth';
import { getInvoice } from '@/server/client-db';
import { formatPaise } from '@/lib/money';
import { ConsoleShell } from '@/app/shell';
import { PrintButton } from './print';

export const dynamic = 'force-dynamic';

/** Crayora's tax invoice to the salon, as issued: frozen, printable, never edited. */
export default async function Page({ params }: { params: Promise<{ id: string; invoiceId: string }> }) {
  const { id, invoiceId } = await params;
  const admin = await requireAdmin();
  const inv = await getInvoice(id, invoiceId);
  if (!inv) notFound();
  const s = inv.supplier ?? {};
  const b = inv.bill_to ?? {};
  const rate = inv.gst_rate_bp ? inv.gst_rate_bp / 100 : 18;
  const intra = Number(inv.igst_paise) === 0;
  // Without Crayora's GSTIN the invoice carries no tax lines and says nothing about GST.
  const tax = inv.kind === 'tax_invoice';
  const issued = new Date(inv.issued_at).toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'Asia/Kolkata' });

  return (
    <ConsoleShell admin={admin} salon={{ id, display_name: b.name ?? 'Salon' }} active="client">
      <div className="actions no-print" style={{ marginTop: 0 }}>
        <PrintButton />
      </div>
      <article className="card invoice">
        <header style={{ display: 'flex', justifyContent: 'space-between', gap: 24, flexWrap: 'wrap' }}>
          <div>
            <h1 style={{ margin: 0 }}>{tax ? 'Tax invoice' : 'Invoice'}</h1>
            <p className="hint" style={{ margin: '4px 0 0' }}>
              {inv.number} · {issued}
            </p>
          </div>
          <div style={{ textAlign: 'right' }}>
            <strong>{s.legal_name ?? 'Crayora'}</strong>
            <br />
            <small style={{ whiteSpace: 'pre-line' }}>{s.address ?? ''}</small>
            {s.gstin && (<><br /><small>GSTIN {s.gstin}</small></>)}
            {s.pan && (<><br /><small>PAN {s.pan}</small></>)}
          </div>
        </header>

        <section style={{ marginTop: 24 }}>
          <small className="hint">Billed to</small>
          <div>
            <strong>{b.legal_name ?? b.name}</strong>
            {b.legal_name && b.name && b.legal_name !== b.name && <> ({b.name})</>}
          </div>
          <small style={{ whiteSpace: 'pre-line' }}>{b.address ?? ''}</small>
          {b.gstin && (<><br /><small>GSTIN {b.gstin}</small></>)}
          {b.email && (<><br /><small>{b.email}</small></>)}
        </section>

        <table style={{ marginTop: 24 }}>
          <thead>
            <tr>
              <th style={{ textAlign: 'left' }}>Description</th>
              {tax && <th style={{ textAlign: 'left' }}>SAC</th>}
              <th style={{ textAlign: 'right' }}>Amount</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <td>{inv.description}</td>
              {tax && <td>{inv.sac ?? '998314'}</td>}
              <td className="money" style={{ textAlign: 'right' }}>{formatPaise(inv.taxable_paise)}</td>
            </tr>
            {!tax ? null : intra ? (
              <>
                <tr><td colSpan={2}>CGST @ {rate / 2}%</td><td className="money" style={{ textAlign: 'right' }}>{formatPaise(inv.cgst_paise)}</td></tr>
                <tr><td colSpan={2}>SGST @ {rate / 2}%</td><td className="money" style={{ textAlign: 'right' }}>{formatPaise(inv.sgst_paise)}</td></tr>
              </>
            ) : (
              <tr><td colSpan={2}>IGST @ {rate}%</td><td className="money" style={{ textAlign: 'right' }}>{formatPaise(inv.igst_paise)}</td></tr>
            )}
            <tr>
              <th colSpan={tax ? 2 : 1} style={{ textAlign: 'left' }}>Total (paid)</th>
              <th className="money" style={{ textAlign: 'right' }}>{formatPaise(inv.total_paise)}</th>
            </tr>
          </tbody>
        </table>
        <p className="hint" style={{ marginTop: 24 }}>
          {tax && 'Amount includes GST. '}This invoice was issued automatically when the payment was confirmed and cannot be changed;
          a correction is a credit note.
        </p>
      </article>
    </ConsoleShell>
  );
}
