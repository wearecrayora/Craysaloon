// node --test supabase/functions/_shared/smtp.test.ts
//
// What goes on the wire to the mail server (0124; Cloudflare since 7 Dec 2026). Pinned because a header that lets a
// line break through is header injection - anyone who can put a name in a form
// could add a Bcc to an email Crayora sends.

import { test } from 'node:test';
import assert from 'node:assert/strict';

import { authPlain, buildMessage, dotStuff, encodeHeader, mailCreds } from './smtp.ts';

const from = { address: 'hello@craysalon.app', name: 'Cray Salon' };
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
      unsubscribeUrl: 'https://craysalon.app/unsubscribe?t=x',
    },
    meta,
  );
  assert.match(m, /^From: Cray Salon <hello@craysalon\.app>\r\n/);
  assert.match(m, /\r\nTo: <asha@example\.in>\r\n/);
  assert.match(m, /\r\nList-Unsubscribe: <https:\/\/craysalon\.app\/unsubscribe\?t=x>\r\n/);
  assert.match(m, /Content-Type: text\/plain; charset=UTF-8\r\nContent-Transfer-Encoding: base64\r\n\r\nSGVsbG8=\r\n/);
  assert.match(m, /--cray-b1--\r\n$/);
  // Every line within SMTP's limit.
  for (const line of m.split('\r\n')) assert.ok(line.length <= 998);
});

test('a line starting with a dot cannot end DATA early', () => {
  assert.equal(dotStuff('a\r\n.\r\nb'), 'a\r\n..\r\nb');
  assert.equal(dotStuff('.x'), '..x');
});

test('Cloudflare sends when its token is set, from the domain, replies to Crayora', () => {
  const env: Record<string, string> = { CF_EMAIL_API_TOKEN: ' tok ', GMAIL_APP_PASSWORD: 'abcd efgh ijkl mnop' };
  const c = mailCreds((k) => env[k])!;
  assert.equal(c.host, 'smtp.mx.cloudflare.net');
  assert.equal(c.port, 465);
  assert.equal(c.user, 'api_token');
  assert.equal(c.pass, 'tok');
  assert.deepEqual(c.from, { address: 'hello@craysalon.app', name: 'Cray Salon' });
  assert.equal(c.replyTo, 'crayoratech@gmail.com');
});

test('Gmail only while there is no Cloudflare token; nothing at all with neither', () => {
  const env: Record<string, string> = { GMAIL_APP_PASSWORD: 'abcd efgh ijkl mnop' };
  const g = mailCreds((k) => env[k])!;
  assert.equal(g.host, 'smtp.gmail.com');
  assert.equal(g.pass, 'abcdefghijklmnop');
  assert.deepEqual(g.from, { address: 'crayoratech@gmail.com', name: 'Cray Salon' });
  assert.equal(g.replyTo, undefined);
  assert.equal(mailCreds(() => undefined), null);
});

test('AUTH PLAIN is NUL user NUL password', () => {
  assert.equal(Buffer.from(authPlain('api_token', 'p@ss'), 'base64').toString('utf8'), '\u0000api_token\u0000p@ss');
});

test('a Reply-To is one plain address, and only when asked', () => {
  const mail = { to: 'asha@example.in', subject: 's', text: 't', html: 'h' };
  assert.match(buildMessage(from, mail, { ...meta, replyTo: 'crayoratech@gmail.com' }), /\r\nReply-To: <crayoratech@gmail\.com>\r\n/);
  assert.doesNotMatch(buildMessage(from, mail, meta), /Reply-To/);
  assert.throws(() => buildMessage(from, mail, { ...meta, replyTo: 'a@b.in\r\nBcc: x@evil.test' }));
});
