# Feature test plan — every feature, click by click (7 Dec 2026)

Scope: everything a salon owner, manager, stylist, customer, applicant or Crayora operator can do
in the app, the website, the salon panel and the console, and the server functions behind them.
Results and anomalies are recorded in `2026-12-07-feature-test-results.md`.

## How each surface is tested

| Channel | What it drives | Against | Dummy data |
|---|---|---|---|
| **A. Server journeys** | every public RPC and every `app_admin` function, in the order people use them, as the real role (owner, manager, stylist, customer, operator, service) | the **hosted** database, real functions | one dummy salon, team and customers, created through the console's own functions inside a transaction that is **always rolled back** - nothing is left behind |
| **B. App clicks** | every screen of the four shells: tap every tab, tile, menu row, button, sheet and form | the real app widgets and router, in Flutter widget tests | fake backend with dummy salon "Studio Nine", customers Asha and Ravi, stylist Suresh |
| **C. Website clicks** | landing, login, the nine-step application, account, salon panel - every button and field | the real pages in Chromium (Playwright), served locally | a stateful fake of the `salon-signup` function and PostgREST, so no SMS is sent and nothing is written |
| **D. Console** | every console server action's database function (in A); type check and unit tests; a click checklist for an operator | hosted database (A) | as A |
| **E. Live smoke** | the deployed website, join site, console, Edge Functions and cron | production URLs, with harmless requests only (bad input, unauthenticated) | none |
| **F. Regression** | all 38+ database gates with their negative controls, plpgsql/orphan/call checks, 316 Flutter tests, structural gates, l10n, secret scan, CI | hosted database, local | each gate's own, rolled back |

**Why not the real app against the real server?** Every login - customer, staff, owner, panel,
website - goes through a 2Factor SMS code to a real phone. The server side of every step after
login is exercised for real in channel A; the screens are exercised for real in B and C. The one
link only a person can test is "the SMS arrives and the code is accepted" (listed in §G).

## A. Server journeys (hosted DB, rolled back)

| ID | Journey | Steps | Expected |
|---|---|---|---|
| A1 | Console onboarding | operator provisions salon (owner login, plan, setup fee) → publishes branding → sets rules, GST, grievance contact, review link, messaging identity, integration secret → services, add-ons, links, stylists → billing, setup fee paid, first subscription payment → activates | salon `setup` then `active`; join code issued; owner can sign in; every step audited |
| A2 | Owner set-up in the app | owner sets each stylist's week, adds a holiday and removes it, saves a banner, moves and deletes it, sets bonus expiry, birthday offer, win-back, review link, add-on relevance | each saved, refused for a stylist/customer where it should be |
| A3 | Team logins | owner starts a staff login, completes it, lists logins, switches one off and on; manager can run the day, stylist cannot edit the menu | roles enforced |
| A4 | Customer join | resolve the salon code → OTP challenge (as the Edge Function) → finish login with consents and age → customer exists, bound, consents recorded | one binding; branding readable before login |
| A5 | Customer profile and rights | update name and language, birthday, nominee set and cleared, consent withdrawn and given, ask for a copy, ask for erasure | all recorded; withdrawal as easy as consent |
| A6 | Booking | free slots exist for a provisioned salon; book with an add-on that fits; an add-on that does not fit is refused; a taken slot is refused; holiday blocks booking; cancel a booking | slots respect hours and holidays; add-ons never assumed |
| A7 | Visit and bill | customer reads the start code; stylist starts with a wrong code (refused) then the right one; complete with tip; quote; customer pays from wallet; counter payment; bills listed | visit paid; ledger balanced; bill (tax invoice) issued |
| A8 | Wallet | top-up quote with bonus; start a top-up; Razorpay capture (service) credits paid + bonus; history; documents show a receipt (not a tax invoice) | bonus set by rule; paid credit never expires |
| A9 | Growth | referral code; friend claims; friend's first paid visit releases rewards; monthly cap; rating prompt after visit, rate, summary, review link offered for every rating; birthday offer; due list | rewards only after a completed, paid visit |
| A10 | Owner reads | day/today, list customers, due customers, dashboard, insights, rating summary, billing | numbers match the journey's own visits and money |
| A11 | Operator support | support session with reason, support customer list masked, unmask with reason, end session; binding lookup; wallet correction; announcement publish/list/end; app config; feature flag; app versions; operators list; metrics; data-rights queue, export, erasure | every action audited; masked by default |
| A12 | Billing lifecycle and offboarding | extend, suspend (writes refused), reactivate, export, settle credit, purge with typed name | purge leaves anonymised money records |
| A13 | Website application | signup OTP begin/record/complete → profile → save each step → checkout → order recorded → payment confirmed → salon created in `setup` → lead status, note → unsubscribe | price from `plans`; salon only after server-confirmed payment |

## B. App clicks (Flutter widget tests, fake backend)

| ID | Shell | Click path | Expected |
|---|---|---|---|
| B1 | Join | Find your salon → type code → Continue → confirm salon → phone with notice, open notice, tick, age → Get my code → OTP boxes → welcome → Let's go | lands on Home; wrong code message; resend countdown |
| B2 | Customer | Home: search, banner, rating stars → sheet → send; next booking card; every action tile | each opens its screen |
| B3 | Customer | Book: service → add-on (none ticked) → stylist + day + time → review → confirm → booking detail → cancel ("Keep it" default) | booking listed; cancel asks first |
| B4 | Customer | My bookings: chips All/Upcoming/Completed/Cancelled; Book again | filters and prefill |
| B5 | Customer | Wallet → Add money: four amounts, typed amount, disclosure, Pay | disclosure before pay |
| B6 | Customer | Bills, Refer & earn (share), Birthday, Edit profile (name, language, birthday, phone change request), Your data (consents, copy, erasure, nominee), Appearance, Sign out | each works; sign-out confirm |
| B7 | Owner | Today: walk-in form, Start (code / without code), mark complete, checkout sheet; Needs attention | one tap complete; offline queued |
| B8 | Owner | Customers: search, detail (balance read-only, no edit control) | no adjust control exists |
| B9 | Owner | Dashboard and ratings, due list | renders numbers |
| B10 | Owner | More: Services add/edit/hide, Add-ons with "Goes with", Team + hours, Who can sign in (add, verify code, switch off), Rules (bonus expiry, birthday offer, referral cap), Hours + holiday, Banners, Billing, Salon profile | each saves through its API |
| B11 | Staff | Today, Customers, More - no owner-only controls | role enforced in UI |

## C. Website clicks (Playwright, fake backend)

| ID | Page | Click path | Expected |
|---|---|---|---|
| C1 | Landing | nav links, plan buttons, FAQ open/close, compare features | links go to `/login?next=start&plan=…` |
| C2 | Login | Create account: name, mobile, city → Send code → OTP boxes (type, paste) → wrong code → right code; Log in tab; change number; resend | session stored; goes to next |
| C3 | Application | all nine steps by clicking: plan, you, salon (pincode fill), hours presets and copy, services (popular, search, own service, stylists), logo and colour and languages, payments (keys form), review (edit links, consents), pay | each step validates; review lists everything |
| C4 | Account | each stage; Continue, gateway keys, Change plan, Log out | correct next action |
| C5 | Salon panel | salon code → number → OTP; every tab; cancel booking; customers search, CSV; due CSV; insights days; review link save; add a login → verify; switch a login; sign out | each calls the right RPC |
| C6 | Other pages | salon terms, unsubscribe, 404 | render, links work |

## D. Console

Every server action's `app_admin` function is exercised in A1, A11-A13. Plus: `tsc`, `vitest`,
build. Operator click checklist (needs an operator login with MFA): §G.

## E. Live smoke (production, harmless requests only)

Website pages 200; join site and QR landing 200; console refuses without Access; each Edge
Function rejects a malformed or unauthenticated request; cron Worker deployed; CI green.

## F. Regression

`node db/run.mjs test`, plpgsql check, orphan check, call check, negative controls, concurrency
test, `flutter analyze` + `flutter test`, `scripts/lint-gates.sh`, `scripts/l10n-check.sh`,
`scripts/secret-scan.sh`, console `tsc` + `vitest` + build, CI.

## G. Needs a person

1. A real SMS code arrives and signs in (customer, staff, owner, panel, website).
2. A real Razorpay payment (website first month; a customer top-up) in test mode.
3. Console click-through as an operator with MFA: provision, branding publish, catalogue, credentials,
   QR pack download, billing and activation, logins, support mode, binding, leads, metrics, audit.
4. A push notification arrives on a phone and is acknowledged.
