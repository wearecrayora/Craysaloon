// The SEO pages the Worker renders: every one must be a complete, indexable
// page that targets its search, links only to pages that exist, and appears
// in the sitemap. Run: node --test site/src/seo/*.test.ts
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { CITIES, STATES, nearby } from './cities.ts';
import { pageFor, render, renderedPaths, SITEMAPS, sitemapUrls } from './routes.ts';
import { SITE } from './layout.ts';
import { redirectFor, respond } from '../serve.ts';

const PUBLIC = join(dirname(fileURLToPath(import.meta.url)), '..', '..', 'public');
const paths = renderedPaths();
const html = new Map(paths.map((p) => [p, render(p)!]));
const text = (s: string) => s.replace(/<[^>]+>/g, '').replace(/&amp;/g, '&').replace(/&#39;/g, "'").replace(/\s+/g, ' ').trim();

test('every listed path renders a page', () => {
  assert.ok(paths.length > 2000, `only ${paths.length} pages`);
  assert.equal(new Set(paths).size, paths.length, 'a path is listed twice');
  for (const [p, h] of html) assert.ok(h && h.startsWith('<!doctype html>'), p);
});

test('each page has one h1, its own canonical URL, and fits in a search result', () => {
  const titles = new Set<string>();
  const descs = new Set<string>();
  for (const [p, h] of html) {
    assert.equal((h.match(/<h1[\s>]/g) ?? []).length, 1, `${p}: one h1`);
    assert.ok(h.includes(`<link rel="canonical" href="${SITE}${p}">`), `${p}: canonical`);
    const title = /<title>(.*?)<\/title>/.exec(h)![1];
    const desc = /<meta name="description" content="(.*?)">/.exec(h)![1];
    assert.ok(text(title).length <= 60, `${p}: title is ${text(title).length} chars`);
    const d = text(desc).length;
    assert.ok(d >= 100 && d <= 160, `${p}: description is ${d} chars`);
    assert.ok(!titles.has(title), `${p}: duplicate title`);
    assert.ok(!descs.has(desc), `${p}: duplicate description`);
    titles.add(title);
    descs.add(desc);
    assert.ok(!/noindex/.test(h), `${p}: must be indexable`);
  }
});

test('each page carries its primary search in the title, the h1 and the opening paragraph', () => {
  for (const p of paths) {
    const page = pageFor(p)!;
    const k = page.keywords.primary.toLowerCase();
    const h = html.get(p)!;
    const h1 = text(/<h1>(.*?)<\/h1>/s.exec(h)![1]).toLowerCase();
    const lede = text(/<p class="lede">(.*?)<\/p>/s.exec(h)![1]).toLowerCase();
    assert.ok(page.title.toLowerCase().includes(k), `${p}: title lacks "${k}"`);
    assert.ok(h1.includes(k), `${p}: h1 lacks "${k}"`);
    assert.ok(lede.includes(k), `${p}: opening paragraph lacks "${k}"`);
    assert.ok(page.keywords.short.length >= 1 && page.keywords.long.length >= 1, `${p}: short and long searches`);
  }
});

test('the JSON-LD parses, with breadcrumbs on every page that has them', () => {
  for (const [p, h] of html) {
    const m = /<script type="application\/ld\+json">(.*?)<\/script>/s.exec(h);
    assert.ok(m, `${p}: JSON-LD`);
    const ld = JSON.parse(m![1]);
    assert.equal(ld['@context'], 'https://schema.org');
    const types = ld['@graph'].map((x: { '@type': string }) => x['@type']);
    if (pageFor(p)!.crumbs?.length) assert.ok(types.includes('BreadcrumbList'), `${p}: breadcrumbs`);
  }
});

test('every internal link goes to a page that exists', () => {
  const rendered = new Set(paths);
  for (const [p, h] of html) {
    for (const [, href] of h.matchAll(/(?:href|src)="(\/[^"]*)"/g)) {
      const path = href.split(/[?#]/)[0] || '/';
      if (rendered.has(path) || path === '/' || path in SITEMAPS) continue;
      const file = join(PUBLIC, path);
      assert.ok(existsSync(file) || existsSync(file + '.html'), `${p} links to ${href}, which does not exist`);
    }
  }
});

test('the sitemap lists every page exactly once, and nothing noindex', () => {
  assert.deepEqual(Object.keys(SITEMAPS), ['/sitemap.xml']);
  const xml = SITEMAPS['/sitemap.xml']();
  assert.match(xml, /^<\?xml version="1.0" encoding="UTF-8"\?>\n<urlset xmlns="http:\/\/www.sitemaps.org\/schemas\/sitemap\/0.9">/);
  // xhtml:link alternates turn the sitemap into a block of text in Chrome.
  assert.ok(!xml.includes('xhtml'), 'the sitemap carries xhtml links');
  const listed = [...xml.matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => m[1]);
  assert.equal(listed.length, (xml.match(/<url>/g) ?? []).length, 'one loc per url');
  assert.ok(listed.length < 50000);
  assert.equal(new Set(listed).size, listed.length, 'a URL is listed twice');
  assert.deepEqual([...listed].sort(), [...sitemapUrls()].sort());
  for (const p of ['/', '/salon-terms', '/privacy', '/privacy-hi', ...paths]) assert.ok(listed.includes(SITE + p), p);
  for (const p of ['/login', '/start', '/account', '/panel', '/paid', '/unsubscribe']) {
    assert.ok(!listed.includes(SITE + p), p);
  }
});

test('the language versions are declared in the pages themselves', () => {
  const home = readFileSync(join(PUBLIC, 'index.html'), 'utf8');
  assert.ok(home.includes('<link rel="alternate" hreflang="hi" href="https://craysalon.app/hi">'));
  assert.ok(html.get('/hi')!.includes('<link rel="alternate" hreflang="en" href="https://craysalon.app/">'));
});

test('every city page is linked from at least one other city page', () => {
  const linked = new Set(CITIES.flatMap((c) => nearby(c).map((x) => x.slug)));
  const alone = CITIES.filter((c) => !linked.has(c.slug) && CITIES.some((x) => x !== c && x.state === c.state));
  assert.deepEqual(alone.map((c) => c.slug), []);
});

test('cities: unique slugs, a known state, and no page for a city that is not listed', () => {
  const slugs = CITIES.map((c) => c.slug);
  assert.equal(new Set(slugs).size, slugs.length);
  for (const c of CITIES) {
    assert.match(c.slug, /^[a-z0-9-]+$/);
    assert.ok(Object.values(STATES).includes(c.state), c.slug);
    assert.ok(c.state.festivals.length >= 2, c.state.name);
  }
  assert.equal(pageFor('/salon-app/atlantis'), null);
  assert.equal(pageFor('/guides/nothing'), null);
  assert.equal(pageFor('/for/nobody'), null);
});

test('city pages are not the same page with the name swapped', () => {
  const a = text(html.get('/salon-app/mumbai')!).replace(/Mumbai|Maharashtra/g, 'X');
  const b = text(html.get('/salon-app/bhubaneswar')!).replace(/Bhubaneswar|Odisha/g, 'X');
  const c = text(html.get('/salon-app/patna')!).replace(/Patna|Bihar/g, 'X');
  assert.notEqual(a, b);
  assert.notEqual(b, c);
  assert.ok(html.get('/salon-app/patna')!.includes('Chhath'));
  assert.ok(html.get('/salon-app/bhubaneswar')!.includes('Durga Puja'));
});

test('every city is a small site: an overview and three kind pages, joined by tabs', () => {
  for (const c of CITIES) {
    const pages = [`/salon-app/${c.slug}`, `/salon-app/${c.slug}/barbershops`, `/salon-app/${c.slug}/beauty-parlours`, `/salon-app/${c.slug}/unisex-salons`];
    for (const p of pages) {
      const h = html.get(p);
      assert.ok(h, `${p} is not rendered`);
      for (const q of pages) assert.ok(h!.includes(`href="${q}"`), `${p} has no tab to ${q}`);
    }
  }
  assert.equal(pageFor('/salon-app/pune/spas'), null);
  assert.equal(pageFor('/salon-app/atlantis/barbershops'), null);
  assert.equal(pageFor('/salon-app/state/atlantis'), null);
  assert.equal(pageFor('/blog/nothing'), null);
});

test('a kind page says something different for each kind and each place', () => {
  const t = (p: string, ...names: string[]) => names.reduce((x, n) => x.split(n).join('X'), text(html.get(p)!));
  assert.notEqual(t('/salon-app/pune/barbershops', 'Pune'), t('/salon-app/patna/barbershops', 'Patna'));
  assert.notEqual(t('/salon-app/pune/barbershops'), t('/salon-app/pune/beauty-parlours'));
  assert.ok(html.get('/salon-app/lucknow/beauty-parlours')!.includes('Karva Chauth'));
  assert.ok(html.get('/salon-app/kolkata/barbershops')!.includes('Puja days'));
});

test('state pages list their cities, and cities sit under their state', () => {
  const h = html.get('/salon-app/state/odisha')!;
  for (const c of CITIES.filter((x) => x.state.name === 'Odisha')) assert.ok(h.includes(`href="/salon-app/${c.slug}"`), c.slug);
  assert.ok(html.get('/salon-app/bhubaneswar')!.includes('"name":"Odisha","item":"https://craysalon.app/salon-app/state/odisha"'));
  assert.ok(!paths.includes('/salon-app/state/delhi'), 'Delhi the state would duplicate Delhi the city');
});

test('no page names a language the app does not speak as one it does', () => {
  for (const [p, h] of html) {
    assert.ok(!/app (works|is) in (Tamil|Telugu|Bengali|Odia|Marathi|Kannada|Malayalam|Gujarati|Punjabi)/i.test(h), p);
  }
});

test('the worker serves pages, the sitemap, and one address per page', async () => {
  const get = (path: string, method = 'GET') => respond(new URL('https://craysalon.app' + path), method);
  const page = get('/salon-app/pune')!;
  assert.equal(page.status, 200);
  assert.match(page.headers.get('content-type')!, /text\/html/);
  assert.ok(page.headers.get('content-security-policy'));
  assert.ok((await page.text()).includes('Salon app in Pune'));
  const slash = get('/salon-app/pune/')!;
  assert.equal(slash.status, 301);
  assert.equal(slash.headers.get('location'), 'https://craysalon.app/salon-app/pune');
  assert.equal(await get('/guides', 'HEAD')!.text(), '');
  assert.equal(get('/guides', 'POST'), null);
  assert.equal(get('/salon-app/atlantis'), null, 'unknown city falls through to the 404 page');
  assert.equal(get('/login'), null, 'static pages are untouched');
  assert.match(get('/sitemap.xml')!.headers.get('content-type')!, /xml/);
  assert.equal(get('/sitemap-cities.xml'), null);
  assert.equal(redirectFor(new URL('https://www.craysalon.app/guides')), 'https://craysalon.app/guides');
  assert.equal(redirectFor(new URL('http://craysalon.app/sitemap.xml')), 'https://craysalon.app/sitemap.xml');
  assert.equal(redirectFor(new URL('http://www.craysalon.app/blog?x=1')), 'https://craysalon.app/blog?x=1');
  assert.equal(redirectFor(new URL('https://craysalon.app/sitemap.xml')), null);
  assert.equal(redirectFor(new URL('http://127.0.0.1:8787/blog')), null, 'local preview is left alone');
});
