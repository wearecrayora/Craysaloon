// SMTP over TLS, for the platform's own email (0124, ADR-44).
//
// Crayora's Gmail, with an app password: smtp.gmail.com on port 465 (implicit
// TLS). Supabase's Edge runtime blocks outbound 25 and 587, so 465 is the only
// way out - and implicit TLS means the password never crosses the wire in the
// clear, not even for a STARTTLS upgrade.
//
// Hand-written rather than a library: the protocol needed here is seven
// commands, and every byte that goes out is visible in this file. The pure
// part - building the message - is tested under Node (smtp.test.ts).
//
// NOTHING here logs an address, a subject, a body or the password. Errors carry
// the SMTP reply CODE only.

export type SmtpCreds = {
  host: string;
  port: number;
  user: string;
  pass: string;
  fromName: string;
};

function env(name: string): string | undefined {
  return (globalThis as { Deno?: { env: { get(k: string): string | undefined } } }).Deno?.env.get(name);
}

/** Crayora's Gmail. Null until GMAIL_APP_PASSWORD is set as a function secret. */
export function gmailCreds(): SmtpCreds | null {
  const pass = env('GMAIL_APP_PASSWORD');
  if (!pass) return null;
  return {
    host: env('SMTP_HOST') || 'smtp.gmail.com',
    port: Number(env('SMTP_PORT') || 465),
    user: env('GMAIL_SMTP_USER') || 'crayoratech@gmail.com',
    // Google shows the app password in four groups of four; the spaces are not
    // part of it.
    pass: pass.replace(/\s+/g, ''),
    fromName: env('MAIL_FROM_NAME') || 'Cray Salon',
  };
}

export type Mail = {
  to: string;
  subject: string;
  text: string;
  html: string;
  /** A URL that stops these emails, for the List-Unsubscribe header. */
  unsubscribeUrl?: string;
};

const ADDRESS = /^[^@\s<>,;"()\[\]\\]+@[^@\s<>,;"()\[\]\\]+\.[A-Za-z]{2,}$/;

/** A header value must be one line: CR or LF in it is header injection. */
function oneLine(v: string, what: string): string {
  if (/[\r\n]/.test(v)) throw new Error(`smtp: ${what} contains a line break`);
  return v;
}

function b64(bytes: Uint8Array): string {
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s);
}

const utf8 = (s: string) => new TextEncoder().encode(s);

/**
 * RFC 2047 encoded-words for a header that may hold any Unicode (Hindi salon
 * names, the rupee sign). Split on character boundaries so no word cuts a
 * multi-byte character in half, and each word stays under 75 characters.
 */
export function encodeHeader(value: string): string {
  oneLine(value, 'header');
  if (/^[\x20-\x7e]*$/.test(value) && !value.includes('=?')) return value;
  const words: string[] = [];
  let chunk = '';
  for (const ch of value) {
    if (utf8(chunk + ch).length > 45) {
      words.push(chunk);
      chunk = '';
    }
    chunk += ch;
  }
  if (chunk) words.push(chunk);
  return words.map((w) => `=?UTF-8?B?${b64(utf8(w))}?=`).join('\r\n ');
}

function wrap76(s: string): string {
  return s.replace(/.{1,76}/g, '$&\r\n');
}

/**
 * The whole message, ready for DATA. Pure: the same inputs always build the
 * same bytes, so the test can pin what goes on the wire.
 */
export function buildMessage(
  from: { address: string; name: string },
  mail: Mail,
  meta: { messageId: string; date: Date; boundary: string },
): string {
  if (!ADDRESS.test(from.address)) throw new Error('smtp: bad from address');
  if (!ADDRESS.test(mail.to)) throw new Error('smtp: bad to address');
  if (!/^[A-Za-z0-9._-]+$/.test(meta.boundary)) throw new Error('smtp: bad boundary');

  const headers = [
    `From: ${encodeHeader(from.name)} <${from.address}>`,
    `To: <${mail.to}>`,
    `Subject: ${encodeHeader(mail.subject)}`,
    `Date: ${meta.date.toUTCString()}`,
    `Message-ID: <${oneLine(meta.messageId, 'message id')}>`,
    'MIME-Version: 1.0',
    // Not bulk mail, but every reminder carries a way out (RULES 11.6: a
    // choice must be as easy to withdraw as to give).
    ...(mail.unsubscribeUrl ? [`List-Unsubscribe: <${oneLine(mail.unsubscribeUrl, 'unsubscribe url')}>`] : []),
    `Content-Type: multipart/alternative; boundary="${meta.boundary}"`,
  ];

  const part = (type: string, body: string) =>
    [
      `--${meta.boundary}`,
      `Content-Type: ${type}; charset=UTF-8`,
      'Content-Transfer-Encoding: base64',
      '',
      wrap76(b64(utf8(body))),
    ].join('\r\n');

  return [
    headers.join('\r\n'),
    '',
    part('text/plain', mail.text),
    part('text/html', mail.html),
    `--${meta.boundary}--`,
    '',
  ].join('\r\n');
}

/** A line that begins with "." gets another, so it cannot end DATA early. */
export function dotStuff(data: string): string {
  return data.replace(/(^|\r\n)\./g, '$1..');
}

export class SmtpError extends Error {
  code: number;
  constructor(code: number, stage: string) {
    super(`smtp ${stage}: ${code}`);
    this.code = code;
  }
  /** 5xx: the server will never take it (a bad address). 4xx: try later. */
  get permanent(): boolean {
    return this.code >= 500 && this.code < 600;
  }
}

const TIMEOUT_MS = 15_000;

function deadline<T>(p: Promise<T>, stage: string): Promise<T> {
  let t: ReturnType<typeof setTimeout> | undefined;
  const timer = new Promise<never>((_, rej) => {
    t = setTimeout(() => rej(new SmtpError(0, `${stage} timed out`)), TIMEOUT_MS);
  });
  return Promise.race([p, timer]).finally(() => clearTimeout(t));
}

/** One authenticated connection; several messages may be sent through it. */
export class SmtpSession {
  private conn: Deno.TlsConn;
  private buf = '';
  private decoder = new TextDecoder();
  private from: { address: string; name: string };

  private constructor(conn: Deno.TlsConn, from: { address: string; name: string }) {
    this.conn = conn;
    this.from = from;
  }

  static async open(creds: SmtpCreds): Promise<SmtpSession> {
    const conn = await deadline(Deno.connectTls({ hostname: creds.host, port: creds.port }), 'connect');
    const s = new SmtpSession(conn, { address: creds.user, name: creds.fromName });
    try {
      await s.expect([220], 'greeting');
      await s.cmd('EHLO craysalon.crayoratech.workers.dev', [250], 'ehlo');
      await s.cmd('AUTH LOGIN', [334], 'auth');
      await s.cmd(btoa(creds.user), [334], 'auth user');
      await s.cmd(btoa(creds.pass), [235], 'auth pass');
    } catch (e) {
      s.close();
      throw e;
    }
    return s;
  }

  async send(mail: Mail): Promise<void> {
    const id = `${crypto.randomUUID()}@craysalon.crayoratech.workers.dev`;
    const data = buildMessage(this.from, mail, {
      messageId: id,
      date: new Date(),
      boundary: `cray-${crypto.randomUUID()}`,
    });
    await this.cmd(`MAIL FROM:<${this.from.address}>`, [250], 'mail from');
    await this.cmd(`RCPT TO:<${mail.to}>`, [250, 251], 'rcpt to');
    await this.cmd('DATA', [354], 'data');
    await this.write(dotStuff(data) + '\r\n.\r\n');
    await this.expect([250], 'message');
  }

  /** After a refused message, so the next starts clean. */
  async reset(): Promise<void> {
    await this.cmd('RSET', [250], 'rset');
  }

  async quit(): Promise<void> {
    try {
      await this.cmd('QUIT', [221], 'quit');
    } catch {
      // Closing anyway.
    }
    this.close();
  }

  close(): void {
    try {
      this.conn.close();
    } catch {
      // Already closed.
    }
  }

  private async write(s: string): Promise<void> {
    const bytes = utf8(s);
    let off = 0;
    while (off < bytes.length) off += await deadline(this.conn.write(bytes.subarray(off)), 'write');
  }

  private async cmd(line: string, ok: number[], stage: string): Promise<void> {
    await this.write(line + '\r\n');
    await this.expect(ok, stage);
  }

  /** Reads one reply, multi-line or not, and checks its code. */
  private async expect(ok: number[], stage: string): Promise<void> {
    for (;;) {
      const nl = this.buf.indexOf('\r\n');
      if (nl >= 0) {
        const line = this.buf.slice(0, nl);
        this.buf = this.buf.slice(nl + 2);
        // "250-..." continues; "250 ..." (or a bare "250") ends the reply.
        if (/^\d{3}(?: |$)/.test(line)) {
          const code = Number(line.slice(0, 3));
          if (!ok.includes(code)) throw new SmtpError(code, stage);
          return;
        }
        continue;
      }
      const chunk = new Uint8Array(4096);
      const n = await deadline(this.conn.read(chunk), stage);
      if (n === null) throw new SmtpError(0, `${stage} closed`);
      this.buf += this.decoder.decode(chunk.subarray(0, n), { stream: true });
    }
  }
}
