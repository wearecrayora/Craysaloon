// The join site's only code: the public-brand bucket - salon logos, and the
// banners an owner puts on their customers' home screen.
//
// Everything else on this site is static (public/), served by Cloudflare
// without this script running - `run_worker_first` sends only /brand/* here.
//
// Why these live behind this Worker: they must be fetchable by anyone - FCM
// pulls the logo onto a push, and the app shows logo and banners - but the
// main R2 bucket is private (QR packs, invoices), and there is no custom domain
// to put a public bucket on. So they have their own bucket, craysalon-brand.
//
//   GET/HEAD /brand/logos/<salon>/<sha256>.<ext>    the console writes these
//   GET/HEAD /brand/banners/<salon>/<sha256>.<ext>
//   POST     /brand/upload/banner                   (0121)
//
// The upload is the only write, and it trusts nothing the request says about
// who or where: the salon and the role come from the SIGNED session token
// (ES256, checked against Supabase's published keys), so an owner can write
// only into their own salon's folder - and only an owner or a manager at all.
// Keys are content hashes, so every object is immutable and cached for a year.

interface Env {
  BRAND: R2Bucket;
  ASSETS: Fetcher;
  /** The Supabase project URL - public; set at deploy with --var. */
  SUPABASE_URL?: string;
}

// Nothing else is served, so a stray object in the bucket is never published
// by accident.
const OBJECT = /^\/brand\/((logos|banners)\/[0-9a-f-]{36}\/[0-9a-f]{64}\.(png|jpg|webp))$/;

const TYPES: Record<string, string> = { png: 'image/png', jpg: 'image/jpeg', webp: 'image/webp' };

/** 1.5 MB: a 1200 x 500 banner is well under this as a JPEG at quality 85. */
const MAX_BYTES = 1_500_000;

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (!url.pathname.startsWith('/brand/')) return env.ASSETS.fetch(request);

    if (url.pathname === '/brand/upload/banner') return upload(request, env, url);

    if (request.method !== 'GET' && request.method !== 'HEAD') {
      return new Response('Method not allowed', { status: 405, headers: { Allow: 'GET, HEAD' } });
    }

    const match = OBJECT.exec(url.pathname);
    if (!match) return new Response('Not found', { status: 404 });

    const object = await env.BRAND.get(match[1]);
    if (!object) return new Response('Not found', { status: 404 });

    return new Response(request.method === 'HEAD' ? null : object.body, {
      headers: {
        // From the extension we validated, never from the stored metadata.
        'Content-Type': TYPES[match[3]],
        'Cache-Control': 'public, max-age=31536000, immutable',
        'X-Content-Type-Options': 'nosniff',
        // An image, never a document: nothing here may run script.
        'Content-Security-Policy': "default-src 'none'; sandbox",
        ETag: object.httpEtag,
      },
    });
  },
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
  });
}

async function upload(request: Request, env: Env, url: URL): Promise<Response> {
  if (request.method !== 'POST') return json(405, { error: 'method_not_allowed' });

  const token = /^Bearer (.+)$/.exec(request.headers.get('Authorization') ?? '')?.[1];
  const claims = token ? await verifySession(token, env) : null;
  if (!claims) return json(401, { error: 'unauthenticated' });
  const salon = typeof claims.salon_id === 'string' ? claims.salon_id : '';
  if (!/^[0-9a-f-]{36}$/.test(salon) || !['owner', 'manager'].includes(String(claims.app_role))) {
    return json(403, { error: 'owner_or_manager_only' });
  }

  const length = Number(request.headers.get('Content-Length') ?? '0');
  if (length > MAX_BYTES) return json(413, { error: 'too_large' });
  const bytes = new Uint8Array(await request.arrayBuffer());
  if (bytes.length === 0 || bytes.length > MAX_BYTES) return json(413, { error: 'too_large' });

  // What the bytes ARE, never what the request claims they are.
  const ext = sniff(bytes);
  if (!ext) return json(415, { error: 'not_an_image' });

  const hash = [...new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))]
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
  const key = `banners/${salon}/${hash}.${ext}`;
  await env.BRAND.put(key, bytes, { httpMetadata: { contentType: TYPES[ext] } });

  return json(200, { url: `${url.origin}/brand/${key}` });
}

function sniff(b: Uint8Array): 'jpg' | 'png' | 'webp' | null {
  if (b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return 'jpg';
  if (b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return 'png';
  if (
    b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 &&
    b[8] === 0x57 && b[9] === 0x45 && b[10] === 0x42 && b[11] === 0x50
  ) {
    return 'webp';
  }
  return null;
}

// ---------------------------------------------------------------------------
// The Supabase session token: ES256, verified against the project's JWKS.
// ---------------------------------------------------------------------------

type Jwk = JsonWebKey & { kid?: string };
let jwksCache: { keys: Jwk[]; at: number } | null = null;

async function jwks(env: Env): Promise<Jwk[]> {
  if (jwksCache && Date.now() - jwksCache.at < 10 * 60 * 1000) return jwksCache.keys;
  const res = await fetch(`${env.SUPABASE_URL}/auth/v1/.well-known/jwks.json`);
  if (!res.ok) return jwksCache?.keys ?? [];
  const body = (await res.json()) as { keys?: Jwk[] };
  jwksCache = { keys: body.keys ?? [], at: Date.now() };
  return jwksCache.keys;
}

function b64url(s: string): Uint8Array {
  const pad = s.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((s.length + 3) % 4);
  return Uint8Array.from(atob(pad), (c) => c.charCodeAt(0));
}

async function verifySession(token: string, env: Env): Promise<Record<string, unknown> | null> {
  if (!env.SUPABASE_URL) return null;
  const parts = token.split('.');
  if (parts.length !== 3) return null;
  const [h, p, s] = parts as [string, string, string];
  try {
    const header = JSON.parse(new TextDecoder().decode(b64url(h))) as { alg?: string; kid?: string };
    if (header.alg !== 'ES256') return null;
    const jwk = (await jwks(env)).find((k) => k.kid === header.kid);
    if (!jwk) return null;
    const key = await crypto.subtle.importKey(
      'jwk',
      { kty: jwk.kty, crv: jwk.crv, x: jwk.x, y: jwk.y },
      { name: 'ECDSA', namedCurve: 'P-256' },
      false,
      ['verify'],
    );
    const ok = await crypto.subtle.verify(
      { name: 'ECDSA', hash: 'SHA-256' },
      key,
      b64url(s),
      new TextEncoder().encode(`${h}.${p}`),
    );
    if (!ok) return null;
    const claims = JSON.parse(new TextDecoder().decode(b64url(p))) as Record<string, unknown>;
    if (typeof claims.exp !== 'number' || claims.exp * 1000 < Date.now()) return null;
    if (claims.iss !== `${env.SUPABASE_URL}/auth/v1`) return null;
    return claims;
  } catch {
    return null;
  }
}
