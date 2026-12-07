import { test } from 'node:test';
import assert from 'node:assert/strict';
import { IFSC, nameScore, readValidation, unavailableReason } from './bank.ts';

test('an IFSC is four letters, a zero, six more', () => {
  assert.ok(IFSC.test('HDFC0001234'));
  assert.ok(!IFSC.test('HDFC1001234'));
  assert.ok(!IFSC.test('hdfc0001234'));
});

test('the same name scores 100, whatever the order and the titles', () => {
  assert.equal(nameScore('Asha Rao', 'ASHA RAO'), 100);
  assert.equal(nameScore('Asha Rao', 'RAO ASHA'), 100);
  assert.equal(nameScore('Mrs. Asha Rao', 'ASHA RAO'), 100);
  assert.equal(nameScore('Glow Salon Pvt Ltd', 'M/S GLOW SALON PRIVATE LIMITED'), 100);
});

test('an initial counts for most of a word - a low score goes to a person, not a refusal', () => {
  assert.ok(nameScore('Asha Rao', 'ASHA R') >= 60);
});

test('a different person scores low', () => {
  assert.ok(nameScore('Asha Rao', 'RAVI KUMAR') < 60);
  assert.equal(nameScore('', 'RAVI KUMAR'), 0);
});

test('Razorpay\'s own score wins over ours', () => {
  const r = readValidation(
    { status: 'completed', results: { account_status: 'active', registered_name: 'RAVI', name_match_score: 91 } },
    'Asha Rao',
  );
  assert.equal(r.score, 91);
  assert.equal(r.accountStatus, 'active');
});

test('without one, ours is used', () => {
  const r = readValidation({ status: 'completed', results: { account_status: 'active', registered_name: 'ASHA RAO' } }, 'Asha Rao');
  assert.equal(r.score, 100);
});

test('the reasons say what to do', () => {
  assert.match(unavailableReason(403, 'BAD_REQUEST_ERROR'), /by hand/);
  assert.match(unavailableReason(400, 'INSUFFICIENT_BALANCE'), /top it up/);
  assert.match(unavailableReason(0, 'unreachable'), /try again/);
});
