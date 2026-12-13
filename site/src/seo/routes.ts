// Which paths the Worker renders, and the sitemap that lists them with the
// static pages. A path not listed here falls through to the static site, so a
// city without a page gets the ordinary 404, never an empty template.

import { CITIES, cityBySlug } from './cities.ts';
import { cityHub, cityPage } from './city.ts';
import { GUIDES, guidePage, guidesHub } from './guides.ts';
import { comparePage, hindiHome, KIND_SLUGS, kindPage } from './pages.ts';
import { renderPage, SITE, UPDATED, type Page } from './layout.ts';

export function pageFor(path: string): Page | null {
  if (path === '/salon-app') return cityHub();
  if (path === '/guides') return guidesHub();
  if (path === '/compare/salon-management-software') return comparePage();
  if (path === '/hi') return hindiHome();
  let m = /^\/salon-app\/([a-z0-9-]+)$/.exec(path);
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

/** Every rendered path, in the order the sitemap lists them. */
export function renderedPaths(): string[] {
  return [
    '/hi',
    '/guides',
    ...GUIDES.map((g) => `/guides/${g.slug}`),
    '/compare/salon-management-software',
    ...KIND_SLUGS.map((s) => `/for/${s}`),
    '/salon-app',
    ...CITIES.map((c) => `/salon-app/${c.slug}`),
  ];
}

/** The static pages worth indexing. /login, /start and the rest are noindex. */
const STATIC = ['/', '/salon-terms', '/privacy', '/privacy-hi'];

const ALTERNATES: Record<string, [string, string][]> = {
  '/': [['en', '/'], ['hi', '/hi'], ['x-default', '/']],
  '/hi': [['en', '/'], ['hi', '/hi'], ['x-default', '/']],
  '/privacy': [['en', '/privacy'], ['hi', '/privacy-hi']],
  '/privacy-hi': [['en', '/privacy'], ['hi', '/privacy-hi']],
};

export function sitemap(): string {
  const urls = [...STATIC, ...renderedPaths()].map((path) => {
    const alt = (ALTERNATES[path] ?? [])
      .map(([h, p]) => `\n    <xhtml:link rel="alternate" hreflang="${h}" href="${SITE}${p}"/>`)
      .join('');
    return `  <url>\n    <loc>${SITE}${path}</loc>\n    <lastmod>${UPDATED}</lastmod>${alt}\n  </url>`;
  });
  return `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">
${urls.join('\n')}
</urlset>
`;
}
