import { describe, expect, it } from 'vitest';
import { attentionFor, worst, type ClientRow } from './attention';
import { waLink, waMessage, waNumber } from './whatsapp';

const now = new Date('2026-12-07T10:00:00+05:30');
const base: ClientRow = {
  id: 's1',
  display_name: 'Glow Studio',
  legal_name: 'Glow Studio LLP',
  join_code: 'CRAY-ABC234',
  status: 'active',
  city: 'Bhubaneswar',
  owner_name: 'Asha Rao',
  owner_phone: '9820011111',
  owner_email: 'asha@example.in',
  plan: 'growth',
  monthly_price_paise: 899900,
  billing: 'active',
  renews_at: '2027-01-07T00:00:00+05:30',
  paid_total_paise: 899900,
  last_paid_on: '2026-12-07',
  open_link: null,
  bank_status: 'verified',
  customers: 10,
  logins: 2,
  next_follow_up: null,
  last_contact_at: '2026-12-01T10:00:00+05:30',
  created_at: '2026-11-01T10:00:00+05:30',
};

describe('the glowing reminders', () => {
  it('a healthy client needs nothing', () => {
    expect(attentionFor(base, now)).toEqual([]);
    expect(worst(attentionFor(base, now))).toBeNull();
  });

  it('a read-only salon is RED, with an overdue message to send', () => {
    const a = attentionFor({ ...base, billing: 'grace' }, now);
    expect(worst(a)).toBe('red');
    expect(a[0]).toMatchObject({ key: 'overdue', whatsapp: 'overdue' });
  });

  it('a renewal within 7 days is YELLOW, and asks for a link when none is out', () => {
    const a = attentionFor({ ...base, renews_at: '2026-12-12T00:00:00+05:30' }, now);
    expect(worst(a)).toBe('yellow');
    expect(a[0]).toMatchObject({ key: 'renewal_due', whatsapp: 'payment_link' });
    const b = attentionFor({ ...base, renews_at: '2026-12-12T00:00:00+05:30', open_link: 'https://rzp.io/i/x' }, now);
    expect(b[0]?.whatsapp).toBe('renewal_due');
  });

  it('tomorrow is RED', () => {
    expect(worst(attentionFor({ ...base, renews_at: '2026-12-08T09:00:00+05:30' }, now))).toBe('red');
  });

  it('a failed bank check and a failed payment are RED', () => {
    expect(attentionFor({ ...base, bank_status: 'failed' }, now)[0]?.key).toBe('bank_failed');
    expect(attentionFor({ ...base, failed_payment_at: '2026-12-06T10:00:00+05:30' }, now)[0]?.key).toBe('payment_failed');
  });

  it('a follow-up is yellow on the day and red after it', () => {
    expect(attentionFor({ ...base, next_follow_up: '2026-12-07' }, now)[0]).toMatchObject({ level: 'yellow' });
    expect(attentionFor({ ...base, next_follow_up: '2026-12-05' }, now)[0]).toMatchObject({ level: 'red' });
  });

  it('a quiet month asks for a check-in', () => {
    expect(attentionFor({ ...base, last_contact_at: '2026-10-01T10:00:00+05:30' }, now)[0]?.key).toBe('check_in');
  });
});

describe('WhatsApp', () => {
  it('reads any way a number is written', () => {
    expect(waNumber('+91 98200 11111')).toBe('919820011111');
    expect(waNumber('09820011111')).toBe('919820011111');
    expect(waNumber('12345')).toBeNull();
  });

  it('the message carries every fact, and the link carries the message', () => {
    const t = waMessage('payment_link', { ownerName: 'Asha Rao', salonName: 'Glow Studio', plan: 'growth', amountPaise: 899900, payUrl: 'https://rzp.io/i/x' });
    expect(t).toContain('Hi Asha');
    expect(t).toContain('₹8,999');
    expect(t).toContain('https://rzp.io/i/x');
    expect(t).toContain('invoice');
    expect(waLink('9820011111', t)).toMatch(/^https:\/\/api\.whatsapp\.com\/send\?phone=919820011111&text=/);
    // Emoji survive as UTF-8 percent-escapes - and no wa.me redirect eats them.
    const link = waLink('9820011111', 'Namaste 🙏 🎉')!;
    expect(new URL(link).searchParams.get('text')).toBe('Namaste 🙏 🎉');
    expect(link).not.toContain('wa.me');
  });

  it('Hinglish greets with respect, and drops a line it has no fact for', () => {
    const t = waMessage('renewal_due', { ownerName: 'Asha', salonName: 'Glow' }, 'hinglish');
    expect(t).toMatch(/^Namaste Asha ji/);
    expect(t).not.toMatch(/Amount|undefined|null/);
  });
});
