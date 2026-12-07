// The plan features the database gates - mirrors app.gated_features() (0125,
// 0127). Shared by the billing page (a client component) and the server, so it
// imports nothing. The database is the authority: a name it does not know is
// refused by app_admin.set_feature_flag whatever this list says.
export const FEATURES = [
  'dashboard', 'referrals', 'add_ons', 'birthday', 'banners', 'retention',
  'announcements', 'custom_font', 'win_back', 'insights',
] as const;

export type Feature = (typeof FEATURES)[number];
