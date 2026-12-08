// node --test supabase/functions/_shared/emails.test.ts
//
// The platform's emails (0124). Every kind the database can queue must have
// words, and nothing an applicant typed may reach the HTML unescaped.

import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

import { render, rupees, prettyPhone } from './emails.ts';

const p = {
  owner_name: 'Asha <b>Rao</b>',
  owner_phone: '9820011111',
  owner_email: 'asha@example.in',
  city: 'Bhubaneswar',
  salon_name: 'Glow <script>alert(1)</script> Studio',
  plan: 'pro',
  amount_paise: 999900,
  join_code: 'CRAY-ABC234',
  salon_id: '00000000-0000-4000-8000-000000000001',
  application_id: '00000000-0000-4000-8000-000000000002',
  keys: 'test',
  mode: 'live',
  error: 'provision_application: incomplete (hours)',
  note: 'Your Razorpay keys failed.\nPlease enter them again.',
  step: 2,
  stage: 'wizard',
  missing: ['hours', 'services'],
  unsubscribe_token: '11111111-2222-4000-8000-333333333333',
  keys_added: false,
};

test('every kind the migration queues has a template', () => {
  const sql = readFileSync(new URL('../../migrations/0124_owner_accounts_leads_mail.sql', import.meta.url), 'utf8');
  const kinds = new Set([...sql.matchAll(/mail_(?:enqueue|admins)\('((?:admin|owner)_[a-z_]+)'/g)].map((m) => m[1]));
  assert.equal(kinds.size, 8, `found ${[...kinds].join(', ')}`);
  for (const k of kinds) {
    const r = render(k, p);
    assert.ok(r.subject && r.text && r.html, k);
  }
});

test('nothing typed into the form reaches the HTML unescaped', () => {
  for (const k of ['admin_new_lead', 'admin_review', 'owner_received', 'owner_reminder', 'owner_note', 'owner_live']) {
    const { html } = render(k, p);
    assert.ok(!html.includes('<script>'), k);
    assert.ok(!html.includes('<b>Rao</b>'), k);
  }
});

test('a reminder carries its way out, in the body and the header', () => {
  const r = render('owner_reminder', p);
  assert.equal(r.unsubscribeUrl, 'https://craysalon.app/unsubscribe?t=11111111-2222-4000-8000-333333333333');
  assert.ok(r.html.includes('unsubscribe?t=11111111'));
  assert.ok(r.text.includes('unsubscribe?t=11111111'));
});

test('the third reminder says it is the last', () => {
  assert.match(render('owner_reminder', { ...p, step: 3 }).subject, /^Last reminder/);
});

test('test keys are called out to Crayora before go-live', () => {
  assert.match(render('admin_review', p).html, /TEST keys/);
});

test('money in Indian grouping, phones as people read them', () => {
  assert.equal(rupees(12050000), '₹1,20,500');
  assert.equal(rupees(999900), '₹9,999');
  assert.equal(prettyPhone('9820011111'), '+91 98200 11111');
});

test('an unknown kind throws, so the mailer marks it for a person', () => {
  assert.throws(() => render('owner_unknown', p));
});

// 0131-0132: the client records' emails - to owners, staff, Crayora, and a
// salon's own customers.
const erp = {
  ...p,
  staff_name: 'Ravi <i>K</i>',
  role: 'staff',
  phone_last4: '1111',
  notice: 'grace_started',
  renews_at: '2027-01-10T00:00:00+05:30',
  window: '7',
  pay_url: 'https://rzp.io/i/abc',
  last4: '9012',
  ifsc: 'HDFC0001234',
  bank_name: 'HDFC Bank',
  holder_name: 'Glow Studio',
  registered_name: 'GLOW STUDIO',
  reason: 'name differs',
  event: 'payment.dispute.created',
  months: 1,
  period_start: '2026-12-10T00:00:00+05:30',
  period_end: '2027-01-10T00:00:00+05:30',
  reference: 'razorpay:pay_X',
  invoice: {
    kind: 'tax_invoice', number: 'CRY/2627/00001', issued_at: '2026-12-07T10:00:00Z',
    description: 'Cray Salon Pro plan - 1 month', sac: '998314', gst_rate_bp: 1800,
    total_paise: 118000, taxable_paise: 100000, cgst_paise: 9000, sgst_paise: 9000, igst_paise: 0,
    supplier: { name: 'Crayora Technologies', gstin: '21AAAAA0000A1Z5' },
    bill_to: { name: 'Glow <b>Ltd</b>', gstin: '21ABCDE1234F1Z5' },
  },
  number: 'RCT/2627/00007',
  paid_paise: 100000,
  bonus_paise: 10000,
  balance_paise: 120000,
  issued_at: '2026-12-07T10:00:00Z',
  legal_name: 'Glow Studio LLP',
  salon_email: 'hello@glow.example',
  kind: 'tax_invoice',
  lines: [{ kind: 'service', name: 'Haircut <b>', price_paise: 50000 }],
  total_paise: 59000,
  taxable_paise: 50000,
  cgst_paise: 4500,
  sgst_paise: 4500,
  gst_rate_bp: 1800,
  gstin: '21ABCDE1234F1Z5',
};

test('every kind 0131 and 0132 queue has a template', () => {
  const kinds = new Set<string>();
  for (const f of ['0131_client_records.sql', '0132_tax_ids_documents_by_email.sql']) {
    const sql = readFileSync(new URL(`../../migrations/${f}`, import.meta.url), 'utf8');
    for (const m of sql.matchAll(/mail_(?:salon|owner|admins_salon|staff|enqueue|admins)\('((?:admin|owner|staff|customer)_[a-z_]+)'/g)) {
      kinds.add(m[1]);
    }
    // bank_mail builds its kinds: 'owner_' || 'bank_verified'
    if (/'bank_verified'/.test(sql)) {
      ['owner_bank_verified', 'owner_bank_failed', 'admin_bank_verified', 'admin_bank_failed'].forEach((k) => kinds.add(k));
    }
  }
  assert.ok(kinds.size >= 20, `found only ${[...kinds].join(', ')}`);
  for (const k of kinds) {
    const r = render(k, erp);
    assert.ok(r.subject && r.text && r.html, k);
    assert.ok(!/<script|<b>Ltd|<i>K|Haircut <b>/.test(r.html), `${k} leaks unescaped input`);
  }
});

test('a customer\'s email comes from the SALON - never the product\'s name', () => {
  for (const k of ['customer_receipt', 'customer_invoice']) {
    const r = render(k, erp);
    assert.equal(r.fromName, erp.salon_name, k);
    assert.equal(r.replyTo, 'hello@glow.example', k);
    assert.ok(!/cray ?salon|crayora/i.test(r.subject + r.text + r.html), `${k} names the product`);
  }
});

test('a wallet top-up is a RECEIPT, never called an invoice', () => {
  const r = render('customer_receipt', erp);
  assert.match(r.subject, /^Receipt /);
  assert.ok(!/tax invoice/i.test(r.subject + r.html.replace(/tax invoice comes with/i, '')));
});

test('Crayora\'s invoice shows the GST split', () => {
  const r = render('owner_invoice', erp);
  assert.match(r.html, /TAX INVOICE/);
  assert.match(r.html, /CGST @ 9%/);
  assert.match(r.text, /Total: ₹1,180/);
});

test('Crayora\'s plain invoice says nothing about GST at all (8 Dec 2026)', () => {
  const inv = {
    ...erp.invoice,
    kind: 'invoice', number: 'CRY/2627/00002', gst_rate_bp: 0,
    total_paise: 100000, taxable_paise: 100000, cgst_paise: 0, sgst_paise: 0, igst_paise: 0,
    supplier: { name: 'Crayora Technologies' },
  };
  const r = render('owner_invoice', { ...erp, invoice: inv });
  assert.ok(!/GST|SAC|registered/i.test(r.html.replace(/GSTIN 21ABCDE1234F1Z5/g, '')), 'no GST wording');
  assert.ok(!/GST|SAC|registered/i.test(r.text.replace(/GSTIN 21ABCDE1234F1Z5/g, '')), 'no GST wording');
  assert.match(r.text, /Total: ₹1,000/);
});

test('a renewal reminder carries the payment link when there is one', () => {
  assert.match(render('owner_renewal_due', erp).html, /https:\/\/rzp\.io\/i\/abc/);
  assert.match(render('owner_renewal_due', { ...erp, pay_url: null }).text, /send you a payment link/);
});

test('0138: the review email says yearly, and names the code and what it gave', () => {
  const r = render('admin_review', {
    ...p,
    cycle: 'yearly',
    amount_paise: 5399400,
    coupon_code: 'HALF-ONCE',
    coupon: { kind: 'percent', percent_bp: 5000 },
    paid_until: '2027-12-08T10:00:00Z',
  });
  assert.match(r.html, /Yearly/);
  assert.match(r.html, /HALF-ONCE - 50% off/);
  assert.match(r.html, /paid for a year/);
});

test('0138: a trial is called a trial, and a yearly renewal is a year', () => {
  assert.match(render('owner_received', { ...p, trial_days: 14, coupon_code: 'TRIAL14' }).html, /a 14-day trial/);
  assert.match(render('owner_renewal_due', { ...p, renews_at: '2027-12-08', amount_paise: 10798900, cycle: 'yearly' }).text, /₹1,07,989 a year/);
  assert.match(render('owner_renewal_due', { ...p, renews_at: '2027-12-08', amount_paise: 999900 }).text, /₹9,999 a month/);
});
