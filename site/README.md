# Cray Salon — the salon website

Static site where salon owners see the plans and apply (ADR-43, migration 0123).
Served by the `craysalon` Worker at **https://craysalon.app**; `www.craysalon.app` and the first
address, `craysalon.crayoratech.workers.dev`, redirect there (`src/worker.ts`). No build step, no framework, no analytics.

| Path | What |
|---|---|
| `/` | Landing page: features, how it works, pricing (Starter ₹4,999 · Growth ₹8,999 · Pro ₹9,999 a month, no setup fee), comparison, FAQ |
| `/start` (`?plan=starter\|growth\|pro`) | The application: 8 steps with a tracker, autosaved to the server |
| `/salon-terms` | Subscription and data-processing terms (version `2026-12-05`; `TERMS_VERSION` in `js/start.js` must match) |

## How the application works

1. **Plan**, then **the owner's mobile**, verified by a 2Factor OTP. Nothing is stored before that.
   The server returns an application token; only its SHA-256 is kept. The browser keeps the token
   in `localStorage`, so the owner can close the tab and resume.
2. Salon details (PIN fills city and state, GSTIN checked and fills the state), hours (presets,
   copy Monday), services (tap-to-add presets by salon type, prices editable) and stylists, logo
   and colour (suggested from the logo), review, both consents.
3. **Payment.** The server creates a Razorpay order on Crayora's account for the price in
   `public.plans`. The browser only opens Razorpay Checkout. After payment the page asks the
   server to **confirm**; the server checks with Razorpay itself and the database creates the salon
   in `setup`. The success screen is shown only from the server's answer, so there is no way
   around the payment step.
4. Crayora then connects the salon's own Razorpay, checks the branding and switches it on in the
   console. A paid application that failed to create shows on the console's **Website signups**
   page with a retry button.

Every call goes to one Edge Function, `salon-signup` (`supabase/functions/salon-signup`). Its URL
and the publishable key are in `public/js/config.js`. The CSP in `public/_headers` allows only that
host, Razorpay and the India Post PIN API.

## Run and deploy

```sh
npx wrangler dev --ip 127.0.0.1 --port 8787   # local; the form calls the hosted function
npx wrangler deploy                            # Crayoratech account, as for join/ and cron/
```

`salon-signup` allows `http://127.0.0.1:8787` and `http://localhost:8787` by default
(`SIGNUP_ALLOWED_ORIGINS` overrides).
