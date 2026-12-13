// What the Worker does with a request, kept apart from worker.ts: the
// runtime treats every export of the main module as an entrypoint and refuses
// one that is not a handler, so the helpers (and their tests) live here.

import { render, SITEMAPS } from './seo/routes.ts';

export const CANONICAL_HOST = 'craysalon.app';

export function redirectFor(url: URL): string | null {
  // One address per page, https only: Bing Webmaster refuses a sitemap whose
  // scheme differs from the site's ("Feed url is not part of the site").
  if (url.hostname === CANONICAL_HOST) {
    return url.protocol === 'http:' ? `https://${CANONICAL_HOST}${url.pathname}${url.search}` : null;
  }
  // Local `wrangler dev` and anything unexpected are served as they are.
  if (url.hostname !== 'www.craysalon.app' && !url.hostname.endsWith('.workers.dev')) return null;
  return `https://${CANONICAL_HOST}${url.pathname}${url.search}`;
}

// The same headers public/_headers gives the static pages (_headers applies
// only to assets, not to what this script returns).
export const PAGE_HEADERS: Record<string, string> = {
  'X-Content-Type-Options': 'nosniff',
  'X-Frame-Options': 'DENY',
  'Strict-Transport-Security': 'max-age=63072000; includeSubDomains',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'Permissions-Policy': 'camera=(), microphone=(), geolocation=(), payment=()',
  'Content-Security-Policy':
    "default-src 'self'; script-src 'self'; connect-src 'self'; img-src 'self' data:; style-src 'self' 'unsafe-inline'; font-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'self'; object-src 'none'",
  'Cache-Control': 'public, max-age=3600',
};

/** A rendered page or the sitemap for this path, or null for the static site. */
export function respond(url: URL, method: string): Response | null {
  if (method !== 'GET' && method !== 'HEAD') return null;
  let path = url.pathname;
  const map = SITEMAPS[path];
  if (map) {
    return new Response(method === 'HEAD' ? null : map(), {
      headers: { ...PAGE_HEADERS, 'Content-Type': 'application/xml; charset=utf-8' },
    });
  }
  // One address per page: /guides/ and /salon-app/pune/ go to the bare path.
  const trimmed = path.length > 1 && path.endsWith('/') ? path.replace(/\/+$/, '') : null;
  if (trimmed !== null) path = trimmed;
  const html = render(path);
  if (html === null) return null;
  if (trimmed !== null) return Response.redirect(`${url.origin}${path}${url.search}`, 301);
  return new Response(method === 'HEAD' ? null : html, {
    headers: { ...PAGE_HEADERS, 'Content-Type': 'text/html; charset=utf-8' },
  });
}
