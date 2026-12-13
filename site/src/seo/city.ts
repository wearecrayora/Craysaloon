// /salon-app (every city, with a finder) and /salon-app/<city>.
//
// The pages are built from facts about the city (its state, that state's busy
// seasons, whether customers there are at home in Hindi, whether it is a metro)
// so each one says something true and specific, not the same paragraph with
// the name swapped. Nothing here names a salon or claims a local office.

import { CITIES, byState, nearby, type City } from './cities.ts';
import { cityCrumbs, cityTabs, stateHasPage, statePath } from './citykinds.ts';
import { cta, esc, faqHtml, faqLd, plansTable, SITE, type Page } from './layout.ts';

const list = (xs: string[]): string =>
  xs.length <= 1 ? (xs[0] ?? '') : `${xs.slice(0, -1).join(', ')} and ${xs[xs.length - 1]}`;

/** The first title that fits in 60 characters, longest first. */
export function cityTitle(city: City): string {
  const n = city.name;
  const options = [
    `Salon App in ${n}: Booking, Wallet, Reminders | Cray Salon`,
    `Salon App in ${n}: Booking & Wallet | Cray Salon`,
    `Salon App in ${n} | Cray Salon`,
  ];
  return options.find((t) => t.length <= 60) ?? options[options.length - 1];
}

function description(city: City): string {
  const n = city.name;
  const long = `A salon app in ${n} with your own name and logo: online booking, a prepaid wallet, visit reminders and refer and earn. No setup fee, start online.`;
  return long.length <= 160 ? long : `Your salon's own app in ${n}: booking, prepaid wallet, reminders and refer and earn. No setup fee, apply online.`;
}

function opening(city: City): string {
  const n = esc(city.name);
  const aka = city.aka ? ` (${esc(city.aka)})` : '';
  const where =
    city.tier === 1 && city.areas
      ? `Whether your salon is in ${esc(list(city.areas.slice(0, 3)))} or anywhere else in ${n}, `
      : `From a one-chair barbershop to a busy parlour in ${n}, `;
  return `<p class="lede">Cray Salon is a <strong>salon app in ${n}</strong>${aka} that carries your salon's own name, logo and colours.
${where}your customers book, pay into a prepaid wallet and get a reminder when they are due, all in an app that feels like it is yours, not a marketplace's.</p>`;
}

function whyHere(city: City): string {
  const n = esc(city.name);
  if (city.tier === 1) {
    return `<h2>Why regulars drift away in ${n}</h2>
<p>In a city the size of ${n}, your customers pass three other salons on the way to yours. Most of them are not unhappy, they simply forget, or a new place opens nearer the office. Discount apps make it worse: they teach customers to shop on price and send them to whoever is cheapest that week.</p>
<p>Your own app does the opposite. It sits on the customer's phone with your name on it, reminds them on the right day, holds the credit they already paid you, and lets them book your free slot in two taps. They have no reason to look elsewhere.</p>`;
  }
  if (city.tier === 2) {
    return `<h2>Why regulars matter more in ${n} now</h2>
<p>${n} has more salons every year, and the national chains are opening here too. They compete with offers and apps. A good local salon wins on trust and on knowing its customers, but only if those customers keep coming back on time.</p>
<p>Cray Salon gives you what the chains have, an app with your name on it, without the chain's costs. You keep every customer's history, remind them when they are due, and let them prepay so the next visit is already decided.</p>`;
  }
  return `<h2>How a salon in ${n} keeps its regulars</h2>
<p>In ${n}, most of a salon's income comes from people who already know it, and new customers arrive by word of mouth. Two things decide how the month goes: whether your regulars come back on time, and whether they bring a friend.</p>
<p>Cray Salon helps with both. Each customer gets a reminder when they are due, so a monthly haircut does not quietly become a two-month one. And with refer and earn (on the Pro plan), a customer who brings a friend is rewarded, but only after the friend's first visit is completed and paid, so you never pay for a referral that did not walk in.</p>`;
}

function language(city: City): string {
  const n = esc(city.name);
  switch (city.state.hindi) {
    case 'yes':
      return `<p>Most customers in ${n} are at home in Hindi, and the app speaks it: each customer can choose <strong>हिन्दी</strong>, Hinglish or English, and their reminders and receipts follow that choice.</p>`;
    case 'some':
      return `<p>Customers in ${n} move between languages all day. The app works in English, <strong>हिन्दी</strong> and Hinglish, and each customer picks their own, so the reminder reads the way they talk.</p>`;
    default:
      return `<p>The app works in English, with <strong>हिन्दी</strong> and Hinglish for the customers who prefer them. Your salon's name, services and prices appear exactly as you enter them.</p>`;
  }
}

function seasons(city: City): string {
  const n = esc(city.name);
  const st = esc(city.state.name);
  const f = city.state.festivals.map(esc);
  return `<h2>Busy seasons in ${st}</h2>
<p>Salons in ${n} know the calendar: ${esc(list(city.state.festivals))}, and the wedding season, decide how full the chairs are. The weeks before them are when a reminder matters most.</p>
<ul>
<li><strong>Before ${f[0]}</strong>, the dashboard shows who is due or overdue, with a number to call or a WhatsApp message ready to send from your own phone.</li>
<li><strong>Prepaid packages</strong> sell best before a festival: a customer who tops up ₹5,000 for the season has already chosen your salon for it. The money goes straight to your Razorpay account.</li>
<li><strong>Your free slots</strong> show in the app, so customers book themselves instead of calling while you are busy with a client.</li>
</ul>`;
}

function kinds(city: City): string {
  const n = esc(city.name);
  return `<h2>Built for every kind of salon in ${n}</h2>
<div class="kinds">
<article><h3><a href="/salon-app/${city.slug}/barbershops">Barbershops in ${n}</a></h3>
<p>Men come back every three to five weeks, if somebody reminds them. Set each service's cycle once (a haircut every 4 weeks, a beard trim every 2) and the app reminds each customer on the right day.</p></article>
<article><h3><a href="/salon-app/${city.slug}/beauty-parlours">Beauty parlours in ${n}</a></h3>
<p>Facials, threading, waxing and bridal packages each have their own rhythm. Customers book their own slot, see what they paid for, and on Growth and Pro they can add a service at booking if they want one. Nothing is ever pre-selected for them.</p></article>
<article><h3><a href="/salon-app/${city.slug}/unisex-salons">Unisex salons in ${n}</a></h3>
<p>More staff, more services, more customers to keep track of. Stylists get their own logins (2 on Starter, 5 on Growth, unlimited on Pro), the owner sees today's numbers, and on Pro the retention dashboard shows who is drifting away before they are gone.</p></article>
</div>`;
}

function faqs(city: City): [string, string][] {
  const n = city.name;
  return [
    [
      `Is Cray Salon available in ${n}?`,
      `Yes. Cray Salon works for salons anywhere in India, including ${n}. You apply online, our team sets up your app and calls you before it goes live. Nobody needs to visit.`,
    ],
    [
      `How much does a salon app cost in ${n}?`,
      `The same as everywhere in India: Starter ₹4,999, Growth ₹8,999 or Pro ₹9,999 a month, or the year at 10% off. There is no setup fee.`,
    ],
    [
      `Can my customers in ${n} pay by UPI?`,
      `Yes. Wallet top-ups and online payments go through your salon's own Razorpay account, which takes UPI, cards and netbanking. Customers can also pay at the counter as they do today.`,
    ],
    [
      `Do my customers need to download an app?`,
      `Yes, the Cray Salon app (Android now, iPhone soon). When a customer scans your salon's QR code, the app becomes your salon's, with your name and colours.`,
    ],
    [
      `How long does it take to start?`,
      `About ten minutes to apply. After the first payment your salon is created at once, and our team usually switches it on within one working day.`,
    ],
  ];
}

export function cityPage(city: City): Page {
  const path = `/salon-app/${city.slug}`;
  const n = esc(city.name);
  const near = nearby(city);
  const qa = faqs(city);
  const body = `${cityTabs(city, 'overview')}
<article class="city">
<header class="page-head">
<p class="eyebrow">Salon app · ${stateHasPage(city.state) ? `<a href="${statePath(city.state)}">${esc(city.state.name)}</a>` : esc(city.state.name)}</p>
<h1>Salon app in ${n}, with your salon's own name</h1>
${opening(city)}
<div class="cta-row"><a class="btn accent" href="/login?next=start">Get started <span class="arrow" aria-hidden="true">→</span></a><a class="btn ghost" href="#pricing">Prices</a></div>
</header>

${whyHere(city)}

<h2>What your ${n} salon gets</h2>
<ul class="ticks">
<li><strong>An app with your logo and colours.</strong> Customers scan your QR once; after that it is your salon's app.</li>
<li><strong>Online booking</strong> from your real free slots, with your opening hours and holidays.</li>
<li><strong>A prepaid wallet.</strong> Customers top up online; the money settles into your own Razorpay account. Credit can only be spent at your salon.</li>
<li><strong>Visit reminders</strong> on the day each customer is due, by push notification, free of message charges.</li>
<li><strong>Digital receipts</strong> and a visit history for every customer.</li>
<li><strong>Today's numbers</strong> on the owner's dashboard, and a list of who is due with numbers to call.</li>
</ul>
${language(city)}

${seasons(city)}

${kinds(city)}

<h2 id="pricing">Salon app price in ${n}</h2>
${plansTable()}

<h2>How to start from ${n}</h2>
<ol class="steps-list">
<li><strong>Apply online.</strong> Your plan, your number (checked with a one-time code), your services, prices and hours, and your logo.</li>
<li><strong>Pay the first month.</strong> Your salon is created as soon as the payment is confirmed. No setup fee.</li>
<li><strong>Go live.</strong> We connect your Razorpay account, check your branding and call you. Then you print your QR and your regulars join.</li>
</ol>

${faqHtml(qa, `Salon app in ${n}: questions`)}

${
  near.length
    ? `<section class="near" aria-labelledby="near-h"><h2 id="near-h">Salon app in other ${esc(city.state.name)} cities</h2>
<ul class="city-links">${near.map((x) => `<li><a href="/salon-app/${x.slug}">${esc(x.name)}</a></li>`).join('')}</ul></section>`
    : ''
}
<section class="related" aria-labelledby="rel-h"><h2 id="rel-h">Related reading</h2>
<ul class="rel-links">
<li><a href="/guides/get-repeat-customers-salon">How to get repeat customers in a salon</a></li>
<li><a href="/guides/salon-prepaid-wallet">Prepaid wallet and packages for salons</a></li>
<li><a href="/guides/salon-reminder-messages">Salon reminder messages that bring customers back</a></li>
<li><a href="/compare/salon-management-software">Cray Salon or salon management software?</a></li>
<li><a href="/salon-app">Salon app in every city</a></li>
</ul></section>
</article>
${cta()}`;

  return {
    path,
    title: cityTitle(city),
    description: description(city),
    crumbs: cityCrumbs(city),
    body,
    keywords: {
      primary: `salon app in ${city.name}`,
      short: [`salon app ${city.name}`, `salon software ${city.name}`],
      long: [
        `salon booking app in ${city.name}`,
        `salon app with prepaid wallet in ${city.name}`,
        `app for beauty parlour in ${city.name}`,
        `app for barbershop in ${city.name}`,
        `salon app price in ${city.name}`,
      ],
    },
    jsonld: [
      {
        '@type': 'Service',
        '@id': SITE + path + '#service',
        name: `Cray Salon: salon app in ${city.name}`,
        serviceType: 'Branded customer app for salons',
        provider: { '@id': SITE + '/#org' },
        areaServed: {
          '@type': 'City',
          name: city.name,
          ...(city.aka ? { alternateName: city.aka } : {}),
          containedInPlace: { '@type': 'State', name: city.state.name, containedInPlace: { '@type': 'Country', name: 'India' } },
        },
        offers: { '@type': 'AggregateOffer', priceCurrency: 'INR', lowPrice: 4999, highPrice: 9999, offerCount: 3 },
      },
      faqLd(path, qa),
    ],
  };
}

export function cityHub(): Page {
  const groups = byState();
  const metros = CITIES.filter((x) => x.tier === 1);
  const body = `<header class="page-head">
<p class="eyebrow">Across India</p>
<h1>Salon app in your city</h1>
<p class="lede">Cray Salon is a <strong>salon app in your city</strong>, wherever in India your salon is. You apply online, nobody needs to visit, and the price is the same everywhere. Pick your city to see what changes for a salon there: the busy seasons, the languages your customers use, and how to start.</p>
</header>

<div class="finder" role="search">
<label for="city-q">Find your city</label>
<input id="city-q" type="search" placeholder="Type a city, e.g. Bhubaneswar" autocomplete="off" data-city-filter>
<p class="small" data-city-count aria-live="polite">${CITIES.length} cities in ${groups.length} states and union territories.</p>
</div>

<h2>Metro cities</h2>
<ul class="city-links big">${metros.map((x) => `<li data-city="${esc(x.name.toLowerCase())} ${esc((x.aka ?? '').toLowerCase())}"><a href="/salon-app/${x.slug}">${esc(x.name)}</a></li>`).join('')}</ul>

<h2>Every city, by state</h2>
<div class="states">
${groups
  .map(
    (g) => `<section class="state" id="${g.state.slug}" data-state><h3>${stateHasPage(g.state) ? `<a href="${statePath(g.state)}">${esc(g.state.name)}</a>` : esc(g.state.name)}</h3>
<ul class="city-links">${g.cities.map((x) => `<li data-city="${esc(x.name.toLowerCase())} ${esc((x.aka ?? '').toLowerCase())} ${esc(g.state.name.toLowerCase())}"><a href="/salon-app/${x.slug}">${esc(x.name)}</a></li>`).join('')}</ul></section>`,
  )
  .join('\n')}
</div>
<p class="none" data-city-none hidden>No page for that city yet, but Cray Salon works there too: it is an app, and you apply online. <a href="/login?next=start">Start your application</a>.</p>

<h2>Your city is not listed?</h2>
<p>Cray Salon works in every town in India. These pages exist to answer the questions owners ask about their own city; a salon in a city that is not listed gets exactly the same app, price and support.</p>
${cta()}`;

  return {
    path: '/salon-app',
    title: 'Salon App in Your City: Every City in India | Cray Salon',
    description: `Find Cray Salon in your city: a salon app with your own brand for salons in ${CITIES.length} Indian cities and every town. Booking, wallet, reminders. No setup fee.`,
    crumbs: [{ name: 'Salon app by city', path: '/salon-app' }],
    body,
    scripts: ['/js/cities.js'],
    keywords: {
      primary: 'salon app in your city',
      short: ['salon app India', 'salon software India'],
      long: ['salon app near me', 'best salon app in India for salon owners'],
    },
    jsonld: [
      {
        '@type': 'CollectionPage',
        '@id': SITE + '/salon-app#page',
        name: 'Salon app in your city',
        about: { '@id': SITE + '/#app' },
        hasPart: CITIES.map((x) => ({ '@type': 'WebPage', name: `Salon app in ${x.name}`, url: `${SITE}/salon-app/${x.slug}` })),
      },
    ],
  };
}
