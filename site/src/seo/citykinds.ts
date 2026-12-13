// Each city is a small site of its own: an overview (/salon-app/<city>) and
// one page per kind of salon (/salon-app/<city>/barbershops, /beauty-parlours,
// /unisex-salons), with tabs between them. Each state with more than one
// city gets a page too (/salon-app/state/<state>).
//
// A kind page is written from what is true for that kind of salon in that
// place: the services and how often they come due, what the state's
// festivals mean for that kind of salon, the size of the city, and the plan
// that usually fits. Same rules as the city pages: no named salons, no local
// office, no language the app does not speak.

import { CITIES, nearby, type City, type StateInfo } from './cities.ts';
import { cta, esc, faqHtml, faqLd, plansTable, SITE, type Crumb, type Page } from './layout.ts';

export type KindKey = 'barbershops' | 'beauty-parlours' | 'unisex-salons';

interface Kind {
  key: KindKey;
  /** "Barbershop", as in "Barbershop app in Pune". */
  one: string;
  /** "barbershops", in running text. */
  many: string;
  tab: string;
  cycles: [string, string][];
  plan: 'Starter' | 'Growth' | 'Pro';
  planWhy: string;
  tier: Record<1 | 2 | 3, (c: City) => string>;
  /** What a festival means for this kind of salon, where it means something specific. */
  festival: Record<string, string>;
  faq: (c: City) => [string, string][];
}

const list = (xs: string[]): string =>
  xs.length <= 1 ? (xs[0] ?? '') : `${xs.slice(0, -1).join(', ')} and ${xs[xs.length - 1]}`;

export const KINDS: Kind[] = [
  {
    key: 'barbershops',
    one: 'Barbershop',
    many: 'barbershops',
    tab: 'Barbershops',
    cycles: [
      ['Haircut', 'every 3 to 5 weeks'],
      ['Beard trim and shaping', 'every 1 to 2 weeks'],
      ['Clean shave', 'weekly'],
      ['Hair colour', 'every 4 to 6 weeks'],
      ['Facial or clean-up', 'every 4 weeks'],
    ],
    plan: 'Starter',
    planWhy:
      'Most barbershops start on Starter: the branded app, booking, wallet, reminders and two staff logins cover a shop with one to three chairs. Move to Growth when you want add-ons at booking and win-back offers.',
    tier: {
      1: (c) =>
        `Men in ${esc(c.name)} fit a haircut around work: early mornings, lunch breaks and late evenings${c.areas ? `, whether they work in ${esc(c.areas[0])} or ${esc(c.areas[1])}` : ''}. Open those slots in the app and they book from their desk instead of walking past to whichever shop has no queue.`,
      2: (c) =>
        `Barbershops in ${esc(c.name)} are moving up: fades, beard styling, hair spas, and chains opening on the main roads. Regulars stay with the barber who knows their cut. The app keeps each customer's history, so whoever is free knows what they had last time.`,
      3: (c) =>
        `In ${esc(c.name)}, a barbershop's regulars are its neighbours. Most come every month, and many bring a son or a brother. A reminder on the right day keeps them on time, and refer and earn (on Pro) rewards the ones who bring someone new.`,
    },
    festival: {
      Eid: 'beard shaping and fresh cuts book up in the days before Eid',
      Diwali: 'men want a fresh cut in the week before Diwali',
      Deepavali: 'men want a fresh cut in the week before Deepavali',
      'Durga Puja': 'new looks before the Puja days, when everyone is out',
      Chhath: 'families gather for Chhath, and men come in for a cut before they travel',
      Onam: 'a cut and a shave before the Onam gatherings',
      Pongal: 'a fresh cut before Pongal',
      Navratri: 'styling for Garba and Dandiya nights',
      'Ganesh Chaturthi': 'cuts and beard work before the Ganpati days',
      Christmas: 'party-season cuts and grooming before Christmas',
      'New Year': 'party-season grooming before the New Year',
      Lohri: 'cuts before Lohri celebrations',
      Baisakhi: 'beard care and cuts before Baisakhi',
      Bihu: 'a fresh look for the Bihu celebrations',
    },
    faq: (c) => [
      [
        `Is there a barbershop app for ${c.name}?`,
        `Yes. Cray Salon gives a barbershop in ${c.name} its own app, with the shop's name and logo, for booking, a prepaid wallet and haircut reminders. You apply online; nobody needs to visit.`,
      ],
      [
        `Does it work for a one-chair barbershop in ${c.name}?`,
        `Yes. Starter is made for a small shop: ₹4,999 a month, no setup fee, with booking, wallet, reminders and two staff logins. Walk-ins still work as they do today.`,
      ],
      [
        'How do customers get the app?',
        'They install the Cray Salon app (Android now, iPhone soon) and scan your shop\'s QR code at the counter. From then on, the app is your shop\'s.',
      ],
    ],
  },
  {
    key: 'beauty-parlours',
    one: 'Beauty parlour',
    many: 'beauty parlours',
    tab: 'Beauty parlours',
    cycles: [
      ['Eyebrow threading', 'every 2 to 3 weeks'],
      ['Waxing', 'every 3 to 5 weeks'],
      ['Facial and clean-up', 'every 3 to 4 weeks'],
      ['Manicure and pedicure', 'every 2 to 4 weeks'],
      ['Root touch-up', 'every 4 to 6 weeks'],
    ],
    plan: 'Growth',
    planWhy:
      'Most beauty parlours choose Growth: on top of Starter it adds add-ons at booking (a hair spa with a cut, chosen by the customer, never pre-selected), birthday offers and win-back offers, with five staff logins.',
    tier: {
      1: (c) =>
        `Customers in ${esc(c.name)} have a parlour on every street${c.areas ? `, from ${esc(c.areas[0])} to ${esc(c.areas[2])}` : ''}, and most will go wherever has a slot. A parlour that lets them see its free slots and book at 11 at night, when they remember, keeps them. One that only answers the phone during the day loses them.`,
      2: (c) =>
        `${esc(c.name)} has seen big-brand salons open in its malls. A good local parlour keeps its customers on trust and on knowing them: her skin type, the shade of her colour, the bridal package her sister had. The app keeps all of it, and reminds her on the day she is due.`,
      3: (c) =>
        `In ${esc(c.name)}, a parlour's customers come by word of mouth: a sister, a neighbour, a colleague. Keep each one's history, remind her when she is due, and let her prepay for the season. The rest she will tell her friends.`,
    },
    festival: {
      'Karva Chauth': 'mehendi, facials and threading fill the week before Karva Chauth, so take bookings early',
      Teej: 'mehendi and make-up bookings before Teej',
      Diwali: 'party make-up, facials and hair in the fortnight before Diwali',
      Deepavali: 'facials and hair in the fortnight before Deepavali',
      'Durga Puja': 'facials, hair and make-up before the Puja days',
      Eid: 'mehendi and make-up on Chaand Raat and the days before Eid',
      Navratri: 'make-up and hair for Garba nights',
      Onam: 'hair and make-up for Onam, often with a traditional look',
      Pongal: 'facials and mehendi before Pongal',
      Bihu: 'make-up and hair for Bihu',
      Chhath: 'threading and facials before the family gathers for Chhath',
      Christmas: 'party make-up and hair before Christmas',
      'New Year': 'party make-up before the New Year',
      Gangaur: 'mehendi and make-up before Gangaur',
      Lohri: 'mehendi and party make-up before Lohri',
      'Ganesh Chaturthi': 'facials and hair before the Ganpati days',
      Bathukamma: 'hair and make-up for Bathukamma',
    },
    faq: (c) => [
      [
        `Is there a beauty parlour app for ${c.name}?`,
        `Yes. Cray Salon gives a beauty parlour in ${c.name} its own app, with the parlour's name and logo, for booking, prepaid packages and reminders when each service is due.`,
      ],
      [
        'Can I sell bridal and festival packages?',
        'You list your own services and prices, including bridal ones, and customers can prepay into their wallet. The money settles into your own Razorpay account.',
      ],
      [
        'Can my customers use it in Hindi?',
        'Yes. Each customer chooses English, हिन्दी or Hinglish, and her reminders and receipts follow that choice.',
      ],
    ],
  },
  {
    key: 'unisex-salons',
    one: 'Unisex salon',
    many: 'unisex salons',
    tab: 'Unisex salons',
    cycles: [
      ["Men's haircut", 'every 3 to 5 weeks'],
      ["Women's cut and blow-dry", 'every 6 to 8 weeks'],
      ['Colour and root touch-up', 'every 4 to 6 weeks'],
      ['Facial and clean-up', 'every 3 to 4 weeks'],
      ['Hair spa', 'every 2 to 4 weeks'],
    ],
    plan: 'Pro',
    planWhy:
      'Busy unisex salons usually choose Pro: unlimited staff logins, the retention dashboard that shows who is drifting away, refer and earn, and announcements to every customer. Growth suits a smaller team that does not need those yet.',
    tier: {
      1: (c) =>
        `A unisex salon in ${esc(c.name)} serves couples, families and office-goers, often on the same Saturday. With several stylists and dozens of services, nobody can remember who is due for what. The app does: each customer is reminded on the day their own service comes due.`,
      2: (c) =>
        `Unisex salons in ${esc(c.name)} are where families go together, and where the chains compete hardest. The owner needs to know who earns, who is coming back and who has drifted. The dashboard shows today's numbers; on Pro, the retention dashboard shows who is slipping away.`,
      3: (c) =>
        `In ${esc(c.name)}, a unisex salon is often the one place a whole family trusts. Keep that family coming back on time: everyone gets their own reminders, and one wallet top-up before the festival season decides where they all go.`,
    },
    festival: {},
    faq: (c) => [
      [
        `Is there a salon app for unisex salons in ${c.name}?`,
        `Yes. Cray Salon gives a unisex salon in ${c.name} its own app with the salon's name and logo, for booking, a prepaid wallet, reminders and refer and earn.`,
      ],
      [
        'How many staff logins do I get?',
        'Two on Starter, five on Growth and unlimited on Pro. Each login sees what its role needs.',
      ],
      [
        'Does Cray Salon manage stock?',
        'No. It is built for the customer side. Many salons keep their billing software for stock and add Cray Salon for the app, wallet and reminders.',
      ],
    ],
  },
];

export const KIND_KEYS = KINDS.map((k) => k.key);

// ------------------------------------------------------------------ states

/** A state gets a page when it has more than one city and its name is not a city's. */
export function statesWithPages(): StateInfo[] {
  const seen = new Map<StateInfo, number>();
  for (const c of CITIES) seen.set(c.state, (seen.get(c.state) ?? 0) + 1);
  return [...seen.entries()]
    .filter(([s, n]) => n > 1 && !CITIES.some((c) => c.name === s.name))
    .map(([s]) => s)
    .sort((a, b) => a.name.localeCompare(b.name));
}
export const stateHasPage = (s: StateInfo): boolean => statesWithPages().includes(s);
export const statePath = (s: StateInfo): string => `/salon-app/state/${s.slug}`;

/** Breadcrumbs down to a city: by city, its state (if it has a page), the city. */
export function cityCrumbs(city: City): Crumb[] {
  return [
    { name: 'Salon app by city', path: '/salon-app' },
    ...(stateHasPage(city.state) ? [{ name: city.state.name, path: statePath(city.state) }] : []),
    { name: city.name, path: `/salon-app/${city.slug}` },
  ];
}

/** The tabs that make a city's pages one small site. */
export function cityTabs(city: City, current: 'overview' | KindKey): string {
  const tab = (href: string, label: string, on: boolean) =>
    `<a href="${href}"${on ? ' aria-current="page"' : ''}>${esc(label)}</a>`;
  return `<nav class="city-tabs" aria-label="${esc(city.name)} pages">
${tab(`/salon-app/${city.slug}`, 'Overview', current === 'overview')}
${KINDS.map((k) => tab(`/salon-app/${city.slug}/${k.key}`, k.tab, current === k.key)).join('\n')}
</nav>`;
}

// ------------------------------------------------------------------ kind page

function kindTitle(k: Kind, city: City): string {
  const options = [
    `${k.one} App in ${city.name}: Booking & Wallet | Cray Salon`,
    `${k.one} App in ${city.name} | Cray Salon`,
    `${k.one} App, ${city.name} | Cray Salon`,
  ];
  return options.find((t) => t.length <= 60) ?? options[options.length - 1];
}

function kindDescription(k: Kind, city: City): string {
  const opts = [
    `${k.one} app in ${city.name}, ${city.state.name}, with your own name: booking, a prepaid wallet and reminders when each service is due. No setup fee.`,
    `${k.one} app in ${city.name} with your own name: booking, prepaid wallet and reminders when each service is due. No setup fee.`,
    `${k.one} app in ${city.name}: your own brand, booking, prepaid wallet and reminders. No setup fee.`,
  ];
  return opts.find((d) => d.length <= 160) ?? opts[opts.length - 1];
}

function seasonsFor(k: Kind, city: City): string {
  const st = city.state;
  const specific = st.festivals.filter((f) => k.festival[f]).map((f) => k.festival[f]);
  const intro = `In ${esc(st.name)}, ${esc(k.many)} are fullest around ${esc(list(st.festivals))}, and in the wedding season.`;
  const lines = specific.length
    ? `<ul>${specific.map((s) => `<li>${esc(s[0].toUpperCase() + s.slice(1))}.</li>`).join('')}</ul>`
    : '';
  return `<h2>Busy seasons for ${esc(k.many)} in ${esc(city.name)}</h2>
<p>${intro} The weeks before them are when a reminder and a prepaid offer matter most.</p>
${lines}
<p>Before each one, the owner's dashboard lists who is due, with a number to call or a WhatsApp message ready to send from your own phone, and customers can top up their wallet for the season. The money goes straight to your Razorpay account.</p>`;
}

export function cityKindPage(city: City, key: KindKey): Page {
  const k = KINDS.find((x) => x.key === key)!;
  const path = `/salon-app/${city.slug}/${k.key}`;
  const n = esc(city.name);
  const qa = k.faq(city);
  const near = nearby(city, 5);
  const others = KINDS.filter((x) => x !== k);
  const body = `${cityTabs(city, k.key)}
<article class="city">
<header class="page-head">
<p class="eyebrow">${esc(k.tab)} · ${n}, ${esc(city.state.name)}</p>
<h1>${esc(k.one)} app in ${n}</h1>
<p class="lede">Cray Salon is a <strong>${esc(k.one.toLowerCase())} app in ${n}</strong> that carries your own name, logo and colours. Your customers book a free slot, prepay into a wallet, and get a reminder on the day their service is due.</p>
<div class="cta-row"><a class="btn accent" href="/login?next=start">Get started <span class="arrow" aria-hidden="true">→</span></a><a class="btn ghost" href="#pricing">Prices</a></div>
</header>

<h2>${esc(k.many[0].toUpperCase() + k.many.slice(1))} in ${n}</h2>
<p>${k.tier[city.tier](city)}</p>

<h2>When your customers are due</h2>
<p>Set each service's cycle once, and every customer is reminded on the right day for what they had, by free push notification.</p>
<div class="tablewrap"><table>
<thead><tr><th scope="col">Service</th><th scope="col">Usually due</th></tr></thead>
<tbody>${k.cycles.map(([s, d]) => `<tr><th scope="row">${esc(s)}</th><td>${esc(d)}</td></tr>`).join('')}</tbody>
</table></div>
<p class="small">Starting points: adjust them to your own customers. Read more in <a href="/guides/salon-reminder-messages">salon reminder messages</a>.</p>

${seasonsFor(k, city)}

<h2 id="pricing">Which plan suits a ${esc(k.one.toLowerCase())} in ${n}</h2>
<p>${esc(k.planWhy)}</p>
${plansTable()}

${faqHtml(qa, `${k.one} app in ${city.name}: questions`)}

<section class="near" aria-labelledby="near-h"><h2 id="near-h">More for ${n}</h2>
<ul class="city-links">${others.map((x) => `<li><a href="/salon-app/${city.slug}/${x.key}">${esc(x.tab)} in ${n}</a></li>`).join('')}<li><a href="/salon-app/${city.slug}">Salon app in ${n}</a></li></ul>
${near.length ? `<h3 class="map-state">${esc(k.tab)} nearby</h3><ul class="city-links">${near.map((x) => `<li><a href="/salon-app/${x.slug}/${k.key}">${esc(x.name)}</a></li>`).join('')}</ul>` : ''}
</section>
<section class="related" aria-labelledby="rel-h"><h2 id="rel-h">Related reading</h2>
<ul class="rel-links">
<li><a href="/for/${k.key}">App for ${esc(k.many)}: every feature</a></li>
<li><a href="/guides/get-repeat-customers-salon">How to get repeat customers in a salon</a></li>
<li><a href="/blog">The Cray Salon blog</a></li>
</ul></section>
</article>
${cta()}`;

  return {
    path,
    title: kindTitle(k, city),
    description: kindDescription(k, city),
    crumbs: [...cityCrumbs(city), { name: k.tab, path }],
    body,
    keywords: {
      primary: `${k.one.toLowerCase()} app in ${city.name}`,
      short: [`${k.one.toLowerCase()} app ${city.name}`, `${k.one.toLowerCase()} software ${city.name}`],
      long: [
        `best ${k.one.toLowerCase()} app in ${city.name}`,
        `${k.one.toLowerCase()} booking app in ${city.name}`,
        `${k.one.toLowerCase()} customer reminder app ${city.name}`,
      ],
    },
    jsonld: [
      {
        '@type': 'Service',
        '@id': SITE + path + '#service',
        name: `Cray Salon: ${k.one.toLowerCase()} app in ${city.name}`,
        serviceType: `Branded customer app for ${k.many}`,
        provider: { '@id': SITE + '/#org' },
        areaServed: { '@type': 'City', name: city.name, containedInPlace: { '@type': 'State', name: city.state.name } },
      },
      faqLd(path, qa),
    ],
  };
}

// ------------------------------------------------------------------ state page

export function statePage(state: StateInfo): Page {
  const path = statePath(state);
  const cities = CITIES.filter((c) => c.state === state).sort((a, b) => a.tier - b.tier || a.name.localeCompare(b.name));
  const st = esc(state.name);
  const big = cities.filter((c) => c.tier < 3).map((c) => c.name);
  const qa: [string, string][] = [
    [
      `Is Cray Salon available everywhere in ${state.name}?`,
      `Yes, in every town in ${state.name}, listed here or not. It is an app: you apply online, and our team sets it up and calls you. Nobody needs to visit.`,
    ],
    [
      `What does a salon app cost in ${state.name}?`,
      'The same everywhere in India: Starter ₹4,999, Growth ₹8,999 or Pro ₹9,999 a month, or the year at 10% off. No setup fee.',
    ],
    [
      'Which languages does the app speak?',
      'English, हिन्दी and Hinglish. Each customer chooses their own, and their reminders and receipts follow it.',
    ],
  ];
  const langLine =
    state.hindi === 'yes'
      ? `Most customers in ${st} are at home in Hindi, and the app speaks it, along with Hinglish and English.`
      : `The app works in English, हिन्दी and Hinglish; each customer in ${st} picks their own.`;
  const body = `<header class="page-head">
<p class="eyebrow">Salon app · State</p>
<h1>Salon app in ${st}</h1>
<p class="lede">Cray Salon is a <strong>salon app in ${st}</strong> for barbershops, beauty parlours and unisex salons, with each salon's own name and logo. Pick your city for what changes there, or apply online from anywhere in ${st}.</p>
<div class="cta-row"><a class="btn accent" href="/login?next=start">Get started <span class="arrow" aria-hidden="true">→</span></a><a class="btn ghost" href="#cities">Find your city</a></div>
</header>
<h2 id="cities">Cities in ${st}</h2>
<ul class="city-links big">${cities.map((c) => `<li><a href="/salon-app/${c.slug}">${esc(c.name)}</a></li>`).join('')}</ul>

<h2>Salons in ${st}</h2>
<p>${big.length ? `From ${esc(list(big.slice(0, 4)))} to the smaller towns, ` : 'Across the state, '}salons in ${st} live on their regulars. The wedding season and ${esc(list(state.festivals))} fill the chairs; the rest of the year depends on customers coming back on time. Cray Salon reminds each one on the day they are due, holds their prepaid credit, and lets them book your free slots in two taps.</p>
<p>${langLine}</p>

<h2>By kind of salon</h2>
<ul class="rel-links">${KINDS.map((k) => `<li><a href="/salon-app/${cities[0].slug}/${k.key}">${esc(k.one)} app in ${esc(cities[0].name)}</a> · <a href="/for/${k.key}">every feature for ${esc(k.many)}</a></li>`).join('')}</ul>

<h2 id="pricing">Prices in ${st}</h2>
${plansTable()}
${faqHtml(qa, `Salon app in ${state.name}: questions`)}
${cta()}`;
  return {
    path,
    title: [`Salon App in ${state.name}: Every City | Cray Salon`, `Salon App in ${state.name} | Cray Salon`, `Salon App in ${state.name}`].find((t) => t.length <= 60)!,
    description: [
      `Salon app in ${state.name} for barbershops, beauty parlours and unisex salons in ${cities.length} cities: your own brand, booking, wallet and reminders.`,
      `Salon app in ${state.name} for barbershops, parlours and unisex salons: your own brand, booking, wallet and reminders.`,
    ].find((d) => d.length <= 160)!,
    crumbs: [
      { name: 'Salon app by city', path: '/salon-app' },
      { name: state.name, path },
    ],
    body,
    keywords: {
      primary: `salon app in ${state.name}`,
      short: [`salon app ${state.name}`, `salon software ${state.name}`],
      long: [`best salon app in ${state.name}`, `beauty parlour app in ${state.name}`],
    },
    jsonld: [
      {
        '@type': 'CollectionPage',
        '@id': SITE + path + '#page',
        name: `Salon app in ${state.name}`,
        hasPart: cities.map((c) => ({ '@type': 'WebPage', name: `Salon app in ${c.name}`, url: `${SITE}/salon-app/${c.slug}` })),
      },
      faqLd(path, qa),
    ],
  };
}
