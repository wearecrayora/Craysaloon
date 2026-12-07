// The salon website's one piece of code: send every visitor to one address.
//
// The site answers on craysalon.app (the domain, bought 7 Dec 2026), on
// www.craysalon.app, and on its first address, craysalon.crayoratech.workers.dev,
// which emails already sent still link to. The last two redirect, path and
// query kept, so a login, an application in progress (its token is kept per
// origin, in localStorage) and an unsubscribe link all end up on one origin.
// Everything else is the static site in public/, unchanged.

interface Env {
  ASSETS: Fetcher;
}

export const CANONICAL_HOST = 'craysalon.app';

export function redirectFor(url: URL): string | null {
  if (url.hostname === CANONICAL_HOST) return null;
  // Local `wrangler dev` and anything unexpected are served as they are.
  if (url.hostname !== 'www.craysalon.app' && !url.hostname.endsWith('.workers.dev')) return null;
  return `https://${CANONICAL_HOST}${url.pathname}${url.search}`;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const to = redirectFor(new URL(request.url));
    if (to) return Response.redirect(to, 301);
    return env.ASSETS.fetch(request);
  },
} satisfies ExportedHandler<Env>;
