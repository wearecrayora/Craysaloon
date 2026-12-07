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
// repeat: how soon a customer is usually due again, in days (drives reminders).
// for: who the line is for - m (men's salon), w (women's), both when absent.
// pop: one of the "popular picks" a new salon of that kind usually starts with.
const C = [
  // Hair - cut and style
  { name: 'Haircut', category: 'Hair', price: 200, mins: 30, repeat: 30, for: 'm', pop: 1 },
  { name: 'Haircut + beard', category: 'Hair', price: 280, mins: 40, repeat: 30, for: 'm', pop: 1 },
  { name: 'Kids haircut', category: 'Hair', price: 150, mins: 20, repeat: 30 },
  { name: 'Hair wash', category: 'Hair', price: 100, mins: 15, repeat: null, for: 'm' },
  { name: 'Hair styling', category: 'Hair', price: 250, mins: 20, repeat: null, for: 'm' },
  { name: 'Haircut', category: 'Hair', price: 400, mins: 45, repeat: 45, for: 'w', pop: 1 },
  { name: 'Advanced haircut', category: 'Hair', price: 700, mins: 60, repeat: 60, for: 'w' },
  { name: 'Hair wash + blow-dry', category: 'Hair', price: 350, mins: 30, repeat: null, for: 'w', pop: 1 },
  { name: 'Ironing / straightening', category: 'Hair', price: 500, mins: 40, repeat: null, for: 'w' },
  { name: 'Curls / tonging', category: 'Hair', price: 600, mins: 45, repeat: null, for: 'w' },
  { name: 'Party hairdo', category: 'Hair', price: 800, mins: 45, repeat: null, for: 'w' },
  // Hair colour
  { name: 'Hair colour', category: 'Hair colour', price: 500, mins: 45, repeat: 45, for: 'm', pop: 1 },
  { name: 'Beard colour', category: 'Hair colour', price: 200, mins: 20, repeat: 30, for: 'm' },
  { name: 'Highlights', category: 'Hair colour', price: 1200, mins: 60, repeat: 90 },
  { name: 'Root touch-up', category: 'Hair colour', price: 800, mins: 60, repeat: 30, for: 'w', pop: 1 },
  { name: 'Global hair colour', category: 'Hair colour', price: 1800, mins: 90, repeat: 60, for: 'w' },
  { name: 'Balayage / ombre', category: 'Hair colour', price: 3500, mins: 150, repeat: 120, for: 'w' },
  { name: 'Henna / mehendi (hair)', category: 'Hair colour', price: 400, mins: 60, repeat: 30, for: 'w' },
  // Hair treatments
  { name: 'Hair spa', category: 'Hair treatment', price: 800, mins: 45, repeat: 30, pop: 1 },
  { name: 'Anti-dandruff treatment', category: 'Hair treatment', price: 900, mins: 45, repeat: 30 },
  { name: 'Hair fall treatment', category: 'Hair treatment', price: 1200, mins: 60, repeat: 30 },
  { name: 'Keratin treatment', category: 'Hair treatment', price: 4000, mins: 150, repeat: 120 },
  { name: 'Smoothening', category: 'Hair treatment', price: 4500, mins: 180, repeat: 150, for: 'w' },
  { name: 'Rebonding', category: 'Hair treatment', price: 5000, mins: 210, repeat: 180, for: 'w' },
  { name: 'Botox hair treatment', category: 'Hair treatment', price: 5500, mins: 150, repeat: 120, for: 'w' },
  // Beard and shave
  { name: 'Beard trim', category: 'Beard & shave', price: 100, mins: 15, repeat: 14, for: 'm', pop: 1 },
  { name: 'Beard styling', category: 'Beard & shave', price: 150, mins: 20, repeat: 14, for: 'm' },
  { name: 'Clean shave', category: 'Beard & shave', price: 80, mins: 20, repeat: 7, for: 'm', pop: 1 },
  { name: 'Royal shave (hot towel)', category: 'Beard & shave', price: 250, mins: 30, repeat: 14, for: 'm' },
  { name: 'Moustache trim', category: 'Beard & shave', price: 50, mins: 10, repeat: 14, for: 'm' },
  // Skin and facial
  { name: 'Clean-up', category: 'Skin & facial', price: 500, mins: 40, repeat: 21, pop: 1 },
  { name: 'Facial', category: 'Skin & facial', price: 800, mins: 60, repeat: 30, pop: 1 },
  { name: 'Fruit facial', category: 'Skin & facial', price: 700, mins: 50, repeat: 30 },
  { name: 'Gold facial', category: 'Skin & facial', price: 1500, mins: 60, repeat: 30 },
  { name: 'Hydra facial', category: 'Skin & facial', price: 2500, mins: 60, repeat: 30 },
  { name: 'Anti-ageing facial', category: 'Skin & facial', price: 2000, mins: 75, repeat: 30 },
  { name: 'De-tan', category: 'Skin & facial', price: 500, mins: 30, repeat: 30, pop: 1 },
  { name: 'Bleach (face)', category: 'Skin & facial', price: 300, mins: 20, repeat: 30 },
  { name: 'Face massage', category: 'Skin & facial', price: 300, mins: 20, repeat: 30 },
  { name: 'Blackhead removal', category: 'Skin & facial', price: 250, mins: 20, repeat: 21 },
  // Threading
  { name: 'Eyebrow threading', category: 'Threading', price: 50, mins: 10, repeat: 14, for: 'w', pop: 1 },
  { name: 'Upper lip threading', category: 'Threading', price: 30, mins: 5, repeat: 14, for: 'w', pop: 1 },
  { name: 'Forehead threading', category: 'Threading', price: 30, mins: 5, repeat: 14, for: 'w' },
  { name: 'Chin threading', category: 'Threading', price: 30, mins: 5, repeat: 14, for: 'w' },
  { name: 'Full face threading', category: 'Threading', price: 150, mins: 20, repeat: 21, for: 'w' },
  { name: 'Eyebrow shaping', category: 'Threading', price: 80, mins: 10, repeat: 21, for: 'm' },
  // Waxing
  { name: 'Waxing - full arms', category: 'Waxing', price: 300, mins: 30, repeat: 21, for: 'w', pop: 1 },
  { name: 'Waxing - full legs', category: 'Waxing', price: 450, mins: 40, repeat: 21, for: 'w', pop: 1 },
  { name: 'Waxing - underarms', category: 'Waxing', price: 100, mins: 10, repeat: 21, for: 'w' },
  { name: 'Waxing - full body', category: 'Waxing', price: 1800, mins: 90, repeat: 30, for: 'w' },
  { name: 'Rica waxing - full arms', category: 'Waxing', price: 500, mins: 30, repeat: 21, for: 'w' },
  { name: 'Face waxing', category: 'Waxing', price: 250, mins: 20, repeat: 21, for: 'w' },
  { name: 'Chest / back waxing', category: 'Waxing', price: 600, mins: 40, repeat: 30, for: 'm' },
  // Hands and feet
  { name: 'Manicure', category: 'Hands & feet', price: 500, mins: 40, repeat: 21, pop: 1 },
  { name: 'Pedicure', category: 'Hands & feet', price: 700, mins: 50, repeat: 21, pop: 1 },
  { name: 'Spa pedicure', category: 'Hands & feet', price: 1000, mins: 60, repeat: 30 },
  { name: 'Nail polish', category: 'Hands & feet', price: 150, mins: 15, repeat: 14, for: 'w' },
  { name: 'Gel polish', category: 'Hands & feet', price: 800, mins: 45, repeat: 21, for: 'w' },
  { name: 'Nail extensions', category: 'Hands & feet', price: 1500, mins: 90, repeat: 21, for: 'w' },
  { name: 'Nail art', category: 'Hands & feet', price: 500, mins: 30, repeat: 21, for: 'w' },
  // Makeup and bridal
  { name: 'Party makeup', category: 'Makeup & bridal', price: 2000, mins: 60, repeat: null, for: 'w' },
  { name: 'Engagement makeup', category: 'Makeup & bridal', price: 6000, mins: 120, repeat: null, for: 'w' },
  { name: 'Bridal makeup', category: 'Makeup & bridal', price: 15000, mins: 180, repeat: null, for: 'w' },
  { name: 'Saree draping', category: 'Makeup & bridal', price: 500, mins: 20, repeat: null, for: 'w' },
  { name: 'Mehendi (hands)', category: 'Makeup & bridal', price: 800, mins: 60, repeat: null, for: 'w' },
  { name: 'Groom makeup', category: 'Makeup & bridal', price: 3000, mins: 60, repeat: null, for: 'm' },
  { name: 'Groom package', category: 'Makeup & bridal', price: 5000, mins: 150, repeat: null, for: 'm' },
  // Spa and massage
  { name: 'Head massage', category: 'Spa & massage', price: 200, mins: 20, repeat: 30, pop: 1 },
  { name: 'Head, neck & shoulder massage', category: 'Spa & massage', price: 400, mins: 30, repeat: 30 },
  { name: 'Foot massage', category: 'Spa & massage', price: 400, mins: 30, repeat: 30 },
  { name: 'Body massage', category: 'Spa & massage', price: 1500, mins: 60, repeat: 30 },
  { name: 'Body polishing', category: 'Spa & massage', price: 2500, mins: 75, repeat: 45 },
];

/** Every suggestion that fits a salon of this kind, in catalogue order. */
export function presetsFor(kind) {
  const k = kind === 'men' ? 'm' : kind === 'women' ? 'w' : null;
  if (k) return C.filter((s) => !s.for || s.for === k);
  // Unisex: both, with the two haircuts told apart.
  return C.map((s) => s.name === 'Haircut' && s.for
    ? { ...s, name: s.for === 'm' ? "Men's haircut" : "Women's haircut" }
    : s);
}

/** The categories, in the order an owner reads a menu. */
export function presetGroups(kind) {
  const groups = new Map();
  presetsFor(kind).forEach((s, i) => {
    if (!groups.has(s.category)) groups.set(s.category, []);
    groups.get(s.category).push({ ...s, i });
  });
  return [...groups.entries()];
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
