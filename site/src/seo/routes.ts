// Which paths the Worker renders, and the sitemap that lists them with the
// static pages. A path not listed here falls through to the static site, so a
// city without a page gets the ordinary 404, never an empty template.

import { byState, CITIES, cityBySlug } from './cities.ts';
import { cityHub, cityPage } from './city.ts';
import { GUIDES, guidePage, guidesHub } from './guides.ts';
import { comparePage, hindiHome, KIND_SLUGS, kindPage } from './pages.ts';
import { blogHub, POSTS, postPage } from './blog.ts';
import { cityKindPage, KIND_KEYS, statePage, statePath, statesWithPages, type KindKey } from './citykinds.ts';
import { esc, renderPage, SITE, UPDATED, type Page } from './layout.ts';

export function pageFor(path: string): Page | null {
  if (path === '/salon-app') return cityHub();
  if (path === '/guides') return guidesHub();
  if (path === '/compare/salon-management-software') return comparePage();
  if (path === '/hi') return hindiHome();
  if (path === '/sitemap') return siteMapPage();
  if (path === '/blog') return blogHub();
  let m = /^\/blog\/([a-z0-9-]+)$/.exec(path);
  if (m) {
    const post = POSTS.find((x) => x.slug === m![1]);
    return post ? postPage(post) : null;
  }
  m = /^\/salon-app\/state\/([a-z0-9-]+)$/.exec(path);
  if (m) {
    const st = statesWithPages().find((x) => x.slug === m![1]);
    return st ? statePage(st) : null;
  }
  m = /^\/salon-app\/([a-z0-9-]+)\/([a-z-]+)$/.exec(path);
  if (m) {
    const city = cityBySlug(m[1]);
    return city && (KIND_KEYS as string[]).includes(m[2]) ? cityKindPage(city, m[2] as KindKey) : null;
  }
  m = /^\/salon-app\/([a-z0-9-]+)$/.exec(path);
  if (m) {
    const city = cityBySlug(m[1]);
    return city ? cityPage(city) : null;
  }
  m = /^\/guides\/([a-z0-9-]+)$/.exec(path);
  if (m) {
    const g = GUIDES.find((x) => x.slug === m![1]);
    return g ? guidePage(g) : null;
  }
  m = /^\/for\/([a-z0-9-]+)$/.exec(path);
  if (m) return kindPage(m[1]);
  return null;
}

export function render(path: string): string | null {
  const p = pageFor(path);
  return p ? renderPage(p) : null;
}

/** The pages that are not cities, in the order the sitemap lists them. */
function pagePaths(): string[] {
  return [
    '/hi',
    '/guides',
    ...GUIDES.map((g) => `/guides/${g.slug}`),
    '/compare/salon-management-software',
    ...KIND_SLUGS.map((s) => `/for/${s}`),
    '/blog',
    ...POSTS.map((p) => `/blog/${p.slug}`),
    '/salon-app',
    ...statesWithPages().map(statePath),
    '/sitemap',
  ];
}
/** Each city's own pages: the overview, then one per kind of salon. */
const cityPaths = (): string[] =>
  CITIES.flatMap((c) => [`/salon-app/${c.slug}`, ...KIND_KEYS.map((k) => `/salon-app/${c.slug}/${k}`)]);

/** Every rendered path. */
export function renderedPaths(): string[] {
  return [...pagePaths(), ...cityPaths()];
}

/** The static pages worth indexing. /login, /start and the rest are noindex. */
const STATIC = ['/', '/salon-terms', '/privacy', '/privacy-hi'];

// Language versions are declared in each page's own <head> (hreflang), not
// here: xhtml:link entries make Chrome show the sitemap as one block of text,
// and saying it twice is no better for search engines than saying it once.
function urlset(paths: string[]): string {
  return `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${paths.map((p) => `  <url>\n    <loc>${SITE}${p}</loc>\n    <lastmod>${UPDATED}</lastmod>\n  </url>`).join('\n')}
</urlset>
`;
}

/**
 * The sitemap, by path: one file listing every indexable page, the site's own
 * pages first and then every city. (A sitemap may hold 50,000 URLs.)
 */
export const SITEMAPS: Record<string, () => string> = {
  '/sitemap.xml': () => urlset([...STATIC, ...pagePaths(), ...cityPaths()]),
};

/** Every URL in the sitemaps (for IndexNow and the tests). */
export function sitemapUrls(): string[] {
  return [...STATIC, ...renderedPaths()].map((p) => SITE + p);
}

/** /sitemap: the same list for people, grouped. */
function siteMapPage(): Page {
  const li = (href: string, name: string) => `<li><a href="${href}">${esc(name)}</a></li>`;
  const body = `<header class="page-head">
<p class="eyebrow">Site map</p>
<h1>Site map</h1>
<p class="lede">This <strong>site map</strong> lists every page on craysalon.app: the product, the guides and blog for salon owners, every state, and the pages for each of ${CITIES.length} cities.</p>
</header>
<div class="map-cols">
<section><h2>Cray Salon</h2><ul class="rel-links">
${li('/', 'Home')}${li('/hi', 'हिन्दी में')}${li('/#pricing', 'Pricing')}${li('/compare/salon-management-software', 'Cray Salon vs salon management software')}${li('/login?next=start', 'Apply')}${li('/login', 'Log in')}
</ul></section>
<section><h2>For your salon</h2><ul class="rel-links">
${KIND_SLUGS.map((s) => li(`/for/${s}`, `App for ${s.replace(/-/g, ' ')}`)).join('')}
</ul></section>
<section><h2>Guides</h2><ul class="rel-links">
${li('/guides', 'All guides')}${GUIDES.map((g) => li(`/guides/${g.slug}`, g.h1)).join('')}
</ul></section>
<section><h2>Blog</h2><ul class="rel-links">
${li('/blog', 'All posts')}${POSTS.map((p) => li(`/blog/${p.slug}`, p.h1)).join('')}
</ul></section>
<section><h2>Legal</h2><ul class="rel-links">
${li('/salon-terms', 'Salon terms')}${li('/privacy', 'Privacy for salon owners')}${li('/privacy-hi', 'गोपनीयता सूचना (हिन्दी)')}
</ul></section>
</div>
<h2>Salon app by state and city</h2>
<p class="small">Every city has four pages: the overview, barbershops, beauty parlours and unisex salons.</p>
${byState()
  .map(
    (g) => `<h3 class="map-state">${statesWithPages().includes(g.state) ? `<a href="${statePath(g.state)}">${esc(g.state.name)}</a>` : esc(g.state.name)}</h3>
<ul class="map-cities">${g.cities
      .map(
        (c) =>
          `<li><a href="/salon-app/${c.slug}">${esc(c.name)}</a>: <a href="/salon-app/${c.slug}/barbershops">barbershops</a> · <a href="/salon-app/${c.slug}/beauty-parlours">beauty parlours</a> · <a href="/salon-app/${c.slug}/unisex-salons">unisex salons</a></li>`,
      )
      .join('')}</ul>`,
  )
  .join('\n')}
<p class="small">For search engines: <a href="/sitemap.xml">sitemap.xml</a>.</p>`;
  return {
    path: '/sitemap',
    title: 'Site Map: Every Page on Cray Salon',
    description: `Site map of craysalon.app: the salon app, pricing, guides and blog for salon owners, every state, and the pages for ${CITIES.length} cities in India.`,
    crumbs: [{ name: 'Site map', path: '/sitemap' }],
    body,
    keywords: { primary: 'site map', short: ['Cray Salon pages'], long: ['Cray Salon salon app cities list'] },
  };
}
