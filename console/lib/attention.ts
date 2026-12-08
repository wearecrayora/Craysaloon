/**
 * What needs a person today, per client - the console's glowing reminders.
 *
 *   red    something is wrong NOW: the salon is read-only, a payment failed,
 *          a bank check failed, a promised call is overdue
 *   yellow something is due SOON: a renewal within 7 days, a salon waiting to
 *          be switched on, a bank account nobody has checked
 *
 * Each item names the one action that clears it - most often a WhatsApp
 * message with the details already written (lib/whatsapp.ts). Pure: the
 * client list in, the reminders out, so the rules are tested (attention.test.ts).
 */

import type { WaTemplate } from './whatsapp';

export type ClientRow = {
  id: string;
  display_name: string;
  legal_name: string | null;
  join_code: string | null;
  status: string;
  city: string | null;
  owner_name: string | null;
  owner_phone: string | null;
  owner_email: string | null;
  plan: string | null;
  monthly_price_paise: number | string | null;
  /** 0138 */
  billing_cycle?: 'monthly' | 'yearly' | null;
  renewal_paise?: number | string | null;
  billing: 'unbilled' | 'active' | 'grace' | 'suspended' | 'purge_due' | string;
  renews_at: string | null;
  paid_total_paise: number | string;
  last_paid_on: string | null;
  open_link: string | null;
  bank_status: 'unverified' | 'pending' | 'verified' | 'failed' | null;
  customers: number;
  logins: number;
  next_follow_up: string | null;
  last_contact_at: string | null;
  created_at: string;
  /** From Crayora's Razorpay log: the last failed payment in 14 days. */
  failed_payment_at?: string | null;
};

export type Level = 'red' | 'yellow';

export type Attention = {
  level: Level;
  key: string;
  title: string;
  detail: string;
  /** The message that clears it, if a message does. */
  whatsapp?: WaTemplate;
  /** Or the page where it is cleared. */
  href?: string;
};

const DAY = 86_400_000;

function days(from: Date, iso: string | null): number | null {
  if (!iso) return null;
  const t = new Date(iso).getTime();
  return Number.isNaN(t) ? null : Math.ceil((t - from.getTime()) / DAY);
}

function ymd(d: Date): string {
  return d.toLocaleDateString('en-CA', { timeZone: 'Asia/Kolkata' });
}

export function attentionFor(c: ClientRow, now: Date = new Date()): Attention[] {
  const out: Attention[] = [];
  const client = `/salon/${c.id}/client`;
  const today = ymd(now);

  // ---- red ---------------------------------------------------------------
  if (c.billing === 'grace' || c.billing === 'suspended' || c.billing === 'purge_due') {
    out.push({
      level: 'red',
      key: 'overdue',
      title: c.billing === 'grace' ? 'Payment overdue - app is read-only' : c.billing === 'suspended' ? 'Suspended for non-payment' : 'Purge is due',
      detail: c.open_link ? 'A payment link is out. Remind them on WhatsApp.' : 'Send a payment link on WhatsApp.',
      whatsapp: 'overdue',
    });
  }
  if (c.failed_payment_at && (days(now, c.failed_payment_at) ?? -99) > -14) {
    out.push({
      level: 'red',
      key: 'payment_failed',
      title: 'A payment failed',
      detail: 'Their last attempt did not go through. Send a fresh link.',
      whatsapp: 'payment_failed',
    });
  }
  if (c.bank_status === 'failed') {
    out.push({
      level: 'red',
      key: 'bank_failed',
      title: 'Bank check failed',
      detail: 'Ask for a cancelled cheque, then verify by hand.',
      whatsapp: 'bank_check',
      href: client,
    });
  }
  const due = days(now, c.renews_at);
  if (c.billing === 'active' && due !== null && due <= 1 && due >= 0) {
    out.push({
      level: 'red',
      key: 'renews_tomorrow',
      title: due === 0 ? 'Renews today' : 'Renews tomorrow',
      detail: c.open_link ? 'Link is out - one more reminder.' : 'No payment link yet.',
      whatsapp: c.open_link ? 'renewal_due' : 'payment_link',
    });
  }
  if (c.next_follow_up && c.next_follow_up < today) {
    out.push({ level: 'red', key: 'follow_up_overdue', title: 'Follow-up overdue', detail: `Was due ${c.next_follow_up}.`, href: client });
  }

  // ---- yellow ------------------------------------------------------------
  if (c.billing === 'active' && due !== null && due > 1 && due <= 7) {
    out.push({
      level: 'yellow',
      key: 'renewal_due',
      title: `Renews in ${due} days`,
      detail: c.open_link ? 'Link is out.' : 'Send a payment reminder with a link.',
      whatsapp: c.open_link ? 'renewal_due' : 'payment_link',
    });
  }
  if (c.status === 'setup') {
    out.push({
      level: 'yellow',
      key: 'setup',
      title: 'Waiting to go live',
      detail: 'Check the setup list, then switch it on.',
      href: `/salon/${c.id}`,
      whatsapp: 'setup_pending',
    });
  }
  if (c.bank_status === null || c.bank_status === 'unverified') {
    out.push({
      level: 'yellow',
      key: 'bank_unverified',
      title: c.bank_status === null ? 'No bank account on file' : 'Bank account not verified',
      detail: 'Verify it with Razorpay or by hand.',
      href: client,
    });
  }
  if (c.next_follow_up && c.next_follow_up === today) {
    out.push({ level: 'yellow', key: 'follow_up_today', title: 'Follow-up today', detail: 'You promised a call.', href: client });
  }
  const quiet = c.last_contact_at ? days(now, c.last_contact_at) : null;
  if (c.status === 'active' && c.billing === 'active' && (quiet === null ? (days(now, c.created_at) ?? 0) < -30 : quiet < -30)) {
    out.push({ level: 'yellow', key: 'check_in', title: 'No contact for 30 days', detail: 'A quick check-in keeps them.', whatsapp: 'check_in' });
  }

  return out;
}

/** Red first, then yellow; within a level, the order above. */
export function worst(items: Attention[]): Level | null {
  if (items.some((i) => i.level === 'red')) return 'red';
  if (items.some((i) => i.level === 'yellow')) return 'yellow';
  return null;
}
