// /guides and /guides/<slug>: long-form answers to the questions salon owners
// actually search for. Each guide is useful without Cray Salon, says where the
// app helps, and never claims more than the product does (the plan a feature
// is on, the rules on wallet credit and referrals, no review gating).

import { cta, esc, faqHtml, faqLd, SITE, UPDATED, type Keywords, type Page } from './layout.ts';

export interface Guide {
  slug: string;
  title: string;
  description: string;
  h1: string;
  /** One line for the guides index. */
  summary: string;
  art: string;
  keywords: Keywords;
  body: string;
  faqs: [string, string][];
}

export const GUIDES: Guide[] = [
  {
    slug: 'get-repeat-customers-salon',
    title: 'How to Get Repeat Customers in a Salon: 9 Ways | Cray Salon',
    description:
      'How to get repeat customers in a salon in India: nine practical ways to bring regulars back on time, from visit reminders to prepaid packages and referrals.',
    h1: 'How to get repeat customers in a salon: 9 ways that work',
    summary: 'Nine practical ways to bring regulars back on time, and keep new customers coming back.',
    art: '/img/i8/chair.webp',
    keywords: {
      primary: 'repeat customers in a salon',
      short: ['salon customer retention', 'salon repeat customers'],
      long: [
        'how to get repeat customers in a salon',
        'how to increase salon customers',
        'salon mein customer kaise badhaye',
        'how to retain salon clients in India',
      ],
    },
    body: `<p class="lede">Getting <strong>repeat customers in a salon</strong> is cheaper than finding new ones, and it is where most of a salon's income already comes from. A regular who comes every four weeks is worth thirteen visits a year. If she drifts to every seven weeks, you lose almost half of that, without a single complaint.</p>
<p>Hindi mein kahein to: <em>naya customer laana mushkil hai, purane ko wapas laana aasaan.</em> Here are nine ways to do it, roughly in the order they pay off.</p>

<h2>1. Know who your regulars are</h2>
<p>You cannot bring back someone you do not know about. Write down, for every customer, their name, number, what they had and when. A register works; an app works better because it can sort and remind. The point is simple: at any moment you should be able to answer <em>who has not come back</em>.</p>

<h2>2. Remind them on the right day</h2>
<p>Most customers who stop coming are not unhappy. They forget. A haircut is due every three to five weeks, a facial every four, root touch-up every four to six, and a reminder on that day brings a large share of them back. Send it too early and it is noise; too late and they have gone elsewhere. The right day depends on the service, so set the cycle per service, not one rule for everyone. Our <a href="/guides/salon-reminder-messages">guide to salon reminder messages</a> has timings and sample texts.</p>

<h2>3. Make booking take ten seconds</h2>
<p>Every phone call you miss while working is a booking that may go to the salon next door. Let customers see your free slots and book themselves, and confirm with a message. Customers who can book at 11 at night, when they think of it, book more often.</p>

<h2>4. Sell prepaid packages</h2>
<p>A customer who has already paid for her next five visits does not shop around. Prepaid credit, with a small bonus for topping up, is the strongest retention tool a salon has. Keep it honest: paid credit should never expire, and the bonus can have an expiry you set. Read <a href="/guides/salon-prepaid-wallet">how a salon prepaid wallet works</a>.</p>

<h2>5. Offer an add-on, never push one</h2>
<p>When a customer books a haircut, offering a hair spa or a head massage at the same time raises the bill without a second visit. Offer it; do not tick it for them. A pre-selected extra feels like a trick, and customers who feel tricked do not come back.</p>

<h2>6. Remember birthdays</h2>
<p>A birthday message with a small offer, sent once a year, is one of the few messages customers are glad to get. Send it a few days before, so there is time to book.</p>

<h2>7. Win back the ones who stopped</h2>
<p>Some customers will lapse anyway. Decide what "lapsed" means for you (60 days without a visit is a common start), and send one friendly offer to bring them back. One. A customer who did not answer the first message will not answer the fourth.</p>

<h2>8. Reward referrals, but only real ones</h2>
<p>Your best customers know people like them. Give both of them something when a friend comes, but release the reward only after the friend's first visit is completed and paid. Otherwise you pay for sign-ups that never walk in. See <a href="/guides/salon-referral-program">how to run a salon referral programme</a>.</p>

<h2>9. Ask for feedback, and answer it</h2>
<p>Ask every customer how the visit was. Fix what the unhappy ones tell you, and ask everyone, happy or not, to review you on Google. Only asking the happy ones is against Google's rules and makes your reviews worth less. More in <a href="/guides/salon-google-reviews">how to get more Google reviews</a>.</p>

<h2>How Cray Salon does this for you</h2>
<p>Cray Salon is your salon's own app, with your name and logo. It keeps every customer's history, reminds each one on the day their service is due, takes bookings from your real free slots, and holds prepaid credit in a wallet that settles into your own Razorpay account. Add-ons, birthday and win-back offers are on the Growth plan; refer and earn and the retention dashboard, which shows who is drifting away, are on Pro. <a href="/#pricing">See the plans</a>.</p>`,
    faqs: [
      [
        'How often should salon customers come back?',
        'It depends on the service: men\'s haircuts every three to five weeks, facials about every four, colour root touch-ups every four to six, threading every two to three. Set the cycle per service and remind on the day.',
      ],
      [
        'What is a good repeat customer rate for a salon?',
        'Many salons aim for at least half of their first-time customers to come back within three months. Track it yourself: of the customers who came for the first time last quarter, how many have visited again?',
      ],
      [
        'Is WhatsApp enough to keep salon customers?',
        'It helps, but it depends on you remembering to send each message. An app reminds every customer automatically on the right day, and keeps their bookings and credit in one place. <a href="/guides/salon-app-vs-whatsapp">Compare the two</a>.',
      ],
    ],
  },
  {
    slug: 'salon-prepaid-wallet',
    title: 'Salon Prepaid Wallet & Packages: How They Work | Cray Salon',
    description:
      'How a salon prepaid wallet and prepaid packages work: bonus credit, expiry rules, refunds and where the money goes, with examples for Indian salons.',
    h1: 'Salon prepaid wallet and packages: how they work',
    summary: 'Bonus credit, expiry, refunds and where the money goes, explained with examples.',
    art: '/img/i8/wallet.webp',
    keywords: {
      primary: 'salon prepaid wallet',
      short: ['salon wallet', 'salon prepaid package', 'salon membership'],
      long: [
        'how to start prepaid packages in a salon',
        'salon wallet app with bonus',
        'salon membership card ideas India',
        'does salon prepaid credit expire',
      ],
    },
    body: `<p class="lede">A <strong>salon prepaid wallet</strong> lets a customer pay in advance, say ₹5,000, and spend it over the next few visits. For the salon it means money up front and a customer who has already decided where her next visits will be. For the customer it means a bonus, and no cash to carry.</p>

<h2>Wallet, package or membership: what is the difference?</h2>
<ul>
<li><strong>Prepaid wallet.</strong> Money the customer can spend on any service, at your normal prices. The most flexible.</li>
<li><strong>Package.</strong> A fixed bundle, like six haircuts or a bridal set, at a set price.</li>
<li><strong>Membership.</strong> A monthly or yearly fee for a discount or a fixed number of services.</li>
</ul>
<p>Most Indian salons start with a wallet, because it needs no new price list and works for every service.</p>

<h2>How the bonus works</h2>
<p>The usual offer is a slab: <em>top up ₹5,000, get ₹500 extra</em>. Keep the slab simple enough to say in one sentence at the counter. A bonus of 5 to 15% is common. Bigger bonuses bring in more money up front but give away margin on every visit, so only go higher if the extra prepayments are worth it.</p>
<table class="eg">
<thead><tr><th scope="col">Customer tops up</th><th scope="col">Bonus at ₹500 per ₹5,000</th><th scope="col">Wallet balance</th></tr></thead>
<tbody>
<tr><td class="num">₹2,000</td><td class="num">₹0</td><td class="num">₹2,000</td></tr>
<tr><td class="num">₹5,000</td><td class="num">₹500</td><td class="num">₹5,500</td></tr>
<tr><td class="num">₹10,000</td><td class="num">₹1,000</td><td class="num">₹11,000</td></tr>
</tbody></table>

<h2>Should prepaid credit expire?</h2>
<p>Keep two kinds of credit apart. <strong>Paid credit</strong>, the money the customer actually gave you, should never expire: it is their money, and taking it away sours the relationship. <strong>Bonus credit</strong>, the extra you gave, can have an expiry, such as six months, which also nudges the customer to come back sooner. Tell the customer both rules when they top up.</p>

<h2>Refunds</h2>
<p>Decide your refund rule before you sell the first top-up, and write it on the receipt. Many salons make top-ups non-refundable but never expiring, which is fair to both sides: the customer never loses their money, and the salon does not have to return it.</p>

<h2>Where the money should go</h2>
<p>Into your own bank account, through a payment gateway in your salon's name, and nowhere else. Be careful with any app that collects your customers' money into its own account and pays you later. And keep credit usable only at your salon: a wallet that can be spent anywhere is a different, regulated product.</p>

<h2>Common mistakes</h2>
<ul>
<li>Writing balances in a notebook, then arguing over them. A digital record with a receipt for every top-up and every visit ends that.</li>
<li>A bonus so large it eats the margin on every visit.</li>
<li>Letting staff adjust balances by hand. Every change should be a new, visible entry, never an edit.</li>
</ul>

<h2>How Cray Salon runs your wallet</h2>
<p>On every plan, customers top up from your salon's app and the money settles straight into your own Razorpay account. Crayora never holds it. You set the bonus slab and how long bonus credit lasts; paid credit never expires. Every top-up and every visit is a new entry in the ledger, with a receipt, so balances are never in doubt, and credit can only be spent at your salon. <a href="/#pricing">See the plans</a>.</p>`,
    faqs: [
      [
        'Is a salon prepaid wallet legal in India?',
        'Salons commonly sell prepaid credit that can only be used at the salon itself. Keep it that way: credit that can be spent at other businesses is a regulated payment product. Take your own advice on tax treatment.',
      ],
      [
        'How much bonus should a salon give on prepaid credit?',
        'Between 5% and 15% is common, as a simple slab such as ₹500 extra on every ₹5,000. Start lower; you can always run a bigger offer before a festival.',
      ],
      [
        'Can a customer get a refund of wallet credit?',
        'That is your rule to set, but set it before the first sale and print it on the receipt. In Cray Salon, top-ups are non-refundable and paid credit never expires.',
      ],
    ],
  },
  {
    slug: 'salon-reminder-messages',
    title: 'Salon Reminder Messages: Timing & Templates | Cray Salon',
    description:
      'Salon reminder messages that bring customers back: when to send them for each service, and ready templates in English, Hindi and Hinglish you can copy.',
    h1: 'Salon reminder messages: when to send them, and what to say',
    summary: 'When to remind for each service, with templates in English, Hindi and Hinglish.',
    art: '/img/i8/bell.webp',
    keywords: {
      primary: 'salon reminder messages',
      short: ['salon reminder', 'salon appointment reminder'],
      long: [
        'salon reminder message template',
        'haircut reminder message to customers',
        'salon appointment reminder in Hindi',
        'when to send a salon reminder',
      ],
    },
    body: `<p class="lede">Good <strong>salon reminder messages</strong> do one job: they reach the customer on the day they are due, in their language, and make booking easy. Here is when to send them, and what to say.</p>

<h2>Two kinds of reminder</h2>
<ul>
<li><strong>Visit reminder (due).</strong> "It has been four weeks since your haircut." Brings back customers who have not booked yet. This is the one that grows a salon.</li>
<li><strong>Appointment reminder.</strong> "See you tomorrow at 5." Cuts no-shows for customers who already booked.</li>
</ul>

<h2>When each service is due</h2>
<table class="eg">
<thead><tr><th scope="col">Service</th><th scope="col">Typical cycle</th><th scope="col">Remind on</th></tr></thead>
<tbody>
<tr><td>Men's haircut</td><td>3 to 5 weeks</td><td>Day 28</td></tr>
<tr><td>Beard trim</td><td>1 to 2 weeks</td><td>Day 14</td></tr>
<tr><td>Threading (eyebrows)</td><td>2 to 3 weeks</td><td>Day 18</td></tr>
<tr><td>Facial / clean-up</td><td>3 to 4 weeks</td><td>Day 28</td></tr>
<tr><td>Root touch-up</td><td>4 to 6 weeks</td><td>Day 35</td></tr>
<tr><td>Hair spa</td><td>2 to 4 weeks</td><td>Day 21</td></tr>
<tr><td>Manicure / pedicure</td><td>2 to 4 weeks</td><td>Day 21</td></tr>
</tbody></table>
<p>These are starting points. Watch your own customers and adjust: if most come back on day 35, remind on day 32.</p>

<h2>Templates you can copy</h2>
<h3>English</h3>
<blockquote>Hi Priya, it has been 4 weeks since your facial at [Salon name]. Your skin will thank you for the next one! Book a slot that suits you in the app.</blockquote>
<h3>Hinglish</h3>
<blockquote>Hi Rahul, aapke last haircut ko 4 hafte ho gaye. Is weekend slot book kar lijiye? App mein free slots dekh sakte hain.</blockquote>
<h3>हिन्दी</h3>
<blockquote lang="hi">नमस्ते सीमा जी, आपकी पिछली थ्रेडिंग को तीन हफ़्ते हो गए। अपनी सुविधा का समय ऐप में बुक कर लीजिए।</blockquote>
<h3>Appointment, the day before</h3>
<blockquote>See you tomorrow at 5:30 pm for your haircut at [Salon name]. Need to change the time? You can do it in the app.</blockquote>

<h2>Rules that keep reminders welcome</h2>
<ul>
<li><strong>One reminder per due date.</strong> Not three. If they do not book, they will see the next one.</li>
<li><strong>Use the customer's language.</strong> A reminder in the language they speak gets read.</li>
<li><strong>Offers only to those who said yes.</strong> A reminder that they are due is a service; a discount offer is marketing, and needs the customer's consent.</li>
<li><strong>Stop when they book.</strong> A customer who already booked should not get a "you are due" message.</li>
</ul>

<h2>Push notification, WhatsApp or SMS?</h2>
<p>Push notifications from your own app cost nothing per message, so you can remind every customer on the right day. WhatsApp and SMS cost money per message at scale, and WhatsApp marketing templates need approval. Use push for reminders, and keep WhatsApp for personal messages from your own phone.</p>

<h2>How Cray Salon sends reminders</h2>
<p>You set each service's cycle once. Cray Salon then reminds every customer on the day they are due, by push, in the language they chose (English, हिन्दी or Hinglish), on every plan. When a customer books, their due reminder gives way to the booking, so nobody is reminded of a visit they already booked. The owner's panel lists who is due, with a pre-written WhatsApp message to send from your own number if you want the personal touch. <a href="/#pricing">See the plans</a>.</p>`,
    faqs: [
      [
        'How many days before should a salon send a reminder?',
        'For a visit reminder, on the day the service is due, such as day 28 for a monthly haircut. For a booked appointment, the day before and, if you like, two hours before.',
      ],
      [
        'Can I send salon reminders in Hindi?',
        'Yes, and you should for customers who prefer Hindi: a message in their own language gets read. Cray Salon sends each customer\'s reminders in the language they chose in the app.',
      ],
      [
        'Is it legal to send offers to salon customers on WhatsApp?',
        'Send offers only to customers who agreed to receive them, and make it easy for them to stop. A reminder that a service is due is different from a marketing offer.',
      ],
    ],
  },
  {
    slug: 'salon-referral-program',
    title: 'Salon Referral Programme That Pays | Cray Salon',
    description:
      'How to run a salon refer-and-earn programme that brings real customers: what to give, when to release rewards, and how to stop fake referrals.',
    h1: 'Salon referral programme: refer and earn that pays for itself',
    summary: 'What to give, when to release the reward, and how to stop fake referrals.',
    art: '/img/i8/gift.webp',
    keywords: {
      primary: 'salon referral programme',
      short: ['salon refer and earn', 'salon referral'],
      long: [
        'salon referral program ideas',
        'how to get new customers for a salon',
        'refer a friend offer for beauty parlour',
        'salon referral reward ideas India',
      ],
    },
    body: `<p class="lede">A <strong>salon referral programme</strong> turns your happiest customers into your marketing. Done right, every reward you pay comes with a new customer who has already had a paid visit. Done wrong, you pay for friends who never show up.</p>

<h2>Why referrals beat ads for a salon</h2>
<p>A friend's word is trusted in a way an ad never is, and people tend to refer people like themselves: same area, similar budget, similar taste. A referred customer is more likely to become a regular than one who came for a discount.</p>

<h2>What to give</h2>
<ul>
<li><strong>Give both sides something.</strong> The friend gets a welcome offer, the customer who referred them gets a reward. One-sided programmes feel like asking for a favour.</li>
<li><strong>Give credit, not cash.</strong> Wallet credit (say ₹200 each) costs you less than its face value and brings the referrer back to spend it.</li>
<li><strong>Keep it to one sentence.</strong> "Bring a friend, you both get ₹200." If staff cannot say it in one breath, customers will not repeat it.</li>
</ul>

<h2>When to release the reward</h2>
<p>This is where most programmes lose money. Release the reward only when the friend's <strong>first visit is completed and paid</strong>. Not at sign-up, not at booking. Then every rupee you give away came with a real customer.</p>

<h2>Stopping fake referrals</h2>
<ul>
<li>One reward per new customer, tied to their verified phone number.</li>
<li>No reward for referring someone who is already your customer.</li>
<li>Cap how many rewards one person can earn in a month, so nobody turns it into a business.</li>
</ul>

<h2>Telling customers about it</h2>
<p>Mention it at the counter after a good visit, when the customer is happiest. Put it in the app where they can share a link in one tap. And thank the referrer when their friend's visit is done: it makes them do it again.</p>

<h2>How Cray Salon runs refer and earn</h2>
<p>On the Pro plan, every customer can refer friends from your salon's app. The reward is released automatically only after the friend's first visit is completed and paid, and there is a cap on rewards per referrer. Rewards are wallet credit at your salon, so they bring the referrer back too. <a href="/#pricing">See the plans</a>.</p>`,
    faqs: [
      [
        'What is a good referral reward for a salon?',
        'Wallet credit of ₹100 to ₹300 for each side works for most salons, or about 10 to 20% of an average bill. Credit is cheaper than cash and brings the referrer back.',
      ],
      [
        'When should a salon give the referral reward?',
        'Only after the referred friend\'s first visit is completed and paid. That way you never pay for a sign-up that did not come in.',
      ],
    ],
  },
  {
    slug: 'salon-app-vs-whatsapp',
    title: 'Salon App or WhatsApp? What a Salon Needs | Cray Salon',
    description:
      'Salon app or WhatsApp? An honest comparison of booking, reminders, payments and customer records, and when WhatsApp alone is enough for a salon.',
    h1: 'Salon app or WhatsApp: does a salon need its own app?',
    summary: 'An honest comparison, including when WhatsApp alone is enough.',
    art: '/img/i8/phone.webp',
    keywords: {
      primary: 'salon app or WhatsApp',
      short: ['salon app', 'salon booking app', 'own app for salon'],
      long: [
        'does a salon need an app',
        'salon booking on WhatsApp vs app',
        'apne salon ka app kaise banaye',
        'own branded app for salon India',
      ],
    },
    body: `<p class="lede">Choosing between a <strong>salon app or WhatsApp</strong> is not either-or. WhatsApp is how you talk to customers. An app is where their bookings, credit and history live, and what reminds them when you are too busy to.</p>

<h2>What WhatsApp does well</h2>
<ul>
<li>Every customer already has it.</li>
<li>A personal message from the owner feels personal.</li>
<li>Sending a photo of a new look, or answering a quick question, is instant.</li>
</ul>

<h2>Where WhatsApp runs out</h2>
<ul>
<li><strong>It depends on you remembering.</strong> Nobody reminds the 40 customers who are due this week unless somebody sits down and messages each one.</li>
<li><strong>Bookings live in chats.</strong> Two customers ask for 5 pm on Saturday in two different chats, and you find out at 5 pm.</li>
<li><strong>No wallet.</strong> Prepaid balances end up in a notebook.</li>
<li><strong>Broadcasts get blocked.</strong> Mass offers from a personal number get reported, and business messaging costs money per conversation at scale.</li>
</ul>

<h2>Side by side</h2>
<div class="tablewrap"><table>
<thead><tr><th scope="col"></th><th scope="col">WhatsApp only</th><th scope="col">Your salon's own app</th></tr></thead>
<tbody>
<tr><th scope="row">Booking</th><td>By chat, you confirm each one</td><td>Customer books a free slot</td></tr>
<tr><th scope="row">Reminders</th><td>When you remember to send them</td><td>Automatic, on each customer's due day</td></tr>
<tr><th scope="row">Prepaid credit</th><td>Notebook</td><td>Wallet with receipts</td></tr>
<tr><th scope="row">Customer history</th><td>Scrolling old chats</td><td>Every visit, one tap away</td></tr>
<tr><th scope="row">Cost per message</th><td>Free from your phone; paid at scale</td><td>Push notifications are free</td></tr>
<tr><th scope="row">Your brand</th><td>Your profile photo</td><td>Your name, logo and colours</td></tr>
</tbody></table></div>

<h2>When WhatsApp alone is enough</h2>
<p>If you work alone, know every customer by name, and your diary is never full, WhatsApp and a notebook may be all you need. The time to add an app is when you start forgetting who is due, missing calls while you work, or selling prepaid credit.</p>

<h2>Why your own app, not a marketplace</h2>
<p>Marketplace apps list you next to every other salon nearby and teach your customers to compare prices. Your own app shows only your salon. The customer who opens it sees your name, your offers and your free slots, nobody else's.</p>

<h2>How Cray Salon uses both</h2>
<p>Cray Salon gives your salon its own app, with your name, logo and colours, for booking, wallet and reminders. It also keeps WhatsApp for what it is good at: the owner's panel lists who is due, with a pre-written message in the customer's language, sent from your own WhatsApp. <a href="/compare/salon-management-software">See how it compares with salon software</a>.</p>`,
    faqs: [
      [
        'Can I make my own salon app without coding?',
        'Yes. With Cray Salon you apply online with your logo, services, prices and hours, and your salon gets its own app identity, with no coding and no app store account of your own.',
      ],
      [
        'Will customers download another app?',
        'Regulars will, if it gives them something: booking at any hour, their wallet balance and reminders. Ask them at the counter and let them scan your QR code while they wait.',
      ],
    ],
  },
  {
    slug: 'salon-google-reviews',
    title: 'How to Get More Google Reviews for Your Salon | Cray Salon',
    description:
      'How to get more Google reviews for your salon without breaking Google\'s rules: when to ask, how to make it easy, and how to answer bad reviews.',
    h1: 'How to get more Google reviews for your salon',
    summary: 'When to ask, how to make it easy, and why you must ask everyone.',
    art: '/img/i8/search.webp',
    keywords: {
      primary: 'Google reviews for your salon',
      short: ['salon Google reviews', 'salon reviews'],
      long: [
        'how to get more Google reviews for a salon',
        'how to ask customers for Google reviews',
        'how to reply to a bad salon review',
      ],
    },
    body: `<p class="lede">More <strong>Google reviews for your salon</strong> mean more people choose you when they search "salon near me". Getting them is mostly about asking at the right moment and making it take ten seconds.</p>

<h2>Ask at the right moment</h2>
<p>The best moment is right after the visit, when the customer has just seen the result. A day later the moment has passed. Ask in person, and follow up with a link they can tap.</p>

<h2>Make it take ten seconds</h2>
<p>Get your salon's direct review link from your Google Business Profile, and send that, not your salon's name to search for. Every extra step loses reviewers.</p>

<h2>Ask everyone, not only the happy ones</h2>
<p>It is tempting to ask only customers who seem pleased, or to send unhappy ones to a private form instead. That is called review gating, and Google's policies do not allow it. Ask every customer. A few honest four-star reviews make your five-star ones more believable.</p>
<p>Do not offer discounts or gifts in exchange for reviews either. Google does not allow incentivised reviews.</p>

<h2>Hear the unhappy ones first</h2>
<p>You can still learn about a bad visit early. Ask every customer to rate the visit, read the low ratings yourself, and call that customer the same day. Often the fix is simple, and a customer whose complaint was handled well becomes more loyal than before.</p>

<h2>Answering reviews</h2>
<ul>
<li><strong>Answer every review</strong>, good and bad, within a few days.</li>
<li><strong>To a bad review:</strong> thank them, apologise for the experience without arguing, and offer to fix it offline with a number to call.</li>
<li><strong>Never</strong> share the customer's details in a public reply.</li>
</ul>

<h2>How Cray Salon helps</h2>
<p>After a visit, Cray Salon asks the customer to rate it in your salon's app. Every customer who rates is then offered your Google review link, whatever stars they gave, so you never gate reviews. A rating of three stars or less also reaches you privately, so you can call the customer the same day. <a href="/#pricing">See the plans</a>.</p>`,
    faqs: [
      [
        'Can a salon offer a discount for Google reviews?',
        'No. Google does not allow reviews in exchange for discounts, gifts or other incentives. Ask every customer, and make it easy.',
      ],
      [
        'Is it allowed to ask only happy customers for reviews?',
        'No. Selectively asking satisfied customers, known as review gating, is against Google\'s policies. Ask everyone.',
      ],
    ],
  },
];

export function guidePage(g: Guide): Page {
  const path = `/guides/${g.slug}`;
  const others = GUIDES.filter((x) => x !== g).slice(0, 4);
  const body = `<article class="guide">
<header class="page-head">
<p class="eyebrow">Guide · Updated ${new Date(UPDATED).toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' })}</p>
<h1>${esc(g.h1)}</h1>
<img class="art" src="${g.art}" alt="" width="96" height="96" loading="eager">
</header>
<div class="prose-body">
${g.body}
</div>
${faqHtml(g.faqs, 'Questions owners ask')}
<section class="related" aria-labelledby="rel-h"><h2 id="rel-h">More guides</h2>
<ul class="rel-links">${others.map((x) => `<li><a href="/guides/${x.slug}">${esc(x.h1)}</a></li>`).join('')}
<li><a href="/salon-app">Salon app in your city</a></li></ul></section>
</article>
${cta()}`;
  return {
    path,
    title: g.title,
    description: g.description,
    crumbs: [
      { name: 'Guides', path: '/guides' },
      { name: g.h1, path },
    ],
    body,
    keywords: g.keywords,
    jsonld: [
      {
        '@type': 'Article',
        '@id': SITE + path + '#article',
        headline: g.h1,
        description: g.description,
        inLanguage: 'en-IN',
        datePublished: UPDATED,
        dateModified: UPDATED,
        image: SITE + '/img/og-owners.jpg',
        author: { '@id': SITE + '/#org' },
        publisher: { '@id': SITE + '/#org' },
        mainEntityOfPage: SITE + path,
      },
      faqLd(path, g.faqs),
    ],
  };
}

export function guidesHub(): Page {
  const body = `<header class="page-head">
<p class="eyebrow">Guides</p>
<h1>Salon business guides for owners in India</h1>
<p class="lede">Practical <strong>salon business guides</strong> on the things that decide a salon's month: bringing regulars back on time, prepaid credit, reminders, referrals and reviews. Each one is useful whether or not you use Cray Salon.</p>
</header>
<ul class="guide-cards">
${GUIDES.map(
  (g) => `<li><a href="/guides/${g.slug}"><img src="${g.art}" alt="" width="64" height="64" loading="lazy"><span><b>${esc(g.h1)}</b><small>${esc(g.summary)}</small></span></a></li>`,
).join('\n')}
</ul>
<h2>For your kind of salon</h2>
<ul class="rel-links">
<li><a href="/for/barbershops">App for barbershops</a></li>
<li><a href="/for/beauty-parlours">App for beauty parlours</a></li>
<li><a href="/for/unisex-salons">App for unisex salons</a></li>
<li><a href="/compare/salon-management-software">Cray Salon or salon management software?</a></li>
</ul>
${cta()}`;
  return {
    path: '/guides',
    title: 'Salon Business Guides for Owners in India | Cray Salon',
    description:
      'Salon business guides for owners in India: getting repeat customers, prepaid wallets, reminder messages, referral programmes and Google reviews.',
    crumbs: [{ name: 'Guides', path: '/guides' }],
    body,
    keywords: {
      primary: 'salon business guides',
      short: ['salon business tips', 'salon marketing'],
      long: ['how to grow a salon business in India', 'salon marketing ideas'],
    },
    jsonld: [
      {
        '@type': 'CollectionPage',
        '@id': SITE + '/guides#page',
        name: 'Salon business guides',
        hasPart: GUIDES.map((g) => ({ '@type': 'Article', headline: g.h1, url: `${SITE}/guides/${g.slug}` })),
      },
    ],
  };
}
