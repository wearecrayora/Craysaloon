'use server';

import { revalidatePath } from 'next/cache';
import { requireAdmin } from '@/server/auth';
import { parseRupees } from '@/lib/money';
import { scrub } from '@/lib/scrub';
import { WA_LABELS, WA_TEMPLATES, type WaTemplate } from '@/lib/whatsapp';
import {
  addClientNote,
  bankValidationBegin,
  bankValidationId,
  bankValidationRecord,
  bankValidationResult,
  closeClientFollowUp,
  getLink,
  paymentLinkCancelled,
  paymentLinkCreated,
  paymentLinkPrepare,
  paymentLinkSync,
  revealBankAccount,
  setBankAccount,
  setLoginEmail,
  setPlatformSetting,
  setSalonTaxIds,
  verifyBankManually,
} from '@/server/client-db';
import {
  cancelPaymentLink,
  createPaymentLink,
  crayoraCreds,
  fetchPayment,
  fetchPaymentLink,
  fetchValidation,
  startPennyDrop,
} from '@/server/razorpay';

/**
 * The client records' actions (0131). Each calls requireAdmin() first and
 * passes the operator into an audited app_admin function.
 */

export type ClientState = { error?: string; ok?: string; url?: string; revealed?: string };

const UUID = /^[0-9a-f-]{36}$/i;
const SITE = process.env.SITE_URL || 'https://craysalon.app';

function message(e: unknown): string {
  const raw = e instanceof Error ? e.message : String(e);
  const m = /app_admin: (.+)/s.exec(raw);
  if (m?.[1]) return m[1].trim();
  const ref = crypto.randomUUID().slice(0, 8);
  console.error(`client action failed [ref ${ref}]: ${scrub(raw.slice(0, 500))}`);
  return `Something went wrong (ref ${ref}). Nothing was changed.`;
}

function done(salonId: string) {
  revalidatePath(`/salon/${salonId}/client`);
  revalidatePath('/clients');
  revalidatePath('/');
}

export async function clientNoteAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  const kind = String(form.get('kind') ?? 'note');
  const body = String(form.get('body') ?? '').trim();
  const follow = String(form.get('followUpOn') ?? '').trim() || null;
  if (!UUID.test(salonId)) return { error: 'Unknown salon.' };
  if (!['note', 'call', 'whatsapp', 'email', 'meeting', 'payment_followup'].includes(kind)) return { error: 'Choose what it was.' };
  if (body.length < 2) return { error: 'Write what happened.' };
  if (body.length > 4000) return { error: 'Keep it under 4,000 characters.' };
  try {
    await addClientNote(admin.id, salonId, kind, body, follow);
    done(salonId);
    return { ok: follow ? `Saved. Reminder set for ${follow}.` : 'Saved.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function closeFollowUpAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  const noteId = String(form.get('noteId') ?? '');
  if (!/^\d+$/.test(noteId)) return { error: 'Unknown note.' };
  try {
    await closeClientFollowUp(admin.id, noteId);
    done(salonId);
    return { ok: 'Done.' };
  } catch (e) {
    return { error: message(e) };
  }
}

/** The operator opened a WhatsApp message: recorded on the client, so the next person knows. */
export async function logWhatsappAction(salonId: string, template: string): Promise<void> {
  const admin = await requireAdmin();
  if (!UUID.test(salonId)) return;
  const label = (WA_TEMPLATES as readonly string[]).includes(template) ? WA_LABELS[template as WaTemplate] : 'Custom message';
  try {
    await addClientNote(admin.id, salonId, 'whatsapp', `WhatsApp opened: ${label}`, null);
    done(salonId);
  } catch {
    // The message still goes; only its note was lost.
  }
}

export async function createLinkAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  const amount = parseRupees(String(form.get('amount') ?? ''));
  const months = Number(form.get('months') ?? 1);
  const days = Number(form.get('expireDays') ?? 7);
  const description = String(form.get('description') ?? '').trim();
  if (!UUID.test(salonId)) return { error: 'Unknown salon.' };
  if (amount === null || amount < 100) return { error: 'Enter the amount, at least ₹1.' };
  if (!Number.isInteger(months) || months < 1 || months > 24) return { error: 'A link covers 1 to 24 months.' };
  if (!Number.isInteger(days) || days < 1 || days > 30) return { error: 'A link works for 1 to 30 days.' };
  const creds = crayoraCreds();
  if (!creds) return { error: "Crayora's Razorpay keys are not set on the console (CRAYORA_RAZORPAY_KEY_ID / _SECRET)." };

  try {
    const prep = await paymentLinkPrepare(admin.id, salonId, amount, months, description);
    const made = await createPaymentLink(creds, {
      amountPaise: amount,
      description: description || `Cray Salon subscription - ${prep.salon_name} - ${months} month${months > 1 ? 's' : ''}`,
      referenceId: prep.link_row_id,
      salonId,
      customer: { name: prep.owner_name, contact: prep.owner_phone, email: prep.owner_email },
      expireDays: days,
      callbackUrl: `${SITE}/paid`,
    });
    if (!made.ok) {
      await paymentLinkCreated(admin.id, prep.link_row_id, { rzpLinkId: null, shortUrl: null, expireBy: null, failure: made.description });
      done(salonId);
      return { error: `Razorpay refused: ${made.description}` };
    }
    await paymentLinkCreated(admin.id, prep.link_row_id, {
      rzpLinkId: made.body.id,
      shortUrl: made.body.short_url,
      expireBy: made.body.expire_by ? new Date(made.body.expire_by * 1000).toISOString() : null,
      failure: null,
    });
    done(salonId);
    return { ok: 'Link created and emailed to the owner. Send it on WhatsApp too.', url: made.body.short_url };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function cancelLinkAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const linkId = String(form.get('linkId') ?? '');
  const link = UUID.test(linkId) ? await getLink(linkId) : null;
  if (!link) return { error: 'Unknown link.' };
  const creds = crayoraCreds();
  try {
    if (creds && link.rzp_link_id) {
      const r = await cancelPaymentLink(creds, link.rzp_link_id);
      if (!r.ok && r.status !== 400) return { error: `Razorpay refused: ${r.description}` };
    }
    await paymentLinkCancelled(admin.id, linkId);
    done(link.salon_id);
    return { ok: 'Cancelled. It can no longer be paid.' };
  } catch (e) {
    return { error: message(e) };
  }
}

/** "Check with Razorpay": for when the webhook is late or was missed. */
export async function syncLinkAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const linkId = String(form.get('linkId') ?? '');
  const link = UUID.test(linkId) ? await getLink(linkId) : null;
  if (!link?.rzp_link_id) return { error: 'This link was never created at Razorpay.' };
  const creds = crayoraCreds();
  if (!creds) return { error: "Crayora's Razorpay keys are not set on the console." };
  const live = await fetchPaymentLink(creds, link.rzp_link_id);
  if (!live.ok) return { error: `Razorpay: ${live.description}` };
  if (live.body.status !== 'paid') return { ok: `Razorpay says: ${live.body.status}. Nothing to record yet.` };
  const pay = (live.body.payments ?? []).find((p) => p.status === 'captured') ?? live.body.payments?.[0];
  if (!pay) return { error: 'Razorpay says paid but lists no payment. Look in the Razorpay dashboard.' };
  const p = await fetchPayment(creds, pay.payment_id);
  if (!p.ok || p.body.status !== 'captured') return { error: 'The payment is not captured yet.' };
  try {
    const r = await paymentLinkSync(admin.id, linkId, pay.payment_id, p.body.amount);
    done(link.salon_id);
    if (!r.ok) return { error: `Not recorded: ${r.reason}` };
    return { ok: r.already ? 'Already recorded.' : 'Payment recorded. The period is extended and the invoice is on its way to the owner.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function bankSaveAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  const b = {
    holder: String(form.get('holder') ?? '').trim(),
    account: String(form.get('account') ?? '').replace(/\s+/g, ''),
    ifsc: String(form.get('ifsc') ?? '').trim().toUpperCase(),
    type: String(form.get('type') ?? 'current'),
    bankName: String(form.get('bankName') ?? '').trim(),
    branch: String(form.get('branch') ?? '').trim(),
    reason: String(form.get('reason') ?? '').trim(),
  };
  if (!UUID.test(salonId)) return { error: 'Unknown salon.' };
  if (b.holder.length < 2) return { error: 'Enter the account holder name, as the bank has it.' };
  if (!/^[0-9]{9,18}$/.test(b.account)) return { error: 'An account number is 9 to 18 digits.' };
  if (!/^[A-Z]{4}0[A-Z0-9]{6}$/.test(b.ifsc)) return { error: 'That is not an IFSC (like HDFC0001234).' };
  if (!b.reason) return { error: 'Say where these details came from (a cheque, the owner on a call).' };
  try {
    await setBankAccount(admin.id, salonId, b);
    done(salonId);
    return { ok: 'Saved. It starts unverified - verify it next.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function bankManualAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  const how = String(form.get('how') ?? '').trim();
  if (how.length < 5) return { error: 'Say how you checked it (a cancelled cheque, a bank statement).' };
  try {
    await verifyBankManually(admin.id, salonId, how);
    done(salonId);
    return { ok: 'Marked verified.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function bankPennyDropAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  const creds = crayoraCreds();
  const xAccount = process.env.RAZORPAYX_ACCOUNT_NUMBER?.trim();
  try {
    const b = await bankValidationBegin(admin.id, salonId);
    if (!b.ok) {
      const why: Record<string, string> = {
        already_verified: 'Already verified.',
        in_progress: 'A check is already running. Use "Check result".',
        too_many: 'Five checks already - verify by hand.',
        not_found: 'Save a bank account first.',
      };
      return { error: why[b.reason ?? ''] ?? 'Could not start the check.' };
    }
    if (!creds || !xAccount) {
      await bankValidationRecord(admin.id, salonId, { unavailable: 'RazorpayX is not set up (RAZORPAYX_ACCOUNT_NUMBER) - verify by hand' });
      done(salonId);
      return { error: 'RazorpayX is not set up yet. Verify this account by hand.' };
    }
    const r = await startPennyDrop(creds, xAccount, b);
    if (!r.ok) {
      await bankValidationRecord(admin.id, salonId, { unavailable: r.reason });
      done(salonId);
      return { error: r.reason };
    }
    await bankValidationRecord(admin.id, salonId, { contactId: r.contactId, fundAccountId: r.fundAccountId, validationId: r.validationId });
    done(salonId);
    return { ok: 'Re 1 sent. The bank usually answers within a minute - the result also arrives by itself.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function bankCheckAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  const creds = crayoraCreds();
  const id = await bankValidationId(salonId);
  if (!id) return { ok: 'No check is running.' };
  if (!creds) return { error: "Crayora's Razorpay keys are not set on the console." };
  const v = await fetchValidation(creds, id);
  if (!v) return { error: 'Razorpay did not answer. Try again in a minute.' };
  try {
    await bankValidationResult(admin.id, id, v);
    done(salonId);
    return { ok: v.status === 'completed' || v.status === 'failed' ? 'Result recorded.' : 'Still waiting for the bank.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function revealBankAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  if (!admin.isSuper) return { error: 'Only a super admin sees the full number.' };
  const salonId = String(form.get('salonId') ?? '');
  const reason = String(form.get('reason') ?? '').trim();
  if (reason.length < 5) return { error: 'Say why you need the full number. It is recorded.' };
  try {
    return { revealed: await revealBankAccount(admin.id, salonId, reason), ok: 'Shown once. This view is in the audit log.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function taxIdsAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  try {
    await setSalonTaxIds(
      admin.id,
      salonId,
      String(form.get('pan') ?? ''),
      String(form.get('tan') ?? ''),
      String(form.get('udyam') ?? ''),
    );
    done(salonId);
    return { ok: 'Saved.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function loginEmailAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  const salonId = String(form.get('salonId') ?? '');
  const userId = String(form.get('userId') ?? '');
  const email = String(form.get('email') ?? '').trim();
  if (email && !/^[^@\s<>,;]+@[^@\s<>,;]+\.[a-z]{2,}$/i.test(email)) return { error: 'Not a valid email.' };
  try {
    await setLoginEmail(admin.id, userId, email);
    done(salonId);
    revalidatePath(`/salon/${salonId}/logins`);
    return { ok: email ? 'Saved. They get emails about their salon from now on.' : 'Removed.' };
  } catch (e) {
    return { error: message(e) };
  }
}

export async function platformSettingsAction(_p: ClientState, form: FormData): Promise<ClientState> {
  const admin = await requireAdmin();
  if (!admin.isSuper) return { error: "Only a super admin changes Crayora's invoice details." };
  const keys = [
    'crayora_legal_name', 'crayora_address', 'crayora_state', 'crayora_state_code', 'crayora_gstin',
    'crayora_pan', 'crayora_email', 'crayora_phone', 'crayora_gst_rate_bp', 'crayora_sac',
  ];
  try {
    for (const k of keys) {
      if (form.has(k)) await setPlatformSetting(admin.id, k, String(form.get(k) ?? '').trim());
    }
    revalidatePath('/settings');
    return { ok: 'Saved. The next invoice uses these details.' };
  } catch (e) {
    return { error: message(e) };
  }
}
