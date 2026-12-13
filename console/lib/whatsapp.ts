/**
 * WhatsApp, the way a person sends it: a click-to-chat link that opens the chat with
 * the message already typed. Nothing is sent by Crayora's servers and nothing
 * costs money - the operator reads it and presses send on their own phone.
 *
 * Every message carries the facts the owner needs to act without asking back:
 * the salon, the plan, the amount, the date, the link to pay.
 */

import { formatPaise } from './money';

export type WaLang = 'en' | 'hinglish';

export type WaFacts = {
  ownerName?: string | null;
  salonName: string;
  joinCode?: string | null;
  plan?: string | null;
  amountPaise?: number | string | null;
  renewsAt?: string | null;
  payUrl?: string | null;
  invoiceNumber?: string | null;
  last4?: string | null;
  bankReason?: string | null;
};

export const WA_TEMPLATES = [
  'renewal_due',
  'overdue',
  'payment_link',
  'payment_received',
  'payment_failed',
  'welcome_live',
  'bank_check',
  'setup_pending',
  'check_in',
] as const;
export type WaTemplate = (typeof WA_TEMPLATES)[number];

export const WA_LABELS: Record<WaTemplate, string> = {
  renewal_due: 'Renewal reminder',
  overdue: 'Payment overdue',
  payment_link: 'Send payment link',
  payment_received: 'Payment received, thank you',
  payment_failed: 'Payment did not go through',
  welcome_live: 'Your salon is live',
  bank_check: 'Bank details need a look',
  setup_pending: 'Finish your setup',
  check_in: 'How is it going?',
};

const PLAN: Record<string, string> = { starter: 'Starter', growth: 'Growth', pro: 'Pro' };

/** 9820011111 / +91 98200 11111 / 919820011111 -> 919820011111, or null. */
export function waNumber(phone: string | null | undefined): string | null {
  const d = String(phone ?? '').replace(/\D+/g, '');
  const ten = d.length >= 10 ? d.slice(-10) : '';
  return /^[6-9]\d{9}$/.test(ten) ? `91${ten}` : null;
}

/**
 * api.whatsapp.com/send, NOT wa.me. wa.me answers with a redirect to this same
 * address and the emoji do not survive it: 🙏 and 🎉 reached the owner as \uFFFD
 * (13 Dec 2026). Going straight here skips the redirect.
 */
export function waLink(phone: string | null | undefined, text: string): string | null {
  const n = waNumber(phone);
  return n ? `https://api.whatsapp.com/send?phone=${n}&text=${encodeURIComponent(text)}` : null;
}

function date(iso: string | null | undefined): string {
  if (!iso) return '';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  return d.toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Kolkata' });
}

function firstName(n: string | null | undefined): string {
  return String(n ?? '').trim().split(/\s+/)[0] || '';
}

/** The message, filled in. Lines that would be empty are left out, never sent half-written. */
export function waMessage(t: WaTemplate, f: WaFacts, lang: WaLang = 'en'): string {
  const hi = lang === 'hinglish';
  const name = firstName(f.ownerName);
  const greet = hi ? `Namaste${name ? ` ${name} ji` : ''} 🙏` : `Hi${name ? ` ${name}` : ''} 👋`;
  const plan = f.plan ? PLAN[f.plan] ?? f.plan : '';
  const amount = f.amountPaise != null && f.amountPaise !== '' ? formatPaise(f.amountPaise) : '';
  const when = date(f.renewsAt);
  const pay = f.payUrl
    ? hi
      ? `💳 Payment link: ${f.payUrl}\n(UPI, card ya net banking - jo aapko aasaan lage)`
      : `💳 Pay here: ${f.payUrl}\n(UPI, card or net banking)`
    : '';
  const invoiceNote = hi
    ? '🧾 Payment hote hi invoice aapke email par apne aap aa jayega.'
    : '🧾 Your invoice is emailed to you automatically as soon as it is paid.';
  const sign = hi ? '- Team Crayora (Cray Salon)' : '- Team Crayora (Cray Salon)';

  const body: Record<WaTemplate, (string | false | null | undefined)[]> = {
    renewal_due: hi
      ? [
          greet,
          `*${f.salonName}* ka Cray Salon ${plan} plan ${when ? `*${when}*` : 'jaldi'} ko renew hona hai.`,
          amount && `💰 Amount: *${amount}*`,
          pay,
          invoiceNote,
          'Time par renew karne se app bina ruke chalta rahega ✨',
        ]
      : [
          greet,
          `The Cray Salon ${plan} plan for *${f.salonName}* renews on ${when ? `*${when}*` : 'soon'}.`,
          amount && `💰 Amount: *${amount}*`,
          pay,
          invoiceNote,
          'Renewing on time keeps your app running without a break ✨',
        ],
    overdue: hi
      ? [
          greet,
          `⚠️ *${f.salonName}* ka subscription ${when ? `${when} ko ` : ''}khatam ho gaya hai, isliye app abhi *read-only* hai - naye booking aur bill ruke hue hain.`,
          'Aapka saara data safe hai. Payment hote hi sab pehle jaisa chalu ho jayega.',
          amount && `💰 Amount: *${amount}*`,
          pay,
          invoiceNote,
        ]
      : [
          greet,
          `⚠️ The subscription for *${f.salonName}* ended${when ? ` on ${when}` : ''}, so the app is *read-only* - new bookings and bills are paused.`,
          'All your data is safe. Everything comes back the moment the payment is made.',
          amount && `💰 Amount: *${amount}*`,
          pay,
          invoiceNote,
        ],
    payment_link: hi
      ? [greet, `*${f.salonName}* ke Cray Salon ${plan} plan ka payment link:`, amount && `💰 Amount: *${amount}*`, pay, invoiceNote]
      : [greet, `Here is the payment link for the Cray Salon ${plan} plan for *${f.salonName}*:`, amount && `💰 Amount: *${amount}*`, pay, invoiceNote],
    payment_received: hi
      ? [
          greet,
          `✅ *${f.salonName}* ka payment${amount ? ` *${amount}*` : ''} mil gaya. Shukriya!`,
          when && `Aapka plan ab *${when}* tak chalu hai.`,
          f.invoiceNumber ? `🧾 Invoice *${f.invoiceNumber}* aapke email par bhej diya gaya hai.` : '🧾 Invoice aapke email par bhej diya gaya hai.',
        ]
      : [
          greet,
          `✅ We have received the payment${amount ? ` of *${amount}*` : ''} for *${f.salonName}*. Thank you!`,
          when && `Your plan now runs until *${when}*.`,
          f.invoiceNumber ? `🧾 Invoice *${f.invoiceNumber}* has been emailed to you.` : '🧾 Your invoice has been emailed to you.',
        ],
    payment_failed: hi
      ? [
          greet,
          `*${f.salonName}* ka payment${amount ? ` (${amount})` : ''} complete nahi hua.`,
          'Agar paise kat gaye hain, to bank 5-7 din mein apne aap wapas kar deta hai.',
          f.payUrl ? `Dobara try karne ke liye: ${f.payUrl}` : 'Main aapko naya payment link bhej deta hoon.',
        ]
      : [
          greet,
          `The payment${amount ? ` of ${amount}` : ''} for *${f.salonName}* did not go through.`,
          'If money left your account, the bank returns it automatically in 5-7 days.',
          f.payUrl ? `To try again: ${f.payUrl}` : 'I will send you a fresh payment link.',
        ],
    welcome_live: hi
      ? [
          greet,
          `🎉 *${f.salonName}* ab Cray Salon par live hai!`,
          f.joinCode && `Aapka salon code: *${f.joinCode}*`,
          '1️⃣ Cray Salon app install karein aur "Sign in as salon owner" chunein.',
          '2️⃣ Salon code aur apna mobile number daalein.',
          '3️⃣ QR counter aur mirror par lagaayein - customers scan karke jud jayenge.',
          'Koi bhi sawaal ho to isi number par message karein 🙂',
        ]
      : [
          greet,
          `🎉 *${f.salonName}* is now live on Cray Salon!`,
          f.joinCode && `Your salon code: *${f.joinCode}*`,
          '1️⃣ Install the Cray Salon app and choose "Sign in as salon owner".',
          '2️⃣ Enter the salon code and your mobile number.',
          '3️⃣ Put your QR at the counter and on the mirror - customers scan it to join.',
          'Any question, just message this number 🙂',
        ],
    bank_check: hi
      ? [
          greet,
          `*${f.salonName}* ke bank account${f.last4 ? ` (•••• ${f.last4})` : ''} ko hum verify nahi kar paaye${f.bankReason ? `: ${f.bankReason}` : ''}.`,
          'Kripya account number aur IFSC dashboard mein check karein, ya cancelled cheque ki photo yahin bhej dein.',
        ]
      : [
          greet,
          `We could not verify the bank account${f.last4 ? ` ending ${f.last4}` : ''} for *${f.salonName}*${f.bankReason ? `: ${f.bankReason}` : ''}.`,
          'Please check the account number and IFSC in your dashboard, or send a photo of a cancelled cheque here.',
        ],
    setup_pending: hi
      ? [
          greet,
          `*${f.salonName}* ka setup lagbhag poora hai. Bas kuch details baaki hain - menu, timing ya Razorpay keys.`,
          'Aap chahein to hum call par 10 minute mein saath mein poora kar dete hain. Kab free hain?',
        ]
      : [
          greet,
          `The setup for *${f.salonName}* is almost done - just a few details left (menu, hours or Razorpay keys).`,
          'Happy to finish it with you on a 10-minute call. When suits you?',
        ],
    check_in: hi
      ? [
          greet,
          `*${f.salonName}* mein Cray Salon kaisa chal raha hai? Customers app use kar rahe hain?`,
          'Koi dikkat ho ya koi naya feature chahiye, to batayein - hum turant madad karenge 🙂',
        ]
      : [
          greet,
          `How is Cray Salon working out at *${f.salonName}*? Are your customers using the app?`,
          'If anything is getting in the way, or you would like a feature, tell me - we will help right away 🙂',
        ],
  };

  return [...body[t], sign].filter((l): l is string => typeof l === 'string' && l.trim() !== '').join('\n\n');
}
