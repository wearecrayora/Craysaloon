// node --test supabase/functions/_shared/smtp.test.ts
//
// What goes on the wire to Gmail (0124). Pinned because a header that lets a
// line break through is header injection - anyone who can put a name in a form
// could add a Bcc to an email Crayora sends.

import { test } from 'node:test';
import assert from 'node:assert/strict';

import { buildMessage, dotStuff, encodeHeader } from './smtp.ts';

const from = { address: 'crayoratech@gmail.com', name: 'Cray Salon' };
const meta = { messageId: 'abc@craysalon.test', date: new Date('2026-12-06T10:00:00Z'), boundary: 'cray-b1' };

function decodeWords(h: string): string {
  return h
    .split('\r\n ')
    .map((w) => {
      const m = /^=\?UTF-8\?B\?(.*)\?=$/.exec(w);
      return m ? Buffer.from(m[1], 'base64').toString('utf8') : w;
    })
    .join('');
}

test('a plain ASCII subject goes as it is', () => {
  assert.equal(encodeHeader('New salon owner: Asha'), 'New salon owner: Asha');
});

test('Hindi and the rupee sign survive, in words no longer than 75 characters', () => {
  const v = 'ग्लो स्टूडियो का आवेदन ₹9,999 - Glow Studio application received today';
  const h = encodeHeader(v);
  for (const w of h.split('\r\n ')) assert.ok(w.length <= 75, `word too long: ${w.length}`);
  assert.equal(decodeWords(h), v);
});

test('a line break in a subject is refused, not sent - no header injection', () => {
  assert.throws(() =>
    buildMessage(from, { to: 'a@example.in', subject: 'Hi\r\nBcc: x@evil.test', text: '', html: '' }, meta),
  );
});

test('a recipient that is not one plain address is refused', () => {
  for (const to of ['a@example.in, b@example.in', 'A <a@example.in>', 'a@example.in\r\nBcc: x@evil.test', 'nobody']) {
    assert.throws(() => buildMessage(from, { to, subject: 's', text: '', html: '' }, meta), undefined, to);
  }
});

test('the message has both parts, base64, and the unsubscribe header when asked', () => {
  const m = buildMessage(
    from,
    {
      to: 'asha@example.in',
      subject: 'Your app is almost ready',
      text: 'Hello',
      html: '<p>Hello</p>',
      unsubscribeUrl: 'https://craysalon.crayoratech.workers.dev/unsubscribe?t=x',
    },
    meta,
  );
  assert.match(m, /^From: Cray Salon <crayoratech@gmail\.com>\r\n/);
  assert.match(m, /\r\nTo: <asha@example\.in>\r\n/);
  assert.match(m, /\r\nList-Unsubscribe: <https:\/\/craysalon\.crayoratech\.workers\.dev\/unsubscribe\?t=x>\r\n/);
  assert.match(m, /Content-Type: text\/plain; charset=UTF-8\r\nContent-Transfer-Encoding: base64\r\n\r\nSGVsbG8=\r\n/);
  assert.match(m, /--cray-b1--\r\n$/);
  // Every line within SMTP's limit.
  for (const line of m.split('\r\n')) assert.ok(line.length <= 998);
});

test('a line starting with a dot cannot end DATA early', () => {
  assert.equal(dotStuff('a\r\n.\r\nb'), 'a\r\n..\r\nb');
  assert.equal(dotStuff('.x'), '..x');
});
