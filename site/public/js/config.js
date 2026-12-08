// Public values only. The publishable key ships in the APK too (it is not a
// secret); it lets the browser reach the salon-signup Edge Function, which is
// its own gate.
export const SIGNUP_URL = 'https://khabztodwqamgywsfeel.supabase.co/functions/v1/salon-signup';
export const PUBLISHABLE_KEY = 'sb_publishable_6IqsxeTdgCkBKei2ETFLkg_HD5bf-hT';
export const SUPPORT_EMAIL = 'hello@craysalon.app';
// Where Crayora's operators are sent after the OTP (they log in there with
// Cloudflare Access, a password and an authenticator - never here).
export const CONSOLE_URL = 'https://craysalon-console.crayoratech.workers.dev';
// Cloudflare Turnstile site key (public). Empty = no challenge on "Send code";
// the server's rate limits still apply. Set it together with the Edge
// Function secret TURNSTILE_SECRET_KEY.
export const TURNSTILE_SITE_KEY = '0x4AAAAAAGkpM5w0mEfvf3-c';
