// node --test supabase/functions/_shared/two-factor.test.ts
//
// PRD 20 / CLAUDE.md rule 16: no code templates, brands or validates the OTP
// message - it is 2Factor's. And ADR-42: 2Factor generates and verifies the
// code; we never hold it. These pin both.

import { test } from 'node:test';
import assert from 'node:assert/strict';

import { otpSendPath, otpVerifyPath, readVerify } from './two-factor.ts';

const creds = { apiKey: 'c0ffee00-0000-4000-8000-000000000000', template: 'OTP1' };

test('the send is AUTOGEN with a template NAME - no message, no code, no sender', () => {
  const p = otpSendPath(creds, '9812345678');
  assert.equal(p, '/API/V1/c0ffee00-0000-4000-8000-000000000000/SMS/9812345678/AUTOGEN/OTP1');
  assert.doesNotMatch(p, /\?/, 'no query string: nothing can ride along with the send');
});

test('never AUTOGEN2 - it returns the code to us', () => {
  assert.doesNotMatch(otpSendPath(creds, '9812345678'), /AUTOGEN[0-9]/);
});

test('a custom template cannot smuggle a path or text', () => {
  assert.throws(() => otpSendPath({ ...creds, template: 'OTP1/../X' }, '9812345678'));
  assert.throws(() => otpSendPath({ ...creds, template: 'Your code is 123' }, '9812345678'));
});

test('only a 10-digit Indian mobile is sent - 2Factor expects exactly 10', () => {
  assert.throws(() => otpSendPath(creds, '919812345678'));
  assert.throws(() => otpSendPath(creds, '1234567890'));
  assert.throws(() => otpSendPath(creds, '98123'));
});

test('verify carries only digits and the session id 2Factor gave us', () => {
  assert.equal(
    otpVerifyPath(creds, 'a1b2-c3', '123456'),
    '/API/V1/c0ffee00-0000-4000-8000-000000000000/SMS/VERIFY/a1b2-c3/123456',
  );
  assert.throws(() => otpVerifyPath(creds, 'a1b2-c3', '12a456'));
  assert.throws(() => otpVerifyPath(creds, '../BAL', '123456'));
});

test('only Success + "OTP Matched" verifies', () => {
  assert.deepEqual(readVerify(200, { Status: 'Success', Details: 'OTP Matched' }), { ok: true });
  assert.equal(readVerify(200, { Status: 'Success', Details: 'OTP Mismatch' }).ok, false);
  assert.equal(readVerify(200, { Status: 'Error', Details: 'OTP Matched' }).ok, false);
  assert.equal(readVerify(200, {}).ok, false);
  assert.equal(readVerify(200, null).ok, false);
  assert.equal(readVerify(500, { Status: 'Success', Details: 'OTP Matched' }).ok, false);
});

test('an expired code is told apart from a wrong one', () => {
  const expired = readVerify(200, { Status: 'Error', Details: 'OTP Expired' });
  assert.equal(expired.ok, false);
  assert.equal(!expired.ok && expired.expired, true);
  const wrong = readVerify(200, { Status: 'Error', Details: 'OTP Mismatch' });
  assert.equal(!wrong.ok && wrong.expired, false);
});

test('a failure reason is status words only - never digits from the body', () => {
  const r = readVerify(200, { Status: 'Error', Details: 'OTP Mismatch for 9812345678 code 123456' });
  assert.equal(r.ok, false);
  assert.doesNotMatch(!r.ok ? r.reason : '', /[0-9]/);
});
