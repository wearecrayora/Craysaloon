// The one layout for every page the Worker renders: the city pages, the
// guides, the comparison, the salon-type pages and the Hindi homepage.
//
// Each page is plain HTML with its own title, description, canonical URL,
// breadcrumbs and JSON-LD. There is no client-side rendering: search engines and
// AI crawlers get the whole page in the first response. The only script is the
// city finder on /salon-app, and the page works without it.

export const SITE = 'https://craysalon.app';
/** When the content of these pages last changed (the sitemap's lastmod). */
export const UPDATED = '2026-12-13';

export interface Crumb {
  name: string;
  path: string;
}

/** The searches a page is written to answer. The tests hold each page to them. */
export interface Keywords {
  /** The one phrase the title, the h1 and the opening paragraph must carry. */
  primary: string;
  /** Short, head-term searches (two or three words). */
  short: string[];
  /** Long-tail searches and questions the page answers in its text. */
  long: string[];
}

export interface Page {
  path: string;
  title: string;
  description: string;
  lang?: 'en' | 'hi';
  /** Other language versions of this page, hreflang to path. */
  alternates?: { hreflang: string; path: string }[];
  /** Breadcrumbs after Home. The last one is this page. */
  crumbs?: Crumb[];
  /** Everything inside <main>, after the breadcrumbs. */
  body: string;
  jsonld?: object[];
  keywords: Keywords;
  /** Extra script files (same origin only, the CSP allows nothing else). */
  scripts?: string[];
}

const ESC: Record<string, string> = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };
export function esc(s: string): string {
  return s.replace(/[&<>"']/g, (c) => ESC[c]);
}

export const rupees = (n: number): string => '₹' + n.toLocaleString('en-IN');

/** The plans, as public.plans holds them. Shown on many pages, so kept in one place. */
export const PLANS = [
  { key: 'starter', name: 'Starter', month: 4999, year: 53989, line: 'Branded app, booking, wallet, reminders, receipts, dashboard, 2 staff logins' },
  { key: 'growth', name: 'Growth', month: 8999, year: 97189, line: 'Everything in Starter, plus add-ons at booking, birthday and win-back offers, 5 staff logins' },
  { key: 'pro', name: 'Pro', month: 9999, year: 107989, line: 'Everything in Growth, plus refer and earn, retention dashboard, announcements, unlimited staff logins' },
] as const;

export function plansTable(): string {
  return `<div class="tablewrap"><table class="plans-t">
<thead><tr><th scope="col">Plan</th><th scope="col">Monthly</th><th scope="col">Yearly (10% off)</th><th scope="col">What you get</th></tr></thead>
<tbody>${PLANS.map((p) => `<tr><th scope="row">${p.name}</th><td class="num">${rupees(p.month)}<span class="per"> a month</span></td><td class="num">${rupees(p.year)}<span class="per"> a year, 10% off</span></td><td>${p.line}</td></tr>`).join('')}</tbody>
</table></div>
<p class="small">No setup fee on any plan. Prices are per salon. Your customers' payments go to your own Razorpay account, never to Crayora.</p>`;
}

export function breadcrumbLd(crumbs: Crumb[]): object {
  const all = [{ name: 'Home', path: '/' }, ...crumbs];
  return {
    '@type': 'BreadcrumbList',
    itemListElement: all.map((c, i) => ({ '@type': 'ListItem', position: i + 1, name: c.name, item: SITE + c.path })),
  };
}

export function faqLd(path: string, faqs: [string, string][]): object {
  return {
    '@type': 'FAQPage',
    '@id': SITE + path + '#faq',
    mainEntity: faqs.map(([q, a]) => ({
      '@type': 'Question',
      name: q,
      acceptedAnswer: { '@type': 'Answer', text: a.replace(/<[^>]+>/g, '') },
    })),
  };
}

export function faqHtml(faqs: [string, string][], heading = 'Questions salon owners ask'): string {
  return `<section class="faq-list" id="faq" aria-labelledby="faq-h">
<h2 id="faq-h">${heading}</h2>
${faqs.map(([q, a]) => `<details><summary>${esc(q)}</summary><p>${a}</p></details>`).join('\n')}
</section>`;
}

export function cta(lang: 'en' | 'hi' = 'en'): string {
  if (lang === 'hi') {
    return `<aside class="cta-band"><h2>अपने सैलून का ऐप आज ही शुरू कीजिए</h2>
<p>कोई सेटअप फ़ीस नहीं। आवेदन ऑनलाइन, पहला महीना भरते ही आपका सैलून बन जाता है।</p>
<a class="btn accent" href="/login?next=start">शुरू करें <span class="arrow" aria-hidden="true">→</span></a></aside>`;
  }
  return `<aside class="cta-band"><h2>Give your regulars a reason to come back</h2>
<p>Apply online in about ten minutes. No setup fee. Your salon is created as soon as the first payment is confirmed.</p>
<div class="cta-row"><a class="btn accent" href="/login?next=start">Get started <span class="arrow" aria-hidden="true">→</span></a>
<a class="btn ghost" href="/#pricing">See the plans</a></div></aside>`;
}

function crumbsHtml(crumbs: Crumb[], lang: 'en' | 'hi'): string {
  const all = [{ name: lang === 'hi' ? 'होम' : 'Home', path: '/' }, ...crumbs];
  return `<nav class="crumbs" aria-label="${lang === 'hi' ? 'आप यहाँ हैं' : 'Breadcrumb'}"><ol>${all
    .map((c, i) =>
      i === all.length - 1
        ? `<li aria-current="page">${esc(c.name)}</li>`
        : `<li><a href="${c.path}">${esc(c.name)}</a></li>`,
    )
    .join('')}</ol></nav>`;
}

export function renderPage(p: Page): string {
  const lang = p.lang ?? 'en';
  const url = SITE + p.path;
  const graph = [...(p.crumbs?.length ? [breadcrumbLd(p.crumbs)] : []), ...(p.jsonld ?? [])];
  const ld = graph.length
    ? `<script type="application/ld+json">${JSON.stringify({ '@context': 'https://schema.org', '@graph': graph }).replace(/</g, '\\u003c')}</script>`
    : '';
  const alt = (p.alternates ?? [])
    .map((a) => `<link rel="alternate" hreflang="${a.hreflang}" href="${SITE + a.path}">`)
    .join('\n');
  const hi = lang === 'hi';
  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(p.title)}</title>
<meta name="description" content="${esc(p.description)}">
<link rel="canonical" href="${url}">
${alt}
<meta name="robots" content="index, follow, max-image-preview:large, max-snippet:-1">
<meta name="theme-color" content="#0a1430">
<meta property="og:type" content="article">
<meta property="og:site_name" content="Cray Salon">
<meta property="og:locale" content="${hi ? 'hi_IN' : 'en_IN'}">
<meta property="og:url" content="${url}">
<meta property="og:title" content="${esc(p.title)}">
<meta property="og:description" content="${esc(p.description)}">
<meta property="og:image" content="${SITE}/img/og-owners.jpg">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="/img/favicon-32.png" sizes="32x32">
<link rel="apple-touch-icon" href="/img/apple-touch-icon.png">
<link rel="alternate" type="text/markdown" href="/llms.txt">
<link rel="stylesheet" href="/css/site.css">
<link rel="stylesheet" href="/css/pages.css">
${ld}
</head>
<body class="pages${hi ? ' hi' : ''}">
<a class="skip" href="#main">${hi ? 'मुख्य भाग पर जाएँ' : 'Skip to content'}</a>
<header class="top scrolled">
  <div class="wrap">
    <a class="brand" href="${hi ? '/hi' : '/'}"><img src="/img/logo-96.png" alt="" width="34" height="34"><span>Cray Salon<small>by Crayora</small></span></a>
    <nav class="nav" aria-label="${hi ? 'मुख्य' : 'Main'}">
      <a href="/guides">${hi ? 'गाइड' : 'Guides'}</a>
      <a href="/blog">${hi ? 'ब्लॉग' : 'Blog'}</a>
      <a href="/salon-app">${hi ? 'शहर' : 'Cities'}</a>
      <a href="/compare/salon-management-software">${hi ? 'तुलना' : 'Compare'}</a>
      <a href="/#pricing">${hi ? 'कीमत' : 'Pricing'}</a>
    </nav>
    <a class="login-link" href="/login">${hi ? 'लॉग इन' : 'Log in'}</a>
    <a class="btn small accent" href="/login?next=start">${hi ? 'शुरू करें' : 'Get started'}</a>
  </div>
</header>
<main id="main" class="page">
${p.crumbs?.length ? crumbsHtml(p.crumbs, lang) : ''}
${p.body}
</main>
<footer class="site pages-foot">
  <div class="wrap">
    <nav class="foot-grid" aria-label="${hi ? 'फ़ुटर' : 'Footer'}">
      <div><h2>Cray Salon</h2><a href="/">Home</a><a href="/hi" lang="hi" hreflang="hi">हिन्दी</a><a href="/#features">Features</a><a href="/#pricing">Pricing</a><a href="/login">Log in</a></div>
      <div><h2>For your salon</h2><a href="/for/barbershops">Barbershops</a><a href="/for/beauty-parlours">Beauty parlours</a><a href="/for/unisex-salons">Unisex salons</a><a href="/compare/salon-management-software">Compare</a></div>
      <div><h2>Guides</h2><a href="/guides/get-repeat-customers-salon">Repeat customers</a><a href="/guides/salon-prepaid-wallet">Prepaid wallet</a><a href="/guides/salon-reminder-messages">Reminder messages</a><a href="/guides">All guides</a><a href="/blog">Blog</a></div>
      <div><h2>Cities</h2><a href="/salon-app/delhi">Delhi</a><a href="/salon-app/mumbai">Mumbai</a><a href="/salon-app/bengaluru">Bengaluru</a><a href="/salon-app/bhubaneswar">Bhubaneswar</a><a href="/salon-app">All cities</a></div>
      <div><h2>Legal</h2><a href="/salon-terms">Salon terms</a><a href="/privacy">Privacy</a><a href="https://join.craysalon.app/privacy">Customer privacy</a><a href="/sitemap">Site map</a><a href="mailto:hello@craysalon.app">hello@craysalon.app</a></div>
    </nav>
    <span class="made-line"><a class="made-logo" href="https://www.crayoratech.com" rel="noopener">Developed by <img src="/img/brand/crayora-dark-80.webp" alt="Crayora" width="151" height="40" loading="lazy"></a> · © Crayora, India</span>
  </div>
</footer>
${(p.scripts ?? []).map((s) => `<script src="${s}" defer></script>`).join('\n')}
</body>
</html>`;
}
