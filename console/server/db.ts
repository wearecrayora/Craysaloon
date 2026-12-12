import 'server-only';
import postgres from 'postgres';
import { cache } from 'react';

/**
 * The admin-plane connection: ONE per request, never shared between requests.
 *
 * On Cloudflare Workers a socket belongs to the request that opened it. The
 * console once kept a pool on globalThis (a Vercel habit) and every request
 * after the first in an isolate hung on a socket it could not use - Error 1101
 * (13 Oct 2026). The fix then was a new connection for every QUERY, which was
 * correct but slow: a connection to the pooler costs ~400 ms (TCP, TLS, auth)
 * against ~65 ms for a query on an open one, and a console page runs 8-10
 * queries - 3-5 s a page and 20-30 s a save (measured 12 Dec 2026).
 *
 * React's cache() is scoped to a single server request, which is exactly the
 * socket's lifetime: every query of one page render shares one connection, and
 * the next request gets a new one. Outside a render (the body of a server
 * action) cache() does not cache, so those calls open their own connection as
 * before - slower, never wrong.
 *
 * ADMIN_DATABASE_URL must be the TRANSACTION POOLER url (port 6543), which
 * does not support prepared statements.
 */
const open = cache(() => {
  const url = process.env.ADMIN_DATABASE_URL;
  if (!url) {
    throw new Error(
      'ADMIN_DATABASE_URL is not set. The console cannot reach the admin plane ' +
        'without it. See console/.env.local.example.',
    );
  }
  return postgres(url, {
    max: 1,
    idle_timeout: 5,
    connect_timeout: 15,
    prepare: false,
    onnotice: () => {},
    // The URL carries a password. Never let it reach a log.
    debug: false,
  });
});

export function adminSql() {
  return open();
}
