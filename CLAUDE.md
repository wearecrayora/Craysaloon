# Cray Salon — Project Context

## What this is

Multi-tenant SaaS Android app for local salons, **white-labelled per salon**. One codebase, one
database, many salons, fully isolated. Retention loop: wallet, reminders, add-ons, packages,
loyalty, referrals, owner dashboard.

**Owners apply and pay on the website** (`site/`, ADR-43): an eight-step form, the first month paid
through Razorpay on Crayora's own account, and the salon created in `setup` only after the server
confirms the payment. The application is the owner's **account** (one `/login` for new and
returning owners; an operator's number is only pointed at the console), with a dashboard, lead and
review emails to Crayora and at most three abandoned-cart reminders (ADR-44, 0124). Crayora can
still provision one by hand in the Next.js super-admin console on
Cloudflare, and **activation is always Crayora's human act**. Pricing: **no setup fee**; Starter
₹4,999, Growth ₹8,999, Pro ₹9,999 a month (`public.plans`), or yearly at 12 months less 10%
(monthly is the default). Super-admins create **coupon codes** in the console (`/coupons`): first
payment only, never below Re 1 - a free trial still takes Re 1 (0138, ADR-46, RULES 6.4d).

## Read these every session

| File | What it is |
|---|---|
| **`RULES.md`** | **THE BINDING RULES. Read first, every session, before any code.** §2 lists capabilities that deliberately do not exist |
| `PHASES.md` | Build order, milestone cards, what to read per milestone |
| `IMPLEMENTATION.md` | Every screen, route, RPC and Edge Function |
| `Cray-Salon-PRD-v4.md` | Scope, features, acceptance criteria |
| `ARCHITECTURE.md` | Mechanisms, invariants, ADRs. **On mechanism, ARCHITECTURE wins** |
| `DESIGN.md` | Tokens, typography, layout, components, motion, charts |
| `COMPLIANCE.md` | DPDP Act + Rules 2025, CERT-In, RBI/PA boundaries, dark patterns: what is built, what is a gap, what needs a lawyer. **Read before touching consent, notices, erasure or breach handling** |

Scope disputes go to the PRD. Mechanism disputes go to ARCHITECTURE. Fix the loser in the same
session — drift between the documents is how a rule quietly dies.

## Stack (do not substitute without asking)

- **App:** Flutter / Dart, install-first. **Android ships first (cost), iOS-ready from day one.**
  `app/ios` exists and CI builds it on a macOS runner every commit - never let it rot
- **Console:** Next.js, built with **vinext** and served by **Cloudflare Workers**; the static
  join site (QR landing, privacy policy) on **Cloudflare Pages** (Workers static assets).
  **Domain `craysalon.app`** (bought 7 Dec 2026, Crayoratech account, Worker custom domains):
  `craysalon.app` = the website, `join.craysalon.app` = the join site (new QRs encode it). The
  old addresses were **added to, never swapped out**: `craysalon-join.crayoratech.workers.dev`
  stays served and accepted (every QR printed before 7 Dec encodes it), and the site's
  `craysalon.crayoratech.workers.dev` redirects to the domain. The **Super Admin Console** stays on
  `craysalon-console.crayoratech.workers.dev`, behind Access. Moved from Vercel
  on 29 Sep 2026 (ARCHITECTURE §14.1). Deploy the console with `npm run deploy` in `console/`,
  the join site with `npx wrangler deploy` in `join/` - both to the **Crayoratech** Cloudflare
  account (the token in `.env`), never the other account wrangler may be logged in to. The console
  sits behind **Cloudflare Access** (`docs/runbooks/console-access.md`). **The Crayoratech account
  must be on Workers Paid** ($5/month): the free plan's 10 ms of CPU per request cannot render the
  console - branding, metrics and provision failed with Error 1102 (13 Oct 2026; decided over a
  move to Vercel, whose free plan forbids commercial use)
- **Dispatch clock:** the `craysalon-cron` Worker (`cron/`, no URL) calls `dispatch-notifications`
  every minute; deploy with `npx wrangler deploy` in `cron/`, same account. **Never put sending
  back on a GitHub schedule** - it fired every 4-6 hours (0100). GitHub only watches
  (`Dispatch watchdog`)
- **Auth:** Supabase Auth for **sessions** — the OTP itself is 2Factor's (below)
- **OTP:** **2Factor generates, sends and verifies the code** (`AUTOGEN` then `VERIFY`), from
  **Crayora's one account for every salon** (0122, ADR-42; key `TWOFACTOR_API_KEY`). The salon code
  is still entered BEFORE login. Supabase Auth issues the session only after 2Factor answers
  `OTP Matched`. **Never `AUTOGEN2`** (it returns the code), **no Send SMS Hook, no Supabase phone
  OTP**. No DLT registration of our own: OTPs go out under 2Factor's registered sender. Message
  Central remains only for salons' own WhatsApp/SMS reminders (paid fallback, currently off)
- **Salon website:** static, in `site/`, served by the `craysalon` Worker
  (`https://craysalon.app`); deploy with `npx wrangler deploy` in `site/`, same account.
  The form talks only to the `salon-signup` Edge Function
- **Platform email:** Crayora's own mail (leads, review, reminders, go-live) is queued in
  `platform_emails` and sent by the `platform-mailer` Edge Function, which the `craysalon-cron`
  Worker calls every minute - **Cloudflare Email Sending** over SMTP on 465, from
  `hello@craysalon.app`, replies to `hello@craysalon.app` (secret `CF_EMAIL_API_TOKEN`, an account
  token with only *Email Sending: Edit*; 8 Dec 2026). **Never Gmail**: the fallback was removed
  (8 Dec 2026), and every public contact address is `hello@craysalon.app`. Inbound mail to `@craysalon.app` is Cloudflare Email
  Routing, forwarded to `crayoratech@gmail.com`.
  Never send mail inline from a request; queue it with a dedupe key
- **DB + isolation:** Supabase Postgres + Row-Level Security
- **Files:** Cloudflare R2 (logos, photos, invoices, QR packs) — signed URLs for private objects
- **Serverless + all messaging/payment calls:** Supabase Edge Functions
- **Payments:** Razorpay — **each salon's own account**. Wallet top-ups are non-refundable
- **Push:** Firebase Cloud Messaging — primary channel, ack-gated
- **Crash reporting:** Sentry, org `jyotiranjan-sahoo` (de region), three projects (6 Dec 2026):
  `craysalon-app` (`SENTRY_DSN` in `.env`, baked into the APK by `scripts/build-apk.sh`),
  `craysalon-console` (wrangler secret on the console Worker) and `craysalon-backend` (Supabase
  Edge Function secret `SENTRY_DSN`). The Sentry MCP is in `.mcp.json`
- **i18n:** `en` / `hi` / `hi_Latn` from day one

## Environment

- **Development runs against the HOSTED Supabase project** — no Docker, no local stack
  (`PHASES.md` option A). Apply migrations with `scripts/db-push.sh`. **Never `db reset`** — it
  would wipe shared data.
- Secrets live in `.env` (gitignored). `.env.example` documents the shape.
- Supabase uses the **new API key format**: `sb_publishable_…` (public, ships in the client) and
  `sb_secret_…` (**server-side only**). JWTs are **ES256, verified via JWKS** — there is no shared
  symmetric secret.
- Vendored agent skills are gitignored. Reinstall with:
  `npx -y skills add cloudflare/skills --skill '*' --yes` and
  `npx -y skills add cloudflare/vinext --skill '*' --yes` (the console's build)

## Non-negotiable rules

Full list in `RULES.md`. The ones most often broken:

1. Every table has `salon_id`. Every query tenant-scoped. RLS **enabled AND forced**.
   Never write a query that can return another salon's data. **Tenant scoping is not enough:**
   `authenticated` includes customers, and permissive policies are OR'd, so row ownership needs a
   **restrictive** policy keyed on `app.current_customer_id()` (RULES 3.8a, ADR-41). A table with a
   `customer_id` and no restrictive policy fails CI. **Writes need a role rule too** (RULES 3.8b):
   Crayora-only for `salons`/`salon_branding`, server-only for `visits`/`booking_items`/`reminders`,
   owner-or-manager for the catalogue and the team, own-rows for the rest.
2. **Salon code comes before login.** Never authenticate before the salon is known.
3. One phone number has exactly **one active binding**. No switch path, no such API.
   Unbind and transfer are audited Crayora super-admin actions only.
4. Secrets are server-side only, encrypted at rest, **never readable back** through any UI or API.
   A salon's provider credentials (Message Central, Razorpay, WhatsApp, RCS) are set and changed
   **only by Crayora, in the console** - no owner/manager/staff screen, endpoint or permission
   (RULES 8.12, asserted by the admin-plane gate). **One exception:** the applicant may enter their
   own Razorpay keys on the website **until the salon is live** - write-only, checked with Razorpay
   first, locked at activation (RULES 8.12a).
5. `wallet_transactions` and `loyalty_ledger` are **append-only**. Reversals are new rows.
   **Money never moves offline.**
6. **Only five callers may post to a ledger** (`RULES.md` §5.2). Neither owner nor manager is one.
   Do not build an adjustment screen, endpoint, or permission.
7. Wallet top-ups are **non-refundable**; **paid credit never expires** (no field, no code path);
   bonus expiry is set by the owner in the app and captured onto each lot at issue.
8. **Licensing boundaries — never "simplify" these:** customer money settles into the salon's own
   Razorpay account (no Crayora float), and credit is redeemable only at the issuing salon.
9. Add-ons are **never pre-selected**.
10. Referral rewards release only after a **completed, paid** first visit.
11. Salons are created **only** by the console or by a **server-confirmed** website payment
    (`salon-signup` → `signup_payment_confirmed`) — never SQL, never a deploy, never the browser's
    say-so. The price comes from `public.plans`. A self-signup salon lands in `setup`; activation is
    a deliberate human action.
12. Prefer push (free) over WhatsApp (paid, billed to the salon); gate escalation on a delivery
    **ack**, never on FCM's response. **Since 14 Oct 2026 the paid fallback is OFF**
    (`app.paid_fallback_enabled()`, 0108): push is the only channel; the OTP is unaffected.
13. Owner write-actions — above all **mark-complete** — work offline and sync idempotently.
    Rejected actions surface in "Needs attention", never dropped.
14. Consent is per-purpose and withdrawable, and **withdrawal must be as easy as consent**
    (`set_consent`, 0051). **Consent without an itemised notice is not consent** (RULES 11.6a), and
    only the person themselves may give it — no staff path ticks a box for a customer. The **salon**
    is the Data Fiduciary; Crayora is the Processor. Never hard-delete a financial record — erasure
    is anonymisation: identity goes, the books stay. A breach has two clocks: **6h CERT-In, 72h
    Board** (RULES 11.10).
15. **The launcher icon cannot be changed at runtime** on either platform. Android: in-app
    branding + pinned home-screen shortcut. **iOS has no equivalent** - in-app branding only.
    Do not attempt anything else.
15b. **Android ships first; the code stays iOS-compatible.** Never write platform-specific code
    outside a platform abstraction, and never let `app/ios` fall out of sync. CI builds iOS on a
    macOS runner because nobody here has a Mac.
16. **The OTP message cannot be branded** — its template belongs to 2Factor. Do not write code
    that templates, brands or validates it.

## Design

`DESIGN.md` is binding. Most often broken:

- The app is **white-labelled** — never hard-code a colour, font or radius, and never tint
  surfaces with the brand colour.
- `onPrimary`, `brandInk` and every derived step are computed at publish. Publish is **blocked**
  if contrast fails.
- **Status and chart colours are never themed.** Charts use a fixed CVD-validated palette capped
  at three series.
- **Never animate a money value.** No bounce easing. Skeletons do not shimmer.
- Money: tabular figures, Indian grouping (`₹1,20,500`).
- A salon serving Hindi customers may only use a **Devanagari-capable** font; Devanagari gets
  +2dp line height and zero letter-spacing.

## Definition of done

Each feature passes its PRD acceptance criteria, the milestone gates in `PHASES.md`, and the
per-screen checklist in `IMPLEMENTATION.md` §7.

**Hard CI gates:** the catalogue-driven cross-tenant leak test, the binding-exclusivity test, the
money test, the index-scope test, the admin-plane test, the join-flow test, the bind-flow test, the **customer-scope test**, the **write-scope test**, the **customer-list test**, the **booking test**, the **data-rights test**, the **reminder test**, the **staff-push test**, the **age test**, the **nominee test**, the **birthday test**, the **win-back test**, the **ratings test**, the **operators test**, the **profile test**, the **app-config test**, the **login-as test**, the **banners test**, the **referral test**, the **dashboard test**, the **start-and-pay test**, the **billing test**, the **offboarding test**, the **documents test**, the **bonus-expiry test**, the **hours test**, the **signup test**, the **plans test**, the **client-records test**, the **retention test**, the **coupons test**, the OTP test and the messaging-access test — plus their **negative controls**,
which create - on purpose - an unprotected table, an unaudited `app_admin` function, an
owner-callable payment-key function, a customer table protected only by `salon_id`, a dropped
one-reminder-per-cycle index, an escalation sweep that ignores the ack, a `start_service` that
accepts any code, a bill payment that credits the wallet, a `salon_writable` that ignores a
lapsed subscription, a purge that keeps the closed salon's bindings, a support view that needs
no session, a top-up receipt numbered as a tax invoice, a console rules save that resets the owner's bonus expiry, a salon holiday that blocks no booking, a signup confirmation that ignores the amount paid, a website gateway-key save that still works after the salon is live, a capture that accepts another salon's payment, a consent trigger that no longer looks at age and a staff notifier that messages switched-off logins a nominee table any customer of the salon can read a birthday scan with no once-a-year constraint and an operator switch-off that leaves their session alive and a customer who can write their own phone number and an announcement readable outside its dates and a customer login that reuses the staff account and a banner image accepted from anywhere and a plan lookup that grants every plan every feature and a staff-login cap left to the owner's screen and a staff-number code any session can redeem and a win-back scan with no once-per-lapse constraint and a review link offered only to happy customers and a renewal link that extends the salon whatever was paid and an owner's message that carries a link and a WhatsApp offer let through because the caller called it a service message and an application erase that would delete a paid application and one that leaves the Razorpay key in Vault and a one-time coupon two orders can both use and a 100% coupon that costs nothing, and require
the matching gate to go red. Never skipped, never deleted, never narrowed to pass. A gate that has
only ever been seen passing is not known to be a gate.

**A pgTAP plan must match the run** (`scripts/db/run.mjs`, since 30 Sep 2026). pgTAP only
*prints* "planned N but ran M"; the runner now fails on it, and on a file with no plan. Five gates
had drifted. Adding an assertion means bumping `plan(n)` in the same edit.

**Every function must be reachable** (`scripts/db/orphan-check.mjs`). Four times in M7-M10 a
function was correct, gated, and called by nothing - reminders never sent, the wallet never spent,
Automations A and C never run, and a Razorpay webhook that could never credit a wallet because it
called `app.*` over PostgREST, which exposes only `public`. The check computes reachability from
roots that actually run, and names any `rpc('x')` where `x` is not in `public`. Write the caller in
the same session as the function.

**Every plpgsql body is statically checked** (`scripts/db/plpgsql-check.mjs`, in CI). PostgreSQL
validates only syntax at `CREATE` time, so a function naming a column that does not exist is
accepted and fails at the first call - in production, on a path nobody clicked. That happened three
times in M8 alone. Do not add a function without running it.

**Adding a function to `app_admin`?** Call `app_admin.close_privileges()` at the end of that
migration. `CREATE FUNCTION` grants EXECUTE to PUBLIC, and `ALTER DEFAULT PRIVILEGES` does not
stick on this database (migration 0020), so the admin plane is closed by an action, not a
property.

## Build order

Follow `PHASES.md`. One milestone per session. Console (M2) and binding (M4) come before the
product surfaces. Simulated payments first, then live.
