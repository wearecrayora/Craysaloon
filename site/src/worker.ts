// The salon website's one piece of code: send every visitor to one address.
//
// The site answers on craysalon.app (the domain, bought 7 Dec 2026), on
// www.craysalon.app, and on its first address, craysalon.crayoratech.workers.dev,
// which emails already sent still link to. The last two redirect, path and
// query kept, so a login, an application in progress (its token is kept per
// origin, in localStorage) and an unsubscribe link all end up on one origin.
// The SEO pages (cities, guides, the comparison, salon types, /hi) and the
// sitemap are rendered here from src/seo/; everything else is the static site
// in public/, unchanged.

import { redirectFor, respond } from './serve.ts';

interface Env {
  ASSETS: Fetcher;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    const to = redirectFor(url);
    if (to) return Response.redirect(to, 301);
    return respond(url, request.method) ?? env.ASSETS.fetch(request);
  },
} satisfies ExportedHandler<Env>;
