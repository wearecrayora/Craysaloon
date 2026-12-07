// CORS for the functions the salon-owners' website calls from a browser: the
// owner panel's sign-in (otp-send, otp-verify) and adding a staff login
// (staff-login). 6 Dec 2026.
//
// This opens nothing that was closed. These endpoints already answer anyone
// with curl; CORS only decides whether a BROWSER page on another origin may
// read the answer. So the list is exactly our own site, and every gate - the
// salon code before the code is sent, the rate limits, the staff door, the
// owner's JWT - is the function's and the database's, as before. The app sends
// no Origin header and is unaffected.

const DEFAULT_ORIGINS = [
  'https://craysalon.app',
  // The site's first address. It now redirects to the domain, so no page is
  // served from it; kept for a tab opened before the move.
  'https://craysalon.crayoratech.workers.dev',
  'http://127.0.0.1:8787',
  'http://localhost:8787',
];

function allowed(): string[] {
  const v = Deno.env.get('PANEL_ALLOWED_ORIGINS');
  return v ? v.split(',').map((s) => s.trim()).filter(Boolean) : DEFAULT_ORIGINS;
}

function decorate(req: Request, res: Response): Response {
  const origin = req.headers.get('origin');
  if (origin && allowed().includes(origin)) {
    try {
      res.headers.set('Access-Control-Allow-Origin', origin);
      res.headers.set('Vary', 'Origin');
      res.headers.set('Access-Control-Allow-Methods', 'POST, OPTIONS');
      res.headers.set('Access-Control-Allow-Headers', 'content-type, x-trace-id, apikey, authorization, x-client-info');
      res.headers.set('Access-Control-Max-Age', '600');
    } catch {
      // An immutable response keeps its headers; the browser will refuse it.
    }
  }
  return res;
}

/** Wraps a handler: answers the preflight, and marks our own site's responses readable. */
export function withCors(handler: (req: Request) => Promise<Response>) {
  return async (req: Request): Promise<Response> => {
    if (req.method === 'OPTIONS') return decorate(req, new Response(null, { status: 204 }));
    return decorate(req, await handler(req));
  };
}
