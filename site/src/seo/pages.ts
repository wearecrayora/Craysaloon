// The comparison page, the three salon-type pages and the Hindi homepage.

import { CITIES } from './cities.ts';
import { cta, esc, faqHtml, faqLd, plansTable, rupees, PLANS, SITE, type Keywords, type Page } from './layout.ts';

// ---------------------------------------------------------------- compare

export function comparePage(): Page {
  const path = '/compare/salon-management-software';
  const qa: [string, string][] = [
    [
      'Is Cray Salon salon management software?',
      'Partly. It handles bookings, customer records, receipts, a prepaid wallet, staff logins and the day\'s numbers. Its focus is the customer\'s side: your own branded app that brings regulars back. It does not do stock or inventory.',
    ],
    [
      'Can I use Cray Salon with my billing software?',
      'Yes. Many salons keep their billing or POS software for inventory and accounts, and use Cray Salon for the customer app, reminders, wallet and referrals.',
    ],
    [
      'Why is Cray Salon priced higher than basic salon software?',
      'Because you get an app in your salon\'s own name, logo and colours for your customers, not just a screen for the front desk. Basic software helps you run the day; Cray Salon is built to bring the customer back next month.',
    ],
  ];
  const body = `<header class="page-head">
<p class="eyebrow">Compare</p>
<h1>Cray Salon vs salon management software</h1>
<p class="lede">Comparing <strong>Cray Salon vs salon management software</strong> is really comparing two jobs. Salon software runs the front desk: billing, stock, staff. Cray Salon gives your customers an app in your salon's own name, so they book, prepay and come back. Some salons need one, many use both.</p>
</header>

<h2>Four ways salons in India run today</h2>
<div class="tablewrap"><table class="cmp">
<thead><tr><th scope="col"></th><th scope="col">Notebook + WhatsApp</th><th scope="col">Billing / POS software</th><th scope="col">Booking marketplace</th><th scope="col" class="us">Cray Salon</th></tr></thead>
<tbody>
<tr><th scope="row">Main job</th><td>Talking to customers</td><td>Running the front desk</td><td>Finding new customers</td><td class="us">Bringing customers back</td></tr>
<tr><th scope="row">Customer app in your brand</th><td>No</td><td>Rarely, usually a top-tier add-on</td><td>No, you are listed among others</td><td class="us">Yes, on every plan</td></tr>
<tr><th scope="row">Customers book themselves</th><td>No</td><td>Often, on a web page</td><td>Yes, in the marketplace's app</td><td class="us">Yes, in your app</td></tr>
<tr><th scope="row">Reminder on each customer's due day</th><td>If you remember</td><td>Often, by paid SMS</td><td>Not for your regulars</td><td class="us">Yes, free push, per service</td></tr>
<tr><th scope="row">Prepaid wallet</th><td>Notebook</td><td>Sometimes</td><td>No</td><td class="us">Yes, into your own Razorpay</td></tr>
<tr><th scope="row">Refer and earn, paid only after a real visit</th><td>No</td><td>Rarely</td><td>No</td><td class="us">Yes (Pro)</td></tr>
<tr><th scope="row">Stock and inventory</th><td>No</td><td>Yes</td><td>No</td><td class="us">No</td></tr>
<tr><th scope="row">Who owns the customer</th><td>You</td><td>You</td><td>The marketplace</td><td class="us">You</td></tr>
<tr><th scope="row">Typical cost</th><td>Free</td><td>About ₹700 to ₹3,000 a month</td><td>Commission per booking</td><td class="us">${rupees(PLANS[0].month)} to ${rupees(PLANS[2].month)} a month</td></tr>
</tbody></table></div>
<p class="small">Typical figures from publicly listed Indian salon software prices in December 2026. Products differ; check each one for what you need.</p>

<h2>When salon management software is the better choice</h2>
<p>If your biggest problem is the front desk, such as billing, GST invoices, stock of products and staff commissions, a billing and POS tool is the right first purchase, and it costs less. Cray Salon does not manage inventory.</p>

<h2>When Cray Salon is the better choice</h2>
<p>If your chairs are empty on weekdays and your regulars come less often than they should, the problem is not the front desk. It is that customers forget you between visits. Cray Salon puts your salon on their phone, with your name on it, reminds them on the day they are due, holds the credit they prepaid, and rewards them for bringing friends.</p>

<h2>Why not a marketplace?</h2>
<p>Marketplace apps bring new customers, but they bring them to a list where you sit next to every salon nearby, sorted by price and discount. The customer belongs to the marketplace. In your own app, the customer sees only you.</p>

<h2>Using both</h2>
<p>Many salons keep their billing software for the counter and add Cray Salon for the customer side. They do different jobs, so there is little overlap.</p>

<h2 id="pricing">Cray Salon prices</h2>
${plansTable()}
${faqHtml(qa)}
<section class="related" aria-labelledby="rel-h"><h2 id="rel-h">Related reading</h2>
<ul class="rel-links">
<li><a href="/guides/salon-app-vs-whatsapp">Does a salon need its own app, or is WhatsApp enough?</a></li>
<li><a href="/guides/get-repeat-customers-salon">How to get repeat customers in a salon</a></li>
<li><a href="/salon-app">Salon app in your city</a></li>
</ul></section>
${cta()}`;
  return {
    path,
    title: 'Cray Salon vs Salon Management Software | Cray Salon',
    description:
      'Cray Salon vs salon management software, billing tools, marketplaces and WhatsApp: what each does, what it costs, and which a salon in India needs.',
    crumbs: [
      { name: 'Compare', path },
    ],
    body,
    keywords: {
      primary: 'Cray Salon vs salon management software',
      short: ['salon management software', 'salon software India', 'salon POS'],
      long: [
        'best salon software in India',
        'salon software with customer app',
        'salon management software alternative',
        'salon app vs salon software',
      ],
    },
    jsonld: [faqLd(path, qa)],
  };
}

// ---------------------------------------------------------------- salon types

interface Kind {
  slug: string;
  name: string; // plural, for headings
  title: string;
  description: string;
  h1: string;
  art: string;
  keywords: Keywords;
  intro: string;
  points: [string, string][];
  services: string;
  faqs: [string, string][];
}

const KINDS: Kind[] = [
  {
    slug: 'barbershops',
    name: 'Barbershops',
    title: 'App for Barbershops: Booking, Reminders, Wallet | Cray Salon',
    description:
      'An app for barbershops in India with your shop\'s own name: walk-in friendly booking, haircut and beard reminders, prepaid credit and refer and earn.',
    h1: 'An app for barbershops, with your shop\'s own name',
    art: '/img/i8/barbershop.webp',
    keywords: {
      primary: 'app for barbershops',
      short: ['barbershop app', 'barber booking app', 'barber shop software'],
      long: ['barbershop app with reminders', 'app for men\'s salon in India', 'barber shop customer app'],
    },
    intro:
      'Cray Salon is an <strong>app for barbershops</strong> that carries your shop\'s name, logo and colours. Your regulars book a slot instead of waiting, get a reminder when their haircut or beard trim is due, and keep prepaid credit with you.',
    points: [
      ['Reminders on the right day', 'Set a haircut to every 4 weeks and a beard trim to every 2. Each customer is reminded on the day they are due, by free push notification.'],
      ['Fewer customers waiting', 'Customers see your free slots and book themselves, so Saturday evening is planned, not a queue. Walk-ins still work as they do today.'],
      ['Prepaid credit', 'Regulars top up once and pay from their wallet each visit. The money settles into your own Razorpay account.'],
      ['Know who stopped coming', 'The dashboard lists who is due or overdue, with a number to call or a WhatsApp message ready to send.'],
    ],
    services: 'Haircut, beard trim and styling, shave, hair colour, head massage, facial and clean-up, hair spa.',
    faqs: [
      ['Is Cray Salon only for big salons?', 'No. Starter is made for a small shop: an app with your name, booking, wallet, reminders and two staff logins, for ₹4,999 a month.'],
      ['Can walk-in customers use it?', 'Yes. A walk-in customer can scan your QR code while they wait, and next time they can book, prepay and get reminders.'],
    ],
  },
  {
    slug: 'beauty-parlours',
    name: 'Beauty parlours',
    title: 'App for Beauty Parlours: Booking & Wallet | Cray Salon',
    description:
      'An app for beauty parlours in India in your parlour\'s own name: online booking, facial and threading reminders, prepaid packages, birthday offers.',
    h1: 'An app for beauty parlours, in your parlour\'s own name',
    art: '/img/i8/dryer.webp',
    keywords: {
      primary: 'app for beauty parlours',
      short: ['beauty parlour app', 'parlour booking app', 'beauty salon app'],
      long: ['beauty parlour software in India', 'parlour ke liye app', 'app for ladies salon with booking'],
    },
    intro:
      'Cray Salon is an <strong>app for beauty parlours</strong> with your parlour\'s own name, logo and colours. Customers book their own slot, prepay for packages, and get a reminder when their facial, threading or touch-up is due, in English, हिन्दी or Hinglish.',
    points: [
      ['Every service on its own cycle', 'Threading every 3 weeks, a facial every 4, root touch-up every 5. Each customer is reminded on the right day for what she had.'],
      ['Packages and prepaid credit', 'Sell a wallet top-up with a bonus before the festival or wedding season. Paid credit never expires; you choose how long the bonus lasts.'],
      ['Add-ons she chooses', 'On Growth and Pro, customers can add a service at booking, such as a hair spa with a cut. Nothing is ever pre-selected for her.'],
      ['Birthday offers', 'On Growth and Pro, each customer gets your birthday offer once a year, a few days before her birthday.'],
    ],
    services: 'Threading, waxing, facial and clean-up, manicure and pedicure, hair cut and colour, hair spa, bridal and party make-up, mehendi.',
    faqs: [
      ['Can my customers use the app in Hindi?', 'Yes. Each customer chooses English, हिन्दी or Hinglish, and her reminders and receipts follow that choice.'],
      ['Can I sell bridal packages?', 'You can list bridal services with your own prices, and customers can prepay into their wallet. The money settles into your own Razorpay account.'],
    ],
  },
  {
    slug: 'unisex-salons',
    name: 'Unisex salons',
    title: 'App for Unisex Salons: Staff, Booking, Wallet | Cray Salon',
    description:
      'An app for unisex salons in India: your brand, online booking across stylists, staff logins, prepaid wallet, retention dashboard and refer and earn.',
    h1: 'An app for unisex salons with many stylists and many regulars',
    art: '/img/i8/calendar.webp',
    keywords: {
      primary: 'app for unisex salons',
      short: ['unisex salon app', 'salon app with staff login', 'salon CRM'],
      long: ['salon software for multiple stylists', 'unisex salon booking app India', 'salon retention dashboard'],
    },
    intro:
      'Cray Salon is an <strong>app for unisex salons</strong> that serve everyone and run several chairs at once. Your customers get an app with your salon\'s name; your team gets logins; you get the numbers that show who is coming back and who is drifting away.',
    points: [
      ['Logins for the team', '2 staff logins on Starter, 5 on Growth, unlimited on Pro. Each login sees what that role needs.'],
      ['What earns', 'On Growth and Pro, see revenue by stylist, tips and your top services.'],
      ['Retention dashboard', 'On Pro, see who is drifting away before they are gone, and win them back with one offer.'],
      ['Refer and earn', 'On Pro, customers bring friends, and the reward is released only after the friend\'s first visit is completed and paid.'],
    ],
    services: 'Haircuts for men and women, colour and treatments, beard and shave, skin and facials, nails, spa services.',
    faqs: [
      ['Can each stylist have their own login?', 'Yes: 2 staff logins on Starter, 5 on Growth and unlimited on Pro.'],
      ['Does Cray Salon handle stock and inventory?', 'No. It is built for the customer side. Many salons keep their billing software for stock and add Cray Salon for the app, wallet and reminders.'],
    ],
  },
];

export const KIND_SLUGS = KINDS.map((k) => k.slug);

export function kindPage(slug: string): Page | null {
  const k = KINDS.find((x) => x.slug === slug);
  if (!k) return null;
  const path = `/for/${k.slug}`;
  const cities = CITIES.filter((x) => x.tier === 1).concat(CITIES.filter((x) => x.tier === 2).slice(0, 10));
  const body = `<header class="page-head">
<p class="eyebrow">For ${esc(k.name.toLowerCase())}</p>
<h1>${esc(k.h1)}</h1>
<p class="lede">${k.intro}</p>
<img class="art" src="${k.art}" alt="" width="96" height="96">
<div class="cta-row"><a class="btn accent" href="/login?next=start">Get started <span class="arrow" aria-hidden="true">→</span></a><a class="btn ghost" href="#pricing">Prices</a></div>
</header>
<div class="points">${k.points.map(([h, p]) => `<article><h2>${esc(h)}</h2><p>${esc(p)}</p></article>`).join('')}</div>
<h2>Services you can list</h2>
<p>${esc(k.services)} You set your own names, prices and durations, and change them any time.</p>
<h2 id="pricing">Prices</h2>
${plansTable()}
${faqHtml(k.faqs)}
<section class="near" aria-labelledby="near-h"><h2 id="near-h">${esc(k.name)} in your city</h2>
<ul class="city-links">${cities.map((x) => `<li><a href="/salon-app/${x.slug}">${esc(x.name)}</a></li>`).join('')}<li><a href="/salon-app">All cities</a></li></ul></section>
<section class="related" aria-labelledby="rel-h"><h2 id="rel-h">Related reading</h2>
<ul class="rel-links">
${KINDS.filter((x) => x !== k).map((x) => `<li><a href="/for/${x.slug}">App for ${esc(x.name.toLowerCase())}</a></li>`).join('')}
<li><a href="/guides/salon-reminder-messages">Salon reminder messages: timing and templates</a></li>
<li><a href="/guides/salon-prepaid-wallet">Prepaid wallet and packages for salons</a></li>
</ul></section>
${cta()}`;
  return {
    path,
    title: k.title,
    description: k.description,
    crumbs: [{ name: `For ${k.name.toLowerCase()}`, path }],
    body,
    keywords: k.keywords,
    jsonld: [faqLd(path, k.faqs)],
  };
}

// ---------------------------------------------------------------- Hindi homepage

export function hindiHome(): Page {
  const path = '/hi';
  const qa: [string, string][] = [
    ['क्या कोई सेटअप फ़ीस है?', 'नहीं। मासिक हो या सालाना, सेटअप फ़ीस कभी नहीं। आवेदन करते समय पहला महीना (या 10% छूट के साथ पूरा साल) भरते हैं, और भुगतान पक्का होते ही आपका सैलून बन जाता है।'],
    ['ग्राहकों का पैसा कहाँ जाता है?', 'सीधे आपके सैलून के अपने Razorpay खाते में, और वहाँ से आपके बैंक में। Crayora आपके ग्राहकों का पैसा कभी अपने पास नहीं रखता। वॉलेट का क्रेडिट सिर्फ़ आपके सैलून में चलता है।'],
    ['क्या ऐप हिन्दी में चलता है?', 'हाँ। हर ग्राहक अंग्रेज़ी, हिन्दी या हिंग्लिश चुन सकता है, और उसके रिमाइंडर और रसीदें उसी भाषा में आती हैं।'],
    ['क्या ग्राहकों को ऐप डाउनलोड करना होगा?', 'हाँ, Cray Salon ऐप (अभी Android, iPhone जल्द)। ग्राहक आपके सैलून का QR कोड स्कैन करता है, और ऐप आपके सैलून के नाम और रंगों वाला बन जाता है।'],
    ['शुरू करने में कितना समय लगता है?', 'आवेदन में लगभग दस मिनट। भुगतान के बाद सैलून तुरंत बन जाता है, और हमारी टीम आम तौर पर एक कामकाजी दिन में उसे चालू कर देती है।'],
  ];
  const body = `<header class="page-head">
<p class="eyebrow">Cray Salon · हिन्दी</p>
<h1>आपके सैलून का अपना ऐप</h1>
<p class="lede"><strong>आपके सैलून का अपना ऐप</strong>, आपके नाम, लोगो और रंगों के साथ। ग्राहक ख़ुद बुकिंग करते हैं, वॉलेट में पहले से पैसा डालते हैं, और जब उनकी अगली विज़िट का दिन आता है तो उन्हें रिमाइंडर मिलता है। हर ग्राहक को नियमित ग्राहक बनाइए।</p>
<div class="cta-row"><a class="btn accent" href="/login?next=start">शुरू करें <span class="arrow" aria-hidden="true">→</span></a><a class="btn ghost" href="#keemat">कीमत देखें</a></div>
<p class="small"><a href="/" hreflang="en" lang="en">Read in English</a></p>
</header>

<h2>छह समस्याएँ, और उनका हल</h2>
<div class="points">
<article><h3>ग्राहक का रिकॉर्ड नहीं रहता</h3><p>हर ग्राहक की हर विज़िट, सेवा और भुगतान अपने आप दर्ज होता है।</p></article>
<article><h3>ग्राहक भूल जाते हैं</h3><p>हर सेवा का अपना चक्र तय कीजिए। ऐप हर ग्राहक को सही दिन पर मुफ़्त पुश रिमाइंडर भेजता है।</p></article>
<article><h3>ऐड-ऑन कोई बताता नहीं</h3><p>बुकिंग के समय ग्राहक चाहे तो कोई सेवा जोड़ सकता है। कुछ भी पहले से चुना हुआ नहीं होता। (Growth और Pro)</p></article>
<article><h3>दोबारा आने की वजह नहीं</h3><p>प्रीपेड वॉलेट: ग्राहक पहले से पैसा डालता है, बोनस पाता है, और अगली विज़िट आपके यहाँ तय हो जाती है।</p></article>
<article><h3>रेफ़रल का हिसाब नहीं</h3><p>रेफ़र करो और कमाओ: इनाम तभी मिलता है जब दोस्त की पहली विज़िट पूरी हो और उसका भुगतान हो जाए। (Pro)</p></article>
<article><h3>दिन का हिसाब नहीं दिखता</h3><p>मालिक के डैशबोर्ड पर आज की कमाई, बुकिंग, और किस ग्राहक की विज़िट बाकी है, फ़ोन नंबर के साथ।</p></article>
</div>

<h2>पैसा सीधे आपके बैंक में</h2>
<p>वॉलेट टॉप-अप और ऑनलाइन भुगतान आपके सैलून के अपने Razorpay खाते में जाते हैं, जो UPI, कार्ड और नेटबैंकिंग लेता है। टॉप-अप वापस नहीं होते, और भरा हुआ क्रेडिट कभी ख़त्म नहीं होता। बोनस कितने दिन चले, यह आप तय करते हैं।</p>

<h2 id="keemat">कीमत</h2>
<div class="tablewrap"><table class="plans-t">
<thead><tr><th scope="col">प्लान</th><th scope="col">मासिक</th><th scope="col">सालाना (10% छूट)</th></tr></thead>
<tbody>${PLANS.map((p) => `<tr><th scope="row">${p.name}</th><td class="num">${rupees(p.month)}</td><td class="num">${rupees(p.year)}</td></tr>`).join('')}</tbody>
</table></div>
<p class="small">किसी भी प्लान पर सेटअप फ़ीस नहीं। Starter: ब्रांडेड ऐप, बुकिंग, वॉलेट, रिमाइंडर, 2 स्टाफ़ लॉगिन। Growth: ऐड-ऑन, जन्मदिन और विन-बैक ऑफ़र, 5 स्टाफ़ लॉगिन। Pro: रेफ़र करो और कमाओ, रिटेंशन डैशबोर्ड, असीमित स्टाफ़ लॉगिन।</p>

<h2>शुरू कैसे करें</h2>
<ol class="steps-list">
<li><strong>ऑनलाइन आवेदन।</strong> प्लान, आपका मोबाइल नंबर (OTP से जाँचा जाता है), सेवाएँ, दाम, समय और लोगो।</li>
<li><strong>पहला महीना भरें।</strong> भुगतान पक्का होते ही आपका सैलून बन जाता है।</li>
<li><strong>ऐप चालू।</strong> हम आपका Razorpay जोड़ते हैं, ब्रांडिंग जाँचते हैं और आपको फ़ोन करते हैं।</li>
</ol>

${faqHtml(qa, 'अक्सर पूछे जाने वाले सवाल')}
${cta('hi')}`;
  return {
    path,
    lang: 'hi',
    title: 'आपके सैलून का अपना ऐप: बुकिंग, वॉलेट | Cray Salon',
    description:
      'आपके सैलून, बार्बरशॉप या ब्यूटी पार्लर का अपना ऐप: ऑनलाइन बुकिंग, प्रीपेड वॉलेट, रिमाइंडर और रेफ़र करो और कमाओ। कोई सेटअप फ़ीस नहीं।',
    alternates: [
      { hreflang: 'en', path: '/' },
      { hreflang: 'hi', path: '/hi' },
      { hreflang: 'x-default', path: '/' },
    ],
    body,
    keywords: {
      primary: 'आपके सैलून का अपना ऐप',
      short: ['सैलून ऐप', 'ब्यूटी पार्लर ऐप', 'salon app Hindi'],
      long: ['सैलून के लिए ऐप', 'पार्लर के लिए बुकिंग ऐप', 'salon ke liye app'],
    },
    jsonld: [
      {
        '@type': 'WebPage',
        '@id': SITE + path + '#page',
        name: 'आपके सैलून का अपना ऐप',
        inLanguage: 'hi-IN',
        about: { '@id': SITE + '/#app' },
        isPartOf: { '@id': SITE + '/#website' },
      },
      faqLd(path, qa),
    ],
  };
}
