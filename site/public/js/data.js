// Reference data for the application form. Plain data, no logic beyond the
// GSTIN checksum.

export const PLANS = {
  starter: { name: 'Starter', price: 4999, staff: '2 staff logins',
             points: ['Branded app & bookings', 'Wallet with online top-ups', 'Reminders + who is due for a visit'] },
  growth:  { name: 'Growth', price: 8999, staff: '5 staff logins',
             points: ['Everything in Starter', 'Add-ons, birthday & win-back offers', 'Revenue by stylist, 5 staff logins'] },
  pro:     { name: 'Pro', price: 9999, staff: 'Unlimited staff logins', tag: 'Best value',
             points: ['Everything in Growth', 'Refer & earn + retention dashboard', 'Unlimited staff, priority support'] },
};

// Suggested starting prices for a tier-2 Indian city. Every one is editable;
// they exist so an owner fills a menu in seconds instead of typing it out.
// repeat_days: how soon a customer is usually due again (drives reminders).
const MEN = [
  { name: 'Haircut', category: 'Hair', price: 200, mins: 30, repeat: 30 },
  { name: 'Beard trim', category: 'Beard', price: 100, mins: 15, repeat: 14 },
  { name: 'Clean shave', category: 'Beard', price: 80, mins: 20, repeat: 7 },
  { name: 'Haircut + beard', category: 'Hair', price: 280, mins: 40, repeat: 30 },
  { name: 'Hair colour', category: 'Hair', price: 500, mins: 45, repeat: 45 },
  { name: 'Head massage', category: 'Spa', price: 200, mins: 20, repeat: 30 },
  { name: 'Hair spa', category: 'Hair', price: 800, mins: 45, repeat: 30 },
  { name: 'Facial', category: 'Skin', price: 700, mins: 45, repeat: 30 },
  { name: 'De-tan', category: 'Skin', price: 500, mins: 30, repeat: 30 },
];
const WOMEN = [
  { name: 'Haircut', category: 'Hair', price: 400, mins: 45, repeat: 45 },
  { name: 'Blow-dry', category: 'Hair', price: 350, mins: 30, repeat: null },
  { name: 'Hair colour (global)', category: 'Hair', price: 1500, mins: 90, repeat: 60 },
  { name: 'Root touch-up', category: 'Hair', price: 800, mins: 60, repeat: 30 },
  { name: 'Hair spa', category: 'Hair', price: 900, mins: 60, repeat: 30 },
  { name: 'Keratin treatment', category: 'Hair', price: 4000, mins: 150, repeat: 120 },
  { name: 'Eyebrow threading', category: 'Threading', price: 50, mins: 10, repeat: 14 },
  { name: 'Upper lip threading', category: 'Threading', price: 30, mins: 5, repeat: 14 },
  { name: 'Waxing (full arms)', category: 'Waxing', price: 300, mins: 30, repeat: 21 },
  { name: 'Waxing (full legs)', category: 'Waxing', price: 450, mins: 40, repeat: 21 },
  { name: 'Facial', category: 'Skin', price: 1000, mins: 60, repeat: 30 },
  { name: 'Clean-up', category: 'Skin', price: 600, mins: 40, repeat: 21 },
  { name: 'Manicure', category: 'Hands & feet', price: 500, mins: 40, repeat: 21 },
  { name: 'Pedicure', category: 'Hands & feet', price: 700, mins: 50, repeat: 21 },
];

export function presetsFor(kind) {
  if (kind === 'men') return MEN;
  if (kind === 'women') return WOMEN;
  // Unisex: the women's list, plus the men's items it does not already have.
  const names = new Set(WOMEN.map((s) => s.name));
  return [...WOMEN, ...MEN.filter((s) => !names.has(s.name)).map((s) =>
    s.name === 'Haircut' ? s : s)];
}

export const STATES = [
  'Andaman and Nicobar Islands', 'Andhra Pradesh', 'Arunachal Pradesh', 'Assam', 'Bihar',
  'Chandigarh', 'Chhattisgarh', 'Dadra and Nagar Haveli and Daman and Diu', 'Delhi', 'Goa',
  'Gujarat', 'Haryana', 'Himachal Pradesh', 'Jammu and Kashmir', 'Jharkhand', 'Karnataka',
  'Kerala', 'Ladakh', 'Lakshadweep', 'Madhya Pradesh', 'Maharashtra', 'Manipur', 'Meghalaya',
  'Mizoram', 'Nagaland', 'Odisha', 'Puducherry', 'Punjab', 'Rajasthan', 'Sikkim', 'Tamil Nadu',
  'Telangana', 'Tripura', 'Uttar Pradesh', 'Uttarakhand', 'West Bengal',
];

// The first two digits of a GSTIN are the state's GST code.
export const GST_STATE = {
  '01': 'Jammu and Kashmir', '02': 'Himachal Pradesh', '03': 'Punjab', '04': 'Chandigarh',
  '05': 'Uttarakhand', '06': 'Haryana', '07': 'Delhi', '08': 'Rajasthan', '09': 'Uttar Pradesh',
  '10': 'Bihar', '11': 'Sikkim', '12': 'Arunachal Pradesh', '13': 'Nagaland', '14': 'Manipur',
  '15': 'Mizoram', '16': 'Tripura', '17': 'Meghalaya', '18': 'Assam', '19': 'West Bengal',
  '20': 'Jharkhand', '21': 'Odisha', '22': 'Chhattisgarh', '23': 'Madhya Pradesh',
  '24': 'Gujarat', '26': 'Dadra and Nagar Haveli and Daman and Diu', '27': 'Maharashtra',
  '29': 'Karnataka', '30': 'Goa', '31': 'Lakshadweep', '32': 'Kerala', '33': 'Tamil Nadu',
  '34': 'Puducherry', '35': 'Andaman and Nicobar Islands', '36': 'Telangana',
  '37': 'Andhra Pradesh', '38': 'Ladakh',
};

const GST_CHARS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

/** GSTIN shape AND its check character (the 15th), as the GST network computes it. */
export function gstinValid(g) {
  if (!/^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$/.test(g)) return false;
  let sum = 0;
  for (let i = 0; i < 14; i++) {
    const p = GST_CHARS.indexOf(g[i]) * (i % 2 ? 2 : 1);
    sum += Math.floor(p / 36) + (p % 36);
  }
  return GST_CHARS[(36 - (sum % 36)) % 36] === g[14];
}

// Common typos in the domains owners actually use.
const DOMAIN_FIX = {
  'gmial.com': 'gmail.com', 'gmai.com': 'gmail.com', 'gamil.com': 'gmail.com', 'gmail.co': 'gmail.com',
  'gmail.con': 'gmail.com', 'gnail.com': 'gmail.com', 'gmaill.com': 'gmail.com', 'yahooo.com': 'yahoo.com',
  'yaho.com': 'yahoo.com', 'yahoo.co': 'yahoo.co.in', 'hotmial.com': 'hotmail.com', 'outlok.com': 'outlook.com',
  'rediffmai.com': 'rediffmail.com', 'redifmail.com': 'rediffmail.com',
};
export function emailSuggestion(e) {
  const m = /^([^@\s]+)@([^@\s]+)$/.exec((e || '').trim().toLowerCase());
  if (!m) return null;
  const fix = DOMAIN_FIX[m[2]];
  return fix ? `${m[1]}@${fix}` : null;
}

export const BRAND_COLOURS = ['#7A2E4D', '#483FFD', '#0F766E', '#B45309', '#1D4ED8', '#9D174D', '#111827', '#6D28D9'];

export const DAYS = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
