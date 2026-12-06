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
  assert.equal(r.unsubscribeUrl, 'https://craysalon.crayoratech.workers.dev/unsubscribe?t=11111111-2222-4000-8000-333333333333');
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
