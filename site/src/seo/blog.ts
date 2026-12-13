// /blog and /blog/<slug>: shorter, seasonal and opinion pieces for salon
// owners, next to the evergreen guides. Same rules as the guides: useful on
// their own, honest about what Cray Salon does and on which plan.

import { cta, esc, SITE, UPDATED, type Keywords, type Page } from './layout.ts';

export interface Post {
  slug: string;
  title: string;
  description: string;
  h1: string;
  summary: string;
  date: string;
  keywords: Keywords;
  body: string;
}

export const POSTS: Post[] = [
  {
    slug: 'why-salon-customers-stop-coming',
    title: 'Why Salon Customers Stop Coming (Rarely the Haircut)',
    description:
      'Why salon customers stop coming back: most leave without a complaint, for reasons a salon can fix. Six real causes, and what to do about each one.',
    h1: 'Why salon customers stop coming, and it is rarely the haircut',
    summary: 'Most customers leave without a complaint. Six real reasons, and the fix for each.',
    date: UPDATED,
    keywords: {
      primary: 'why salon customers stop coming',
      short: ['salon customer loss', 'lost salon clients'],
      long: ['why do customers leave a salon', 'how to stop losing salon customers'],
    },
    body: `<p class="lede">Ask owners <strong>why salon customers stop coming</strong> and most will say price or a bad haircut. Ask the customers, and the answers are quieter. Most never had a complaint. They drifted.</p>
<h2>1. They forgot</h2>
<p>The biggest reason by far. A monthly haircut becomes six weeks, then eight, and by then a new place has opened on the way to the office. A reminder on the day they are due fixes more of this than any discount.</p>
<h2>2. Booking was a hassle</h2>
<p>They called at 1 pm, you were with a client, nobody answered. They booked somewhere else that let them tap a slot. Every missed call is a small test of loyalty.</p>
<h2>3. A new stylist did not know them</h2>
<p>Their usual stylist was off, the new one asked how they wanted it, and the cut was not quite right. Keep notes and history for every customer, so whoever is free knows what they had last time.</p>
<h2>4. Nothing tied them to you</h2>
<p>No prepaid credit, no points, no reason to come back to you rather than anyone else. A customer with ₹2,000 in your wallet has a reason.</p>
<h2>5. They only heard from you with offers</h2>
<p>Discount message after discount message, until they muted you. Reminders that they are due, a birthday wish and the occasional offer, only if they agreed to offers, keep the channel open.</p>
<h2>6. One bad visit, and nobody asked</h2>
<p>The ones who did have a complaint mostly did not tell you. Ask every customer to rate the visit and call the unhappy ones the same day. A complaint handled well often makes a customer more loyal than before.</p>
<h2>What to do this week</h2>
<ul>
<li>List every customer who has not come back in 60 days. Call ten of them and ask, kindly, why.</li>
<li>Set a reminder cycle for your top five services.</li>
<li>Offer a small bonus on prepaid credit at the counter.</li>
</ul>
<p>Cray Salon does the remembering for you: reminders on each customer's due day, history any stylist can see, a prepaid wallet, ratings after every visit and, on Growth and Pro, win-back offers for those who stopped coming. <a href="/guides/get-repeat-customers-salon">Read the full guide to repeat customers</a>.</p>`,
  },
  {
    slug: 'wedding-season-salon-checklist',
    title: 'Wedding Season Checklist for Salons and Parlours',
    description:
      'A wedding season checklist for salons and beauty parlours in India: bridal packages, booking early, prepaid deposits, staff planning and follow-up.',
    h1: 'Wedding season checklist for salons and parlours',
    summary: 'Bridal packages, early bookings, deposits, staff and the follow-up that brings guests back.',
    date: UPDATED,
    keywords: {
      primary: 'wedding season checklist for salons',
      short: ['bridal salon packages', 'wedding season salon'],
      long: ['how to get bridal bookings for a parlour', 'salon wedding season marketing ideas'],
    },
    body: `<p class="lede">Here is a <strong>wedding season checklist for salons</strong> and parlours. In most of India the big season runs from about November to February, with more dates in spring. These are the busiest, best-paid weeks of the year, and also the easiest to waste.</p>
<h2>Before the season</h2>
<ul>
<li><strong>Write your packages down.</strong> Bridal, bride's family, groom, and guest packages, each with a clear price and what is included. Customers compare; a clear list wins.</li>
<li><strong>Take deposits as prepaid credit.</strong> A bride who has paid ₹5,000 into your wallet has booked you. Set your refund rule before you take the first one, and write it on the receipt.</li>
<li><strong>Plan your staff.</strong> Wedding mornings start early. Know who is on, and block those hours for bridal work only.</li>
</ul>
<h2>During the season</h2>
<ul>
<li><strong>Open your slots online.</strong> Guests book late and in groups. Let them see what is free instead of calling while you are doing a bride's make-up.</li>
<li><strong>Remind trial and pre-bridal visits.</strong> Facials, waxing and threading in the weeks before the wedding are where a bridal package earns its money.</li>
<li><strong>Keep the regulars.</strong> Your monthly customers still need their slots. Losing them for a busy six weeks costs more than the season earns.</li>
</ul>
<h2>After the wedding</h2>
<p>Every guest you styled is a potential regular. Ask them to join your salon's app before they leave, rate the visit, and offer a small welcome on their next visit. The season ends; the customers do not have to.</p>
<p>In Cray Salon you list bridal services with your own prices, customers prepay into a wallet that settles in your own Razorpay account, and guests who join get reminders when they are due. <a href="/salon-app">See the salon app in your city</a>.</p>`,
  },
  {
    slug: 'festival-calendar-for-salons',
    title: 'Festival Calendar for Indian Salons: When to Remind',
    description:
      'A festival calendar for Indian salons, month by month: when bookings peak, when to remind customers and when to sell prepaid packages before the rush.',
    h1: 'A festival calendar for Indian salons: when to remind, when to sell',
    summary: 'Month by month: when the rush comes, and what to do two weeks before.',
    date: UPDATED,
    keywords: {
      primary: 'festival calendar for Indian salons',
      short: ['salon festival offers', 'salon marketing calendar'],
      long: ['salon offers for Diwali', 'when do salons get busy in India', 'salon Karva Chauth offer ideas'],
    },
    body: `<p class="lede">A <strong>festival calendar for Indian salons</strong> is simple: the rush comes in the days before each festival. The work is in the two weeks before that, when a reminder and a prepaid offer decide whose chairs fill.</p>
<p>Exact dates move every year, and some festivals follow the lunar calendar, so check this year's dates. The months below are the usual ones.</p>
<div class="tablewrap"><table>
<thead><tr><th scope="col">Month</th><th scope="col">Festivals</th><th scope="col">Where</th></tr></thead>
<tbody>
<tr><th scope="row">January</th><td>Lohri, Makar Sankranti, Pongal, Magh Bihu</td><td>North, all-India, Tamil Nadu, Assam</td></tr>
<tr><th scope="row">February to March</th><td>Holi</td><td>Most of India</td></tr>
<tr><th scope="row">March to April</th><td>Gudi Padwa, Ugadi</td><td>Maharashtra, Karnataka, Andhra Pradesh, Telangana</td></tr>
<tr><th scope="row">April</th><td>Baisakhi, Vishu, Poila Baishakh, Rongali Bihu</td><td>Punjab, Kerala, West Bengal, Assam</td></tr>
<tr><th scope="row">July to August</th><td>Teej, Raksha Bandhan</td><td>North and west</td></tr>
<tr><th scope="row">August to September</th><td>Onam, Ganesh Chaturthi</td><td>Kerala, Maharashtra and beyond</td></tr>
<tr><th scope="row">September to October</th><td>Navratri, Durga Puja, Dussehra</td><td>Gujarat, Bengal, Odisha, Assam, all-India</td></tr>
<tr><th scope="row">October to November</th><td>Karva Chauth, Diwali, Chhath</td><td>North, all-India, Bihar and Jharkhand</td></tr>
<tr><th scope="row">December</th><td>Christmas, New Year</td><td>All-India, the North-East, Goa, Kerala</td></tr>
<tr><th scope="row">November to February</th><td>Wedding season</td><td>Most of India</td></tr>
</tbody></table></div>
<p class="small">Eid moves about eleven days earlier each year, so it falls in a different month every few years.</p>
<h2>Two weeks before each festival</h2>
<ul>
<li>Look at who is due or overdue, and remind them.</li>
<li>Offer a bonus on prepaid credit for the season, to customers who agreed to offers.</li>
<li>Open extra slots, and let customers book them themselves.</li>
</ul>
<h2>The week after</h2>
<p>Ask everyone who came to rate the visit, and welcome the new faces into your app. Festival customers who join become the regulars who fill the quiet months.</p>
<p>See what each festival means in your state on the <a href="/salon-app">salon app page for your city</a>.</p>`,
  },
  {
    slug: 'monsoon-slump-salon',
    title: 'How to Keep a Salon Busy in the Monsoon | Cray Salon',
    description:
      'How to keep a salon busy in the monsoon, when walk-ins drop: rain-day booking, hair and skin care that suits the season, and prepaid offers that work.',
    h1: 'How to keep a salon busy in the monsoon',
    summary: 'Walk-ins drop when it rains. Bookings, seasonal services and prepaid offers that fill the gap.',
    date: UPDATED,
    keywords: {
      primary: 'keep a salon busy in the monsoon',
      short: ['salon monsoon offers', 'slow season salon'],
      long: ['monsoon hair care offers for salons', 'how to get customers in the off season salon'],
    },
    body: `<p class="lede">To <strong>keep a salon busy in the monsoon</strong>, stop waiting for walk-ins. When it pours, nobody wanders into a salon on the way home. The customers who come are the ones who booked.</p>
<h2>Turn walk-ins into bookings</h2>
<p>Customers will still come on a rainy day if the slot is fixed and they know they will not wait. Make booking easy, confirm it, and fill the quiet afternoons with your regulars instead of hoping for passers-by.</p>
<h2>Offer what the season needs</h2>
<ul>
<li><strong>Hair:</strong> humidity means frizz and an itchy scalp. Anti-frizz treatments, hair spas and scalp care suit the season.</li>
<li><strong>Skin:</strong> clean-ups and facials for oily, humid skin.</li>
<li><strong>Feet:</strong> pedicures after weeks of wet shoes.</li>
</ul>
<p>Offer them as add-ons at booking: the customer chooses, nothing is ticked for her.</p>
<h2>Sell the next season now</h2>
<p>The monsoon is followed in much of India by the festival season. A prepaid top-up with a bonus, sold in a quiet July, is money in hand and a full October.</p>
<h2>Call the ones who drifted</h2>
<p>Quiet weeks are the right time to win back customers who have not come in two months. One friendly call or message, one offer, and a slot that suits them.</p>
<p>Cray Salon helps on every count: online booking from your free slots, add-ons at booking (Growth and Pro), a prepaid wallet with your own bonus, and win-back offers (Growth and Pro). <a href="/#pricing">See the plans</a>.</p>`,
  },
  {
    slug: 'salon-package-pricing',
    title: 'How to Price Salon Packages Without Losing Money',
    description:
      'How to price salon packages and prepaid offers without losing money: a simple way to work out the discount you can afford, with a worked example in rupees.',
    h1: 'How to price salon packages without losing money',
    summary: 'Work out the discount you can afford, with a worked example in rupees.',
    date: UPDATED,
    keywords: {
      primary: 'price salon packages',
      short: ['salon package price', 'salon membership price'],
      long: ['how much discount to give on salon packages', 'salon prepaid package ideas'],
    },
    body: `<p class="lede">Most owners <strong>price salon packages</strong> by guessing a round discount. That is how a busy salon ends up giving away its margin. Here is a better way, in four steps.</p>
<h2>1. Know your cost per service</h2>
<p>For each service, add the stylist's share or commission and the products used. A ₹600 facial might cost ₹150 in products and ₹180 in the stylist's share: ₹330 in direct cost, ₹270 left to pay rent, electricity and you.</p>
<h2>2. Decide what the package must earn</h2>
<p>A package is worth a discount because the money comes early and the customer comes back. It is not worth giving away all of the ₹270.</p>
<h2>3. Work out the discount</h2>
<p>Five facials at ₹600 is ₹3,000. Sell the package at ₹2,500 and you give away ₹500, or ₹100 a visit: you still keep ₹170 a visit after direct costs, and you have ₹2,500 today.</p>
<div class="tablewrap"><table>
<thead><tr><th scope="col"></th><th scope="col">Per visit</th><th scope="col">Five visits</th></tr></thead>
<tbody>
<tr><th scope="row">Normal price</th><td class="num">₹600</td><td class="num">₹3,000</td></tr>
<tr><th scope="row">Package price</th><td class="num">₹500</td><td class="num">₹2,500</td></tr>
<tr><th scope="row">Direct cost</th><td class="num">₹330</td><td class="num">₹1,650</td></tr>
<tr><th scope="row">Left over</th><td class="num">₹170</td><td class="num">₹850</td></tr>
</tbody></table></div>
<h2>4. Prefer bonus credit to discounts</h2>
<p>Instead of a discount, give bonus wallet credit: pay ₹5,000, get ₹500 extra. The customer feels the same generosity, the bonus is only spent at your prices, and you can give the bonus an expiry so it brings them back sooner. Never let the paid part expire.</p>
<h2>Write the rules down</h2>
<p>What is included, how long the package lasts, whether it can be shared, and whether it can be refunded. Print it on the receipt.</p>
<p>Cray Salon's wallet works this way: you set the bonus slab and how long bonus credit lasts, paid credit never expires, and the money settles in your own Razorpay account. <a href="/guides/salon-prepaid-wallet">Read the prepaid wallet guide</a>.</p>`,
  },
  {
    slug: 'hinglish-salon-offers',
    title: 'Writing Salon Offers in Hinglish That Customers Read',
    description:
      'How to write salon offers in Hinglish, Hindi and English that customers actually read: short lines, one offer, the right day, and examples to copy.',
    h1: 'Writing salon offers in Hinglish that customers actually read',
    summary: 'Short lines, one offer, the right day, with examples to copy.',
    date: UPDATED,
    keywords: {
      primary: 'salon offers in Hinglish',
      short: ['salon offer message', 'salon offer in Hindi'],
      long: ['salon offer message for WhatsApp in Hindi', 'parlour offer message Hinglish'],
    },
    body: `<p class="lede">Most of your customers text in a mix of Hindi and English, so write your <strong>salon offers in Hinglish</strong> too. A message that sounds like them gets read; one that sounds like an advertisement gets muted.</p>
<h2>Four rules</h2>
<ul>
<li><strong>One offer per message.</strong> Not a menu.</li>
<li><strong>Say who it is for.</strong> "Aapke liye" beats "Dear customer".</li>
<li><strong>Give a reason now.</strong> A festival, a birthday, a due date.</li>
<li><strong>Make the next step obvious.</strong> "App mein slot book kariye."</li>
</ul>
<h2>Examples to copy</h2>
<h3>Before a festival</h3>
<blockquote>Diwali se pehle naya look? ₹3,000 wallet mein daaliye, ₹300 extra paaiye. Offer is hafte tak.</blockquote>
<h3>Birthday</h3>
<blockquote>Happy birthday, Neha! Is mahine aapki facial pe 20% off. Apna slot app mein book kar lijiye.</blockquote>
<h3>Win-back</h3>
<blockquote>Rahul ji, kaafi din ho gaye! Agli haircut pe ₹100 off, sirf aapke liye. Kab aa rahe hain?</blockquote>
<h3>In Hindi</h3>
<blockquote lang="hi">करवा चौथ की तैयारी? मेहंदी और फेशियल की बुकिंग अभी खुली है। अपना समय ऐप में चुन लीजिए।</blockquote>
<h2>Only to those who said yes</h2>
<p>A reminder that a service is due is a service message. An offer is marketing, and goes only to customers who agreed to receive offers. Make it easy for them to say no later, too.</p>
<p>In Cray Salon, each customer picks English, हिन्दी or Hinglish, and their reminders arrive in that language. Birthday and win-back offers (Growth and Pro) go only to customers who agreed to offers. <a href="/guides/salon-reminder-messages">See more message templates</a>.</p>`,
  },
  {
    slug: 'salon-google-business-profile',
    title: "Set Up Your Salon's Google Business Profile | Cray Salon",
    description:
      "How to set up your salon's Google Business Profile in about 30 minutes: the right category, hours, services, photos and a review link, so you show up nearby.",
    h1: "How to set up your salon's Google Business Profile",
    summary: 'The right category, hours, services, photos and a review link, in about 30 minutes.',
    date: UPDATED,
    keywords: {
      primary: "salon's Google Business Profile",
      short: ['salon Google listing', 'salon near me'],
      long: ['how to list my salon on Google Maps', 'best Google category for a beauty parlour'],
    },
    body: `<p class="lede">When someone searches "salon near me", your <strong>salon's Google Business Profile</strong> is what they see first: your name, stars, photos, hours and a button to call. It is free, and it takes about half an hour to do properly.</p>
<h2>1. Claim or create it</h2>
<p>Search for your salon on Google Maps. If it is listed, claim it; if not, add it. Google will ask you to verify that you run the business. The method varies (a video of the premises, a call or a code), so follow what it offers you.</p>
<h2>2. Pick the right category</h2>
<p>Choose the main category that matches what you are: "Beauty salon", "Hair salon" or "Barber shop", and add others that fit, such as "Nail salon". The main category matters most for which searches you appear in.</p>
<h2>3. Fill in everything</h2>
<ul>
<li>Exact address and a pin that sits on your door.</li>
<li>Opening hours, and holiday hours before festivals.</li>
<li>Your phone number, and a link to where customers can book.</li>
<li>Services with prices, the same ones you charge.</li>
</ul>
<h2>4. Add real photos</h2>
<p>The front of the salon so people can find it, the inside, your team, and your work. Add new ones every month.</p>
<h2>5. Get your review link</h2>
<p>In the profile, find the option to ask for reviews and copy the link. Send it to every customer after a visit, happy or not: asking only the happy ones is not allowed. <a href="/guides/salon-google-reviews">Read how to get more reviews</a>.</p>
<p>Cray Salon offers your Google review link to every customer who rates a visit in your app, whatever the stars, and sends ratings of three or less to you privately.</p>`,
  },
  {
    slug: 'dpdp-act-for-salons',
    title: "Customer Data and Consent: India's DPDP Act for Salons",
    description:
      "What India's DPDP Act means for salons in plain words: whose data you hold, asking for consent, letting customers withdraw it, and keeping data safe.",
    h1: "Customer data and consent: what India's DPDP Act means for salons",
    summary: 'Whose data you hold, asking for consent, and letting customers change their mind.',
    date: UPDATED,
    keywords: {
      primary: "India's DPDP Act",
      short: ['DPDP Act salons', 'salon customer data'],
      long: ['DPDP Act for small businesses', 'customer consent for marketing messages India'],
    },
    body: `<p class="lede"><strong>India's DPDP Act</strong>, the Digital Personal Data Protection Act, 2023, with its Rules, sets out how businesses must handle people's personal data. A salon holds plenty of it: names, phone numbers, birthdays, visit history. This is a plain-language overview, not legal advice.</p>
<h2>Your salon is responsible for its customers' data</h2>
<p>Under the Act, the business that decides why and how personal data is used is the <em>Data Fiduciary</em>. For your customers, that is your salon. A software provider that stores the data for you is a <em>Data Processor</em>, acting on your behalf.</p>
<h2>Ask clearly, for each purpose</h2>
<p>Consent has to be free, specific and informed. Tell customers what you collect and why, in plain language, and ask separately for separate purposes: being reminded of a due service is not the same as receiving offers.</p>
<h2>Let them change their mind</h2>
<p>Withdrawing consent must be as easy as giving it. A customer who no longer wants offers should be able to say so in a tap, not by calling the salon.</p>
<h2>Children</h2>
<p>Data about children needs a parent's or guardian's consent. Be careful with offers to young customers.</p>
<h2>Collect only what you need, and keep it safe</h2>
<ul>
<li>Do not collect what you will not use.</li>
<li>Keep customer lists off personal phones and shared spreadsheets where you can.</li>
<li>Give staff access only to what their job needs.</li>
<li>When a customer asks for their data to be deleted, delete what you are not required to keep.</li>
</ul>
<h2>How Cray Salon handles it</h2>
<p>Cray Salon is built with the salon as the Data Fiduciary and Crayora as the Processor. Customers give consent per purpose, only for themselves, after an itemised notice, and can withdraw it as easily as they gave it. Each salon's data is kept apart from every other's, and when a customer asks for erasure their identity is removed while the salon's financial records stay intact. <a href="/privacy">Read the privacy notice</a>.</p>`,
  },
];

const fmt = (d: string) => new Date(d).toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' });
const minutes = (html: string) => Math.max(2, Math.round(html.replace(/<[^>]+>/g, ' ').split(/\s+/).length / 200));

export function postPage(p: Post): Page {
  const path = `/blog/${p.slug}`;
  const more = POSTS.filter((x) => x !== p).slice(0, 4);
  const body = `<article class="guide">
<header class="page-head">
<p class="eyebrow">Blog · <time datetime="${p.date}">${fmt(p.date)}</time> · ${minutes(p.body)} min read</p>
<h1>${esc(p.h1)}</h1>
</header>
<div class="prose-body">
${p.body}
</div>
<section class="related" aria-labelledby="rel-h"><h2 id="rel-h">More from the blog</h2>
<ul class="rel-links">${more.map((x) => `<li><a href="/blog/${x.slug}">${esc(x.h1)}</a></li>`).join('')}
<li><a href="/guides">Guides for salon owners</a></li></ul></section>
</article>
${cta()}`;
  return {
    path,
    title: p.title,
    description: p.description,
    crumbs: [
      { name: 'Blog', path: '/blog' },
      { name: p.h1, path },
    ],
    body,
    keywords: p.keywords,
    jsonld: [
      {
        '@type': 'BlogPosting',
        '@id': SITE + path + '#post',
        headline: p.h1,
        description: p.description,
        inLanguage: 'en-IN',
        datePublished: p.date,
        dateModified: p.date,
        image: SITE + '/img/og-owners.jpg',
        author: { '@id': SITE + '/#org' },
        publisher: { '@id': SITE + '/#org' },
        mainEntityOfPage: SITE + path,
        isPartOf: { '@id': SITE + '/blog#blog' },
      },
    ],
  };
}

export function blogHub(): Page {
  const body = `<header class="page-head">
<p class="eyebrow">Blog</p>
<h1>The salon owner's blog</h1>
<p class="lede"><strong>The salon owner's blog</strong> from Cray Salon: short, practical pieces on the seasons, the customers and the numbers that decide a salon's month in India.</p>
</header>
<ul class="guide-cards">
${POSTS.map((p) => `<li><a href="/blog/${p.slug}"><span><b>${esc(p.h1)}</b><small>${esc(p.summary)} · <time datetime="${p.date}">${fmt(p.date)}</time></small></span></a></li>`).join('\n')}
</ul>
<h2>Longer guides</h2>
<p>For the full how-to on repeat customers, prepaid wallets, reminders, referrals and reviews, read the <a href="/guides">guides for salon owners</a>.</p>
${cta()}`;
  return {
    path: '/blog',
    title: "The Salon Owner's Blog | Cray Salon",
    description:
      "The salon owner's blog from Cray Salon: practical pieces on festival seasons, weddings, pricing, offers in Hinglish, Google reviews and customer data.",
    crumbs: [{ name: 'Blog', path: '/blog' }],
    body,
    keywords: {
      primary: "the salon owner's blog",
      short: ['salon blog', 'salon business blog India'],
      long: ['salon marketing ideas India', 'beauty parlour business tips'],
    },
    jsonld: [
      {
        '@type': 'Blog',
        '@id': SITE + '/blog#blog',
        name: "The salon owner's blog",
        publisher: { '@id': SITE + '/#org' },
        blogPost: POSTS.map((p) => ({ '@type': 'BlogPosting', headline: p.h1, url: `${SITE}/blog/${p.slug}`, datePublished: p.date })),
      },
    ],
  };
}
