# Cray Salon — Implementation Map

**Every surface, every route, every server call, and who builds it when.**

| | |
|---|---|
| **Companions** | `RULES.md` (binding) · `PHASES.md` (order) · `Cray-Salon-PRD-v4.md` (scope) · `ARCHITECTURE.md` (mechanisms) · `DESIGN.md` (visual) |
| **This file answers** | *What screens exist? What does each one read and write? What is the complete server API? Where does the code live?* |
| **Does not duplicate** | Feature rationale (PRD) · mechanism design (ARCHITECTURE) · component styling (DESIGN) |

> **Read this alongside a milestone card in `PHASES.md`.** The card says what to build; this file
> says exactly which screens and functions that means.

---

## 1. Surface inventory

**Four app shells, one console.** The shell is chosen from `app_role` at session start
(`ARCHITECTURE.md` §9.3). A user never sees two shells at once.

### 1.1 App — Unbound shell (`app_role: customer_unbound`, or no session)

| # | Route | Screen | M |
|---|---|---|---|
| U1 | `/` | Bootstrap — restore session, resolve shell, cached branding | 0 |
| U2 | `/join` | **Salon code** — scan QR or type code | 3 |
| U3 | `/join/confirm` | **Salon confirmation** — *"You're joining &lt;Salon&gt;"*, branded | 3 |
| U4 | `/join/phone` | **Phone entry** — already salon-branded, and carrying the **itemised consent notice** above the field: what is collected, why, who the Fiduciary is, and the salon's own privacy contact (DPDP s.5). The field is deliberately **not** autofocused - focus would scroll the notice away | 3 |
| U5 | `/join/otp` | **OTP verify** — resend with cooldown | 3 |
| U6 | `/join/welcome` | Binding complete → offer home-screen shortcut | 4 |

### 1.2 App — Customer shell (`app_role: customer`)

| # | Route | Screen | M |
|---|---|---|---|
| C1 | `/home` | **Home** — *21 Oct 2026: a search bar opening C16, the initials in the app bar opening Me, a "What would you like to do?" grid of action tiles (Book, Add money, Visits, Bills with a count, Refer, Birthday, Edit profile, Your data) and a Services row (icon, name, time, price; a tap books it). A push that lands while the app is open pops up as a notice.* *Redesigned 30 Sep 2026 (Claude Design): salon mark + name, "Hi Asha", bill and today cards, the next booking or "due around" (from the scheduled reminder) or a first-visit card with a salon photo, balance **with its line**, Refer row. The customer shell is Home / Book / Wallet / Me. **No offers card** - there is no offers feature behind it.* · *built 2026-09-29: when a bill arrives (push or on open) the app ASKS "How would you like to pay?" - Wallet / UPI (salon's Razorpay) / At the counter, nothing pre-selected, asked once per session and never after "at the counter"; a short wallet is spent in full (paid + bonus, bonus first, both shown) and the rest is asked about again; "at the counter" settles nothing. The bill card stays on home, then today's booking with the **start code**, big and read digit by digit; pull to refresh* | 7 |
| C2 | `/wallet` | **Wallet** — balance (never shown alone), paid/bonus separately, history. **Built** | 7 |
| C3 | `/wallet/add` | **Add Money** — packs, **disclosure block above the pay button**, server-priced quote. **Built**, with Razorpay Checkout behind `PaymentSheet` against the salon's own key | 7 |
| C4 | *(on C3)* | Payment result — sent / cancelled / failed, stated on the Add Money screen itself. A separate route would be a screen the customer lands on with nothing to do. **Never says "paid"**: the credit follows the webhook | 7 |
| C5-C8 | `/book` | **Book, in four steps on one route** (built 30 Sep 2026, Claude Design): ① service, grouped by the salon's categories, nothing selected on open · ② **add-ons — never pre-ticked** (skipped when the salon has none) · ③ stylist (Anyone or named) + date strip + free times from `available_slots`, add-ons included · ④ review, total, "you pay after your visit", confirm. One action id per review, reused on retry; `slot_taken` returns to ③ with the time cleared. No customer id is sent - `create_booking` takes it from the token | 6 |
| C9 | `/booking/:id` | Booking detail - status in fixed status colours, **cancel high on the screen, asked first** ("Keep it" is the filled choice). No reschedule button: rescheduling is cancel + book, and a one-tap reschedule would need a server path that does not exist | 6 |
| C10 | `/visits` | Visit history - date, services (as named when booked), stylist, amount, **Paid / Not paid yet** (never a guessed method). Empty state with a salon photo. **Built** | 5 |
| C15 | `/documents` | **Receipts and invoices** (0094) - a receipt per top-up ("not a tax invoice", on the document), a tax invoice or bill of supply per paid visit, as the database issued them; a paid visit in history opens its bill. The app computes no tax. **Built** | 13 |
| C11 | `/refer` | **Refer & Earn** — code, share link, pending/earned counts. The reward condition is stated ABOVE the code. **Built** | 9 |
| C12 | `/me` | **Me** - *redesigned 21 Oct 2026:* a profile card (initials, name, masked phone, **Edit profile**), tiles for Visits / Bills / Wallet / Refer, labelled menus (your details: edit, language, birthday · your activity · privacy), the fine print, **Sign out** (confirm sheet; refused while offline work is unsent; clears cached rows, branding and the push token; the binding stays), "App by Crayora" (the only Crayora mention). **Built** | 4 |
| C12a | `/me/edit` | **Edit profile** (0118) - name (2-60 characters, letters), language (also sent to the server, so messages arrive in it), birthday. The phone is shown locked: **Change** raises a correction request - a new number is a Crayora transfer, never an edit (RULES 4). "Something else wrong?" raises the same request. **Built** | 15 |
| O14 | `/more/banners` | **Banners** (0121) - the owner's (or a manager's) pictures on their customers' home: up to five, in order, each with what a tap opens, shown or not, and optional dates. The size is stated before anything is chosen - **1200 x 500 px, 12:5, JPG/PNG/WebP, under 1.5 MB** - and every picture is previewed in exactly the 12:5 frame customers see, with a word if its shape will be cropped. Images go to the brand bucket through the join Worker (`POST /brand/upload/banner`), which reads the salon and role from the session's signed token, so a file can only land in that salon's folder; `save_salon_banner` accepts only a URL in it. Customers: a swipe carousel at the top of home, never auto-advancing. **Built** | 15 |
| C17 | `/bookings` | **My bookings** (21 Oct 2026) - every booking in one place, as an order list: a bottom-bar tab with the count still to come. Chips All / Upcoming / Completed / Cancelled (each counted, one sideways row). Upcoming as tickets ("Today" with a live dot, "Tomorrow", "In 3 days") opening C9; completed visits Paid / Not paid yet with **Pay now** (the bill's own sheet) and their bill on tap; cancelled and missed bookings (`closedBookings()`, newly read) - and **Book again** on everything past: the same first service, if still on the menu, chosen and nothing else. Grouped by month. C10 `/visits` now opens this, filtered to completed. C9 opened straight from Confirm (`?new=1`) shows the "You're booked!" moment with confetti, and every live booking a tracker (Booked → Your visit day → Done). **Built** | 15 |
| C16 | `/search` | **Search the menu** - the salon's active services by name and category, matched on the phone as you type; each row shows its icon, time and price, and a tap opens `/book?service=<id>` with that service chosen and nothing else. **Built** | 15 |
| C13 | `/your-data` | **Your data** — consent per purpose, ask for a copy, ask for erasure, the salon's privacy contact. **Built (M7)**, not M12: withdrawal must be as easy as consent, and consent ships in M4 | 7 |
| C14 | `/feedback/:visitId` | Post-visit rating *(Tier 2)* | 14+ |

### 1.3 App — Owner shell (`app_role: owner` / `manager`)

| # | Route | Screen | M |
|---|---|---|---|
| O1 | `/day` | **Day view — mark-complete. The most important screen.** · *built 2026-09-27: one tap, 56dp, no dialog; works offline through the outbox; shows how many changes are waiting* · *2026-09-29: a booked row offers **Start** (the customer's code, checked online; "start without the code" when there is no app, no connection or the code is locked - queued, with the reason kept); mark-complete moved to the in-progress row, still one tap; "paying at the counter" shows when the customer said so* | 5 |
| O2 | `/day/walk-in` | Add walk-in booking · *built 2026-09-27: add-ons start UNTICKED, times come from `available_slots`, and the message says "booked" or "will book when you are online" - never the wrong one* | 6 |
| O3 | `/attention` | **Needs attention** — rejected offline actions · *built 2026-09-27: the reason in words (never a server string), retry reusing the same action id, and discard only ever by hand* | 6 |
| O4 | `/customers` | Customer list — keyset paginated, searchable · *built 2026-09-27: `list_customers` (keyset, name prefix or whole number), cache-first with an "as of" label, 200% text scale asserted* | 5 |
| O5 | `/customers/:id` | Customer detail — history, **balance read-only** · *built 2026-09-27; a test asserts the editing controls are ABSENT, not disabled* | 5 |
| O6 | `/dashboard` | **Dashboard** — stat tiles + cohort chart · *built 2026-09-29: one tap from the day view (owners and managers only); today computed from source so it cannot drift; spend and conversion in ONE card; an unripe cohort reads "not yet", never 0%; legend, direct labels, n and a table view; outstanding credit shown with no control and says so* | 10 |
| O7 | `/catalogue/services` | Services CRUD · *built 2026-09-27. Add/edit for owner and manager only (0041 refuses anyone else in the database); price collected in rupees and sent as paise; hidden rather than deleted, because history keeps its own snapshot* | 5 |
| O8 | `/catalogue/addons` | Add-ons CRUD + relevance | 5 |
| O9 | `/staff` | Staff + working hours · *12 Oct 2026: each stylist's week is set from Team (`/staff/:id/hours`, owner/manager, one shift a day in the app; the server takes several), and a stylist with no hours is flagged "cannot be booked"* | 5 |
| O10 | `/more/rules` | **Wallet bonus rule + bonus expiry**, reminder cycles, cancellation policy · *30 Sep 2026: built READ-ONLY - bonus, smallest top-up, bonus lifetime, "paid credit never expires", referral rewards and when they release, reminder cycle, cancellation policy, from the keys the ledger actually reads. **Bonus expiry is the owner's, and editable here** (12 Oct 2026, 0097: `public.set_bonus_expiry`, owner only, 0 = never or 30-730 days, audited, captured onto each lot at issue; the console's rules save now keeps it instead of resetting it to 180). The rest - bonus amount, top-up minimum, referral rewards, reminder cycle, cancellation policy - are Crayora's, set in the console, by design (PRD 4.2)* | 7 |
| O11 | `/more/hours` | Working hours, holidays · *built 12 Oct 2026 (0098): "when customers can book" per weekday, derived from the stylists' weeks (earliest start to latest end); holidays and time off listed, removable, and **Add a holiday** (a date range closes the whole salon). Before 0098 nothing wrote stylist hours - every salon had **no bookable time** - and a salon holiday blocked nothing; both fixed and gated (`booking/hours_test.sql` + a negative control). The salon-level `working_hours` column is read by nothing and is not used* | 5 |
| O12 | `/more/billing` | Subscription status, plan, **messaging spend per channel beside reminder conversion** (never one without the other), marketing-escalation setting (SMS default / WhatsApp opt-in) · *2026-09-29, partly: a read-only banner on O1 says why nothing can be recorded, from `my_salon_billing` (plan and price for owners only); the full screen waits for the designs* · *30 Sep 2026: the screen is built - plan, status, monthly price, paid-until, and "customer payments go to your own account". Messaging spend beside reminder conversion is on the dashboard, as one card (PRD 9.5) - not repeated here* | 11 |
| O13 | `/more/profile` | Salon profile — display name, branding *(read-only)* · *built 30 Sep 2026: name, legal name, address, phone, email, GSTIN and rate, privacy contact; the salon row is readable only on its business columns (0096)* | 4 |

> **O5 shows a balance and cannot change it.** There is no adjust control, no endpoint, and no
> permission (`RULES.md` §2). If a screen sketch contains one, the sketch is wrong.

### 1.4 App — Staff shell *(Tier 2)*

| # | Route | Screen | M |
|---|---|---|---|
| S1 | `/my/schedule` | Own schedule + assigned bookings | 14+ |
| S2 | `/my/schedule/:id` | Mark complete, add-on/bill update, tip | 14+ |
| S3 | `/my/earnings` | Commission from completed visits | 14+ |

### 1.5 Console (Next.js on Cloudflare)

> **Provider credentials live only here, in the console** (RULES 8.12). The owner app has **no**
> Integrations or Credentials screen: a salon can neither see nor change its Message Central,
> Razorpay, WhatsApp or RCS details. Crayora enters and rotates them on the salon's behalf.

| # | Route | Screen | M |
|---|---|---|---|
| K1 | `/login` | Admin login — **MFA required** | 2 |
| K2 | `/salons` | Salon list — status, plan, **bind rate**, last active | 2 |
| K3 | `/salons/new` | **Provision wizard** — identity → branding → catalogue → rules → integrations → commercials → owner | 2 |
| K4 | `/salons/:id` | Salon overview | 2 |
| K5 | `/salons/:id/branding` | **Branding studio** — live preview, contrast gate, publish | 2 |
| K6 | `/salons/:id/catalogue` | Services, add-ons, staff, rules | 2 |
| K7 | `/salons/:id/credentials` | **Write-only** secrets + *Test connection*. *Built: Message Central is checked with Message Central before storing (no SMS); Razorpay/WhatsApp/RCS store write-only and stay `untested`* | 2 |
| K8 | `/salons/:id/messaging` | WhatsApp template status, RCS agent status, send/ack rates **and cost per channel**, **OTP fallback count** | 8 |
| K9 | `/salons/:id/qr` | QR pack — regenerate, download PDF | 2 |
| K10 | `/salon/:id/billing` | Record offline setup fee · **activate** · subscription · dunning · *built 2026-09-29: setup fee with its amount (activation now refuses without paid/waived), plan + agreed price + billing start, offline payments (reference required, append-only, extend from the old due date), comp extensions (reason), the computed state and its dates, the notices as calls to make, and the plan features with overrides (K15 lives here)* | 11 |
| K11 | `/salons/:id/support` | **Support mode** — time-boxed, reason, masked PII · *built 2026-09-29 at `/salon/:id/support`: session with a reason and a time box (≤2 h), phones masked to four digits, "Show number" with its own reason, recent sessions listed* | 12 |
| K12 | `/customers/binding` | **Unbind / transfer** — super-admin only · exact-number lookup with a reason (audited) · unbind offered only with no history · transfer needs the destination, a typed reason, the balance **as disclosed** (must match) and a tick that the customer was told · *built 2026-09-15* | 4 |
| K13 | `/customers/wallet-correct` | **The only human path to a balance** | 7 |
| K14 | `/metrics` | MRR, churn, activation, push:WhatsApp, time-to-first-bind · *built 2026-09-29 from `platform_metrics`: MRR counts paid-up salons only* | 11 |
| K15 | `/flags` | Per-salon feature flags · *built 2026-09-29 on the salon's billing page, where the plan they override is shown beside them* | 11 |
| K16 | `/audit` | Audit log — filter by salon, actor, action | 2 |
| K17 | `/signups` | **Website signups** (0123): every application with its status (filling in, at payment, paid - not created, created), plan, amount, Razorpay payment id and `last_error`; **Create the salon now** retries a paid application (`app_admin.retry_signup_provision`, audited). The home list shows plan, first payment and whether a salon came from the website · **0124: "Leads & signups"** - filters To review / Abandoned / New accounts / Live / All, stage pill (account → plan → wizard → ready → checkout → paid → review → live), call and WhatsApp links, reminders sent, gateway status; `/signups/:id` detail with lead status and note (`app_admin.set_lead`) and **Email the owner** (`app_admin.send_signup_note`); the salon page links back to its application | — |
| K20 | `/coupons` | **Coupons (0138, ADR-46).** Any operator sees every code (what it gives, limits, uses, discount given, who used it); a super-admin creates one (percent, rupees, free trial, extra days; plans, cycle, dates, total uses or one-time, one mobile, note) and switches it off or on with a reason. Billing page: monthly/yearly switch (`set_billing_cycle`), yearly payment defaults (12 months at `renewal_paise`) | — |
| K19 | `/clients` · `/salon/:id/client` | **Client records (ERP, 0131-0136).** Every salon as a client, with a glowing board of what needs Crayora (red: overdue, read-only, a failed payment, a failed bank check; yellow: renewal within 7 days, follow-up due, bank not verified, keys missing) · per client: KPIs, WhatsApp with prefilled messages (payment reminder, payment link, welcome, …; the operator presses send), notes and follow-ups (`app_admin.add_client_note`), **renewal payment links** on Crayora's Razorpay (`payment_link_prepare` → Razorpay → `payment_link_created`; *Check with Razorpay* and *Cancel*), payments with their **Crayora invoices** (`/salon/:id/client/invoice/:invoiceId`, printable; CGST+SGST or IGST from the state codes, SAC 998314), the **bank account** (last four only; Re 1 check through RazorpayX, or *Mark verified* with how; the super admin may show the full number once, with a reason), tax IDs (PAN/TAN/Udyam), login emails, and the history | — |
| K20 | `/razorpay` | Every event Razorpay sent about **Crayora's own** account (`crayora_razorpay_events`), with what was done; a handler error glows red | — |
| K21 | `/settings` | **Super admin only.** Crayora's invoice identity: legal name, address, state and state code, GSTIN, PAN, SAC, GST rate, email, phone (`app_admin.set_platform_setting`, audited). Until the GSTIN is set, Crayora's documents are invoices without GST, not tax invoices | — |
| K18 | `/operators` (phone card) | **Every operator** sets their own mobile (`app_admin.set_operator_phone`, 0124, audited; refused if the number is a salon login) so the website's login sends them here. The operator list stays super-only | — |

**The salon panel (`/panel`, 6 Dec 2026; reach-out 7 Dec, 0131-0136).** The owner or a manager,
signed in as in the app, runs the salon from a browser. **Today** opens with a board of what needs
them - red: the plan payment overdue (with the open renewal link's *Pay* button, `my_salon_billing`
→ `pay_url`, 0136), the app read-only, ratings of 3 or fewer this week; yellow: renewal within 7
days, follow-ups due, birthdays this week, regulars who stopped coming. Each item opens the place
that deals with it. **Reach out** (owner/manager): six groups (`customer_segment`: follow-ups,
birthdays, lapsed, unused wallet, new, best), a message picker, and a WhatsApp button per customer
- the window opens on the click, `customer_message` renders the text in the customer's language,
`wa.me` opens with it, `log_customer_message` records it. A customer without the right consent
shows *No consent*, and the server refuses anyway (0134). **The customer drawer** (`customer_360`):
stats, favourites, next booking, quick WhatsApp messages, notes with a *Remind me on* date
(`add_customer_note`, `close_customer_follow_up`), and the customer's email for receipts
(`set_customer_email`). **Messages**: every template in `en` / `hi_Latn` / `hi`, ours or the
owner's (`list_message_templates`; the owner saves with `set_message_template`, a manager reads).
**Team**: each login's alert email (`set_login_email`).

**The website (`site/`, 0123/0124).** `/` features and pricing (plan buttons → `/login?next=start&plan=…`) · `/login` create account (name, mobile, city) or log in (mobile) → OTP; an operator's number gets a link to the console, `needs_profile` asks name and city · `/start` the nine-step application (plan, owner, salon, hours, services, branding, **online payments**, review, pay), login required · `/account` the owner's dashboard: milestones, next action, Crayora's note, gateway card (Razorpay keys write-only; PayU / PhonePe "coming soon" with a *tell me* button), plan, **Your data** (before payment: *Delete my application*, two-step, `delete` → `signup_delete`, 0137; after: how to ask), log out · `/unsubscribe?t=` stops reminder emails · `/salon-terms` (version `2026-12-08.2`) · `/privacy` + `/privacy-hi` the owner's own notice (Crayora as Fiduciary; RULES 11.7c), linked from `/login`, the review step, `/account` and every footer. Session in `localStorage` (`cray-signup-v1`: application id + token only). Optional Turnstile on `otp_send`.

---

## 2. Screen specs — the ones that carry real complexity

The rest follow the patterns in `DESIGN.md` §6. These do not.

### U2–U6 · The join flow *(M3–M4)*

| | |
|---|---|
| **Entry** | Cold open · QR deep link `https://craysalon-join.crayoratech.workers.dev/s/<code>` (code pre-filled) · Play Install Referrer |
| **Reads** | `app.resolve_join_code(code)` → `{display_name, branding}` — **anon**, rate-limited |
| **Writes** | `app.start_join(code, phone)` → `join_intents` · `otp-send` → challenge · `otp-verify {challenge_id, code, consents}` → **binds, then** returns the session (ADR-36, ADR-39). There is no client-side bind call |
| **States** | Idle · scanning (camera permission denied → manual entry) · resolving · **invalid code** · **salon not active** · rate-limited · OTP sent · OTP wrong (attempts left) · OTP expired · **already bound** · binding · bound |
| **Theming** | From U3 onward the app wears the salon's branding — logo, palette, fonts. This is the moment the white-label promise is kept. Built from the **resolved** token sets the console publishes (ADR-40); a document the app cannot theme from falls back to the neutral default **whole**, never half-themed |
| **Scanning** | In-app camera (`mobile_scanner`), and the same code arriving as a deep link when the phone's own scanner opens the QR. Both go through `JoinLink.parse`, so a wifi or payment QR is ignored rather than mistaken for a code. **A refused camera is a supported path**: manual entry always works. A link pre-fills the code and can never skip the confirmation screen |
| **27 Oct 2026** | **Two doors**: "Salon owner or staff? Sign in here" at the foot of the code step - a staff sign-in (code, work number, OTP; no customer notice or age question) onto a separate staff account (0121, ARCH 5.3a). **The notice, folded**: one card, "Privacy notice and terms"; opened, it scrolls in a box of its own with "scroll to the end" said under it, and the agree box ("I have read the notice and agree to the Terms of Service") stays locked until the end is reached. No code is sent until it is ticked |
| **Redesign, 21 Oct 2026** | A three-part progress bar (salon · number · code) and a back arrow on every step after the code; each step's action fixed at the bottom, in reach and above the keyboard; fields guide before anything is typed (`CRAY-` code, 10 digits without 0 or +91). **The OTP is six boxes** over one real field, sent the moment the sixth digit lands. **Auto-read, with permission:** Android's **SMS User Consent API** (`SmsConsentChannel.kt` behind `OtpAutofill`) - when the SMS arrives Android itself asks "allow this app to read this message?"; Allow fills and sends the code, Deny leaves typing. No `READ_SMS` (Play allows it only to SMS apps), and no SMS Retriever hash (the message is Message Central's template, RULES 16). iOS: the keyboard's own "From Messages" on a one-time-code field. Joining ends on a success check and **Let's go** - the session is live and the router holds the welcome until it is tapped |
| **Not yet** | Play Install Referrer - the `/s/<code>` page already passes the code to Play, but reading it back on first launch needs a Play Console listing to test against (M13) |

**Rules that bite here**

- The app themes itself **before** the phone screen. Never authenticate before the salon is known.
- **`already_bound` never names the other salon.** Copy: *"This number is already registered with a
  salon."* Nothing more.
- The OTP screen is salon-branded, because **the SMS itself cannot be** (`DESIGN.md` §9 / PRD
  §12.1a). This screen carries the identity the SMS can't.
- Binding and first login complete together. If the app dies between them, U1 finds the live
  `join_intent` on resume and completes silently; an expired intent returns to U2 with a plain
  explanation.
- Camera permission denial is a **first-class path**, not an error — typing the code is equal.

### C3 · Add Money *(M7)* — the highest-risk screen in the product

| | |
|---|---|
| **Reads** | `salons.wallet_rule` (`topup_paise`, `bonus_paise`, `min_topup_paise`, and **`bonus_expiry_days`** which only the owner sets, default 180) via `topup_quote`. The bonus is a **slab**: floor(amount / `topup_paise`) x `bonus_paise`, computed by `app.wallet_bonus_for` - the one function the credit also calls (0058) |
| **Writes** | Edge Function `create-payment-order` → Razorpay (the **salon's** account) |
| **States** | Idle · amount chosen · creating order · gateway open · pending · **captured** · failed · cancelled |

**The disclosure block sits above the pay button. Body size. Not collapsed. Not behind a link.**
It states, in the customer's language:

1. the amount and the bonus (`₹500 → ₹550`);
2. the **bonus expiry date**, as a date;
3. **paid credit never expires**;
4. usable **only at this salon**;
5. **cannot be withdrawn as cash**.

Credit posts **only** on webhook `captured` — never on the client callback (`RULES.md` §5.4.5).
The result screen (C4) must survive the app being killed mid-payment: on resume it polls payment
status rather than assuming failure.

### O1 · Day view *(M5–M6)* — the screen everything depends on

| | |
|---|---|
| **Reads** | Bookings for the selected day, from the **local cache first**, reconciled with the server |
| **Writes** | `app.mark_visit_complete(booking_id, final_amount, tip, client_action_id)` — idempotent, queued when offline |
| **States** | Loading · empty · list · **offline banner** · row-pending-sync · row-rejected |

- **Mark-complete is one tap. No confirm dialog.** The undo is tapping again.
- Feedback is **immediate and local** — the row settles at once whether or not the network
  answered. Offline is the normal case.
- A pending row shows a sync indicator; it is **not** an error style.
- A rejected row moves to O3 with the reason and a one-tap fix, and is **never** silently dropped.
- Nothing on this screen may wait on an animation or a network round-trip.
- **This screen must be fully usable in airplane mode.** That is a test, not an aspiration.

### C6 · Add-ons *(M6)*

Every add-on renders **unchecked**, always. Rows show name, `+₹price`, `+N min`. The running
total **and** the duration update on the same frame as the tap — no debounce, no spinner.
Changing add-ons changes the required slot length, so the slot grid on C7 must visibly refresh
rather than silently re-filter. Unavailable add-ons are **removed**, not greyed.

### O6 · Dashboard *(M10)*

Stat tiles (`DESIGN.md` §6.6), not charts: today's revenue, today's bookings, average bill,
repeat vs new, wallet collected, outstanding credit, reminder-generated bookings, **bind rate**.
Below them, the **cohort retention chart** — 30/60/90-day return, wallet vs non-wallet:

- Two series → `series1` / `series2`, fixed assignment (`DESIGN.md` §9.1).
- Legend **and** direct labels. Y axis `0–100%`, labelled.
- Tooltip carries the exact figures **and the cohort size** — a rate without an `n` is a claim
  without evidence.
- A **table view** of the same numbers sits below. It is the accessibility fallback and the thing
  the owner will screenshot.

All figures come from `daily_salon_metrics` / `retention_cohorts`, never from live aggregation.

### K3 · Provision wizard *(M2)*

Seven steps — identity, branding, catalogue, rules, integrations, commercials, owner — but
**one transaction** at the end (`ARCHITECTURE.md` §5.7). A failure creates nothing.

The wizard saves a **local draft** between steps so a 25-minute session survives a refresh; the
draft is not a database row. On submit, `app_admin.provision_salon(payload)` runs everything and
leaves the salon in status `setup`. **Activation is a separate, deliberate click** on K10.

### K5 · Branding studio *(M2)*

Live preview rendered from `packages/design-tokens` — the same package the Flutter app consumes,
so the preview cannot lie (`ARCHITECTURE.md` §7.2). Publish runs the **contrast gate** and is
**blocked** on failure, naming the failing pair. Publishing bumps `salon_branding.version`, which
re-themes installed apps on their next open.

---

## 3. Server API surface

### 3.1 Postgres RPCs — customer/owner reachable

| Function | Caller | Returns | Guarantees |
|---|---|---|---|
| `app.resolve_join_code(code)` | **anon** | `{display_name, branding}` | Active salons only · nothing else, ever · rate-limited |
| `app.start_join(code, phone)` | **anon** | `{ok}` | Writes `join_intents` (15 min TTL) · tightest rate limit in the system |
| `app.get_branding()` | any tenant | token document | Tenant-scoped |
| `public.available_slots(salon_id, service_id, staff_id, date, add_on_ids, step)` | customer, owner | slot list | Same function client and server use · *built 2026-09-27; SECURITY DEFINER because customers cannot read staff rotas (0041) but must see when they can come in* |
| `public.create_booking(client_action_id, service_id, starts_at, staff_id, customer_id, add_on_ids, source, notes)` | customer, owner | `{ok, booking_id, total_paise, minutes}` | Idempotent on `client_action_id` · exclusion constraint decides conflicts · price and duration SNAPSHOTTED onto `booking_items` · a customer books only for themselves, resolved from the database · *built 2026-09-27* |
| `public.cancel_booking(client_action_id, booking_id, reason)` | customer, owner | `{ok}` | Status transition · emits `booking.cancelled` · frees the slot at once (the constraint counts only pending/confirmed) · charges nothing, because a fee is money (M7) · *built 2026-09-27* |
| `public.mark_visit_complete(client_action_id, booking_id, final_amount, tip)` | owner, staff | `{ok, visit_id, already}` | **Idempotent** · offline-queued · emits `visit.completed` · a customer cannot call it at all · *built 2026-09-27; the wallet debit, loyalty award and package decrement land here at M7 (RULES 9.5)* |
| `app.record_consent(purpose, granted)` | customer | `{ok}` | Append-only |
| `public.my_app_config()` | any tenant | `{version, pulse, home_tiles, home_sections, switches, min_build, latest_build, update_url}` | The salon's own row only · `pulse` moves on any change a customer should see (branding, menu, plan, rules, config, announcement - triggers, 0119) · the app re-reads on it, live through Realtime on `salon_app_config`, and on open, resume and every 3 minutes |
| `public.update_my_profile(name, language)` | customer | `{ok}` or `{ok:false, reason}` | Their own row, those two columns only - never the phone (the binding) · name tidied, 2-60 characters with a letter · language one of `en`/`hi`/`hi_Latn`, which `app.notify` reads first · an erased customer has nothing to edit · *0118* |
| `public.set_my_email(email)` | customer | `{ok}` or `{ok:false, reason:'bad_email'}` | Their own row; empty removes it · where their receipts and invoices are emailed, in the salon's name · erased with their identity · the app's Edit profile · *0132* |
| `public.customer_segment(kind, limit)` | owner, manager | rows with `can_promote`, `can_service`, `last_messaged_at` | `birthdays` / `vip` / `new` / `wallet` / `lapsed` / `follow_ups` · tenant-scoped, live customers only · *0131* |
| `public.customer_message(customer, key, locale?)` | owner, manager | `{ok, phone, promotional, allowed, text}` | Renders a catalogue template for one customer; `allowed` from their current consent · *0131* |
| `public.log_customer_message(customer, template, promotional)` | owner, manager | `{ok}` or `no_consent` | Records a WhatsApp the owner opened; **whether it is promotional is the catalogue's call, not the caller's** (0134) |
| `public.customer_360(customer)` · `add_customer_note` · `close_customer_follow_up` · `set_customer_email` | owner, manager | | One customer's history; notes with an optional follow-up date (today or later) · *0131, 0132* |
| `public.list_message_templates()` · `set_message_template(key, locale, body)` | owner, manager · **owner** saves | | Body ≤ 320, must keep `{{salon}}`, no links, never our product name, only known `{{placeholders}}`, `[[optional parts]]` well formed (0133); null resets to the default · audited |
| `public.my_salon_billing()` | owner, manager, staff | `{state, renews_at, grace_ends_at, read_only, …}` | Staff see only `read_only`; owner and manager also see the plan, price and **the open renewal link** (`pay_url`, `pay_amount_paise`, `pay_expires_at`, 0136) |
| `public.request_data_right(kind, detail)` | customer | `{ok, already, request_id}` | `access` / `erasure` / `grievance` / **`correction`** (0118) · one open request per kind · 30-day due date |
| `app.ack_notification(delivery_id)` | any tenant | `{ok}` | Stamps `acked_at` — gates escalation |
| `app.request_data_export()` | customer | `{job_id}` | DPDP |

### 3.2 Postgres RPCs — internal only (jobs and workers)

`app.wallet_credit_from_payment` · `app.wallet_debit_at_checkout` · `app.wallet_expire_lot`
*(bonus lots only — raises on a paid lot)* · `app.referral_release_reward` · `app.rl_consume`
· `app.resolve_otp_sender` · `public.otp_finish_login` *(service_role; binding at login - ADR-39)*
· `public.custom_access_token_hook` *(supabase_auth_admin only)*.

**These five are the complete set of ledger callers** together with `app_admin.wallet_correct`
(`RULES.md` §5.2). The money leak test asserts the set has not grown.

### 3.3 `app_admin.*` — console server routes only

Every one writes `audit_log` **in the same transaction**. There is no way to call one without
being logged.

| Function | Notes |
|---|---|
| `provision_salon(payload)` | One transaction; leaves status `setup` |
| `activate_salon(salon_id, reason)` | The **only** path to `active`. Never automatic |
| `suspend_salon` / `reactivate_salon` | Status only. Never deletes |
| `publish_branding(salon_id, tokens)` | Runs the contrast gate; bumps `version` |
| `set_integration_secret(salon_id, provider, secret)` | **Write-only. No read counterpart exists** |
| `test_integration(salon_id, provider)` | Returns pass/fail + reason. Never the credential |
| `assert_super_admin(actor)` | Binding changes and wallet correction are super-admin only (ARCHITECTURE 14.3 #7) |
| `lookup_binding(actor, phone, reason)` | **Super-admin** · one complete number · audited found or not, last four digits only · returns salon, balance (paid/bonus), history counts, `can_unbind` |
| `unbind_customer(actor, phone, reason)` | **Super-admin** · correction path · **refused once any wallet, booking or visit exists** · ends the customer's sessions |
| `transfer_customer(actor, phone, to_salon_id, reason, acknowledged_balance_paise)` | **Super-admin** · **refuses unless the acknowledged balance equals the real one** · wallet and history stay · fresh customer, number and consent at the destination · ends the customer's sessions |
| `wallet_correct(customer_id, amount_paise, reason)` | The only human path to a balance |
| `record_setup_fee(salon_id, amount_paise, paid_on, reference)` | Offline payment record |
| `start_support_session(salon_id, reason)` | Time-boxed; every read inside is logged |

**The app, run from the console (0119, 23 Oct 2026)** - `app_admin.set_app_config` (home tiles
and sections in order, feature switches; any operator, reason required, audited),
`app_admin.set_app_versions` (lowest build allowed and newest, update link; super-admin, every
salon at once), `app_admin.publish_announcement` (one salon, or every live/setup salon for a
super-admin) and `end_announcement`, read-only `get_app_config` / `list_announcements`. Console:
**Salon → App home & announcements** and **App versions & broadcast**. In the app: the home grid
and sections follow the config; a switch off hides `referrals`, `birthday`, `search`,
`wallet_topup` (Add money says it is paused) or `announcements`; below `min_build` only "Please
update" shows (`UpdateGate`); below `latest_build` a dismissible banner. Fixed, never configurable:
a bill, today's booking and the next come first, and Your data stays in the app bar. Not possible
from here: new screens or features - those still need an app update (store policy).

### 3.4 Edge Functions

| Function | Trigger | Identity | Must |
|---|---|---|---|
| `otp-send` | App, pre-auth | publishable key | Resolve the salon via `resolve_otp_sender` (intent → binding → staff → **refuse**) · **since 0122 every code goes out from Crayora's 2Factor account** (`AUTOGEN`, ADR-42); older text below about salon credentials is superseded · VerifyNow `/verification/v3/send` · no salon account: under a **messaging trial**, Crayora's account as `trial`, not alerted; otherwise Crayora's as `platform` **and alert** (ADR-37) · salon account fails: Crayora's as `platform` **and alert** · store an `otp_challenges` row · return an opaque challenge id |
| `otp-verify` | App, pre-auth | publishable key | ≤5 attempts, not expired · 2Factor `VERIFY/{session}/{code}` · **only** on `OTP Matched`: consume the challenge · find/create the Auth user for the phone hash · **`otp_finish_login` binds before any session exists** - `already_bound` (409, names no salon), `salon_unavailable` (403) and `account_conflict` (409) return **no** session · `admin.generateLink` → `verifyOtp(token_hash)` → session, with `outcome` bound / returning / staff (ADR-36, ADR-39) |
| `salon-signup` | The website (`site/`), pre-auth, CORS allowlist | publishable key; holds the only grants on `signup_*` | Actions `plans`, `otp_send`, `otp_verify` (2Factor; returns a 32-byte application token, only its SHA-256 is stored), `load`, `save`, `checkout` (order on **Crayora's** Razorpay for the price in `public.plans`), `confirm` (HMAC if a signature is sent, else the order's payments; fetch, capture if authorized, require captured + matching order; then `signup_payment_confirmed`, which re-checks order and amount and creates the salon in `setup`). Alerts an unmatched or uncreated payment · 0123, ADR-43 · **0124 (ADR-44):** `otp_verify` takes name and city and returns `{admin, console_url}` for an operator's number (no token) or `{application_id, token, resumed, needs_profile}`; new actions `profile`, `logout`, `unsubscribe` (link token, no login), `gateway_save` (Razorpay only; token and lock checked, then the keys are checked with Razorpay, then `signup_gateway_save` - never echoed or logged), `gateway_interest`; `load` returns the salon's webhook URL, not its token; Turnstile on `otp_send` when `TURNSTILE_SECRET_KEY` is set · **0137:** `delete` (token checked; unpaid only, else 409 `paid`) erases the application with its Vault key, bank account, emails and codes · **0138 (ADR-46):** `quote` and `checkout` take `cycle` (`monthly`/`yearly`) and `coupon`; both return a `price` (list, discount, amount, months, trial and bonus days); a refused code is 422 `{error:'coupon', coupon_error}`. The wizard's pay step has the code box; `/` has a monthly/yearly switch (links carry `&cycle=yearly`) |
| `platform-mailer` | `craysalon-cron` Worker, 1 min | service key (bearer) | 0124, ADR-44 · `mail_claim` (runs the reminder enqueue, leases ≤20 rows) → render (`_shared/emails.ts`, 8 kinds) → Gmail SMTP 465 implicit TLS (`_shared/smtp.ts`, app password) → `mail_done`. No `GMAIL_APP_PASSWORD`: returns `configured:false` and claims nothing. Auth refused: stops the batch, alerts `mail_auth_failed`. Logs kinds and SMTP codes only |
| `crayora-rzp-webhook` | Razorpay, **Crayora's own account** | service role | 0131 · signature over the raw bytes with `CRAYORA_RAZORPAY_WEBHOOK_SECRET`, else dropped unread · filed once per Razorpay event id · **money is never taken from the body**: a paid link is re-read from Razorpay, a captured payment fetched by id, and the database checks the amount against what was asked · `payment_link.paid` → renewal recorded, period extended, Crayora's invoice emailed · `order.paid`/`payment.captured` → the website's first month if the page closed first · `fund_account.validation.*` → the bank check's result · anything else filed and emailed to Crayora. Never customer money - that is `rzp-webhook` |
| `rzp-webhook/{token}` | Razorpay, **per salon** | service role | Resolve salon **from the path token**, never the body · verify with that salon's secret · dedupe on `event_id` · re-verify amount · *built 2026-09-28: refuses outright when the salon has no webhook secret - an unverifiable payment notification would let anyone with the URL credit a wallet; answers 200 on anything it cannot act on so Razorpay stops retrying, and 500 only where a retry is genuinely wanted* |
| `create-payment-order` | Client | user JWT | Compute the amount **server-side** · *built 2026-09-28: `start_topup` validates against the salon's minimum and a ceiling, and the order is created for the amount the DATABASE stored, never the request's; a retried tap returns the same order rather than a second way to pay* |
| `dispatcher` | `pg_cron`, 1 min | service role | Drain `domain_events` → `pgmq` |
| `worker` | `pgmq` | service role | Idempotent handlers; dead-letter → Sentry |
| `notification-send` | worker | service role | The **category-aware** ladder: utility = push -> WhatsApp Utility -> SMS; marketing = push -> SMS -> WhatsApp Marketing (owner opt-in only). Salon credentials; skips unapproved WhatsApp cleanly; RCS rung designed but unpriced |
| `escalation-sweep` | `pg_cron`, 1 min | service role | Promote unacked pushes past their window |
| `export-customer-data` | RPC job | service role | JSON+CSV → R2 → 7-day signed URL |
| `qr-pack-render` | Console | service role | PDF → R2 → signed URL |

**Console admin API is Next.js route handlers**, not Edge Functions — they hold the service role
server-side and call `app_admin.*` (`ARCHITECTURE.md` §14.1).

---

## 4. Critical flows

### 4.1 Join *(M3–M4)*

```
scan/type code ──► app.resolve_join_code        (anon, rate-limited)
                        │ branding + name
                        ▼
                   theme the app  ◄── the white-label promise is kept here
                        │
                   confirm salon
                        ▼
                   app.start_join(code, phone)   ──► join_intents (15 min)
                        │
                   otp-send ──► resolve_otp_sender ──► VerifyNow
                        │                              │ intent → salon
                        │                              ▼
                        │                     salon's Message Central
                        │                     (platform fallback + alert)
                   otp-verify ──► VerifyNow validate (same account that sent)
                        │
                   otp_finish_login  ──► customer_identities (atomic, BEFORE the session)
                                     ──► customers (verified number) + consent defaults
                                     ──► binding_events
                                     ──► trigger: domain_event customer.bound → Automation J
                        ▼
                   session minted ──► claims hook stamps app_role + salon_id
```

### 4.2 Offline mark-complete *(M6)*

```
tap ✓ ──► optimistic local state (immediate)
     └──► outbox row { op: mark_complete, client_action_id, payload }

reconnect ──► drain FIFO ──► app.mark_visit_complete(..., client_action_id)
                                   │
              ┌────────────────────┼────────────────────┐
           applied              replay                rejected
              │                (no-op via              │
              ▼               idempotency_keys)        ▼
      domain_event visit.completed                "Needs attention" (O3)
              ▼                                    reason + one-tap fix
   Automation A: last-visit · next-due · ONE reminder
                 loyalty · package decrement · commission · metrics
```

**Money moves server-side, at sync.** The device records intent only (`RULES.md` §9.5).

### 4.3 Top-up *(M7)*

```
C3 Add Money ──► create-payment-order (server computes amount)
                      ▼
              Razorpay — THE SALON'S account
                      ▼
        rzp-webhook/{salon token}  ──► verify sig with that salon's secret
                                   ──► dedupe on event_id
                                   ──► re-verify amount vs order
                                   ──► only on `captured`:
                                          app.wallet_credit_from_payment
                                            → wallet_lots: paid (no expiry)
                                            → wallet_lots: bonus (+expiry, terms captured)
                                            → 2 ledger rows with balance_after
                                   ──► Automation B: receipt
```

### 4.4 Reminder → booking *(M8)*

```
Automation A ──► reminders row (unique on salon+customer+service+cycle_key)
                      ▼
              due ──► notification (intent)
                      ▼
              consent check ──► push (delivery_id)
                                   │
                        acked ─────┴───── not acked past window
                          │                      │
                        done                escalate → salon's WhatsApp
                       cost 0                (or skip if unapproved →
                                              no_channel_available)
                      ▼
              customer books ──► booking.confirmed ──► Automation C
                                                       stops duplicate reminders
```

---

## 5. File map

```
/
  CLAUDE.md  RULES.md  PHASES.md  IMPLEMENTATION.md
  DESIGN.md  ARCHITECTURE.md  Cray-Salon-PRD-v4.md

/packages/design-tokens/          ← consumed by BOTH app and console
  schema.json  tokens.ts  derive.ts  contrast.ts

/app/lib/
  core/        config · errors · result · logging · i18n · connectivity · theme
  data/
    remote/    supabase_gateway.dart   ← the ONLY place `.from(` / `.rpc(` appears
    local/     drift/  daos/  outbox/  branding_cache/
    repositories/
  domain/      entities · value_objects · use_cases      (no supabase import)
  features/
    join/  auth/  wallet/  booking/  customers/  day/
    attention/  dashboard/  referral/  settings/  staff/
  app/         router · shells · di
/app/l10n/     app_en.arb  app_hi.arb  app_hi_Latn.arb

/console/
  app/(auth)/login/
  app/salons/[id]/{branding,catalogue,credentials,messaging,qr,billing,support}/
  app/{customers,metrics,flags,audit}/
  server/admin/            ← service role lives here, calls app_admin.* only
  components/branding-preview/   ← renders from packages/design-tokens

/supabase/
  migrations/    0001_schema · 0002_rls · 0003_functions · 0004_constraints …
  functions/     otp-send · otp-verify · rzp-webhook · create-payment-order · dispatcher ·
                 worker · notification-send · escalation-sweep ·
                 export-customer-data · qr-pack-render · _shared/
  tests/         rls/ (leak + binding) · money/ · bookings/ · automations/
  seed/

/docs/adr/   /docs/runbooks/
```

---

## 6. Traceability

Feature → surfaces → server calls → milestone. Use this to check nothing is orphaned.

| Feature (PRD) | Screens | Server | M |
|---|---|---|---|
| Provisioning §6.2 | K3, K5–K7, K9 | `provision_salon`, `publish_branding`, `set_integration_secret`, `qr-pack-render` | 2 |
| Activation §6.2 | K10 | `record_setup_fee`, `activate_salon` | 2/11 |
| Join & binding §6.4–6.5 | U2–U6 | `resolve_join_code`, `start_join`, `otp-send`, `otp-verify`, `otp_finish_login` | 3–4 |
| White-label §6.6 | all app screens, K5 | `get_branding` | 4 |
| Transfer / unbind §6.5 | K12 | `unbind_customer`, `transfer_customer` | 4 |
| Catalogue §8.2 | O7–O9, K6 | table CRUD (RLS) | 5 |
| Booking + add-ons §9.3 | C5–C9, O2 | `available_slots`, `create_booking` | 6 |
| Mark-complete §4 | O1, S2 | `mark_visit_complete` → Automation A | 5–6 |
| Start code + customer pays §9.2a | O1, C1 | `my_visits_today`, `start_service`, `my_bills`, `pay_bill_from_wallet`, `start_bill_payment` (via `create-payment-order`), `request_counter_payment`, `visit_completed` push | 6–7 |
| Offline queue §15 | O1, O3 | outbox + `idempotency_keys` | 6 |
| Wallet §9.1 | C1–C4, O5, O10 | `create-payment-order`, `rzp-webhook`, ledger callers | 7 |
| Wallet correction §8.5 | K13 | `wallet_correct` | 7 |
| Reminders §9.2 | push only | Automations A, C, K · `ack_notification` · ladder incl. RCS | 8 |
| Refer & Earn §9.4 | C11 | `referral_release_reward` (D) | 9 |
| Dashboard §9.5 | O6 | `daily_salon_metrics`, `retention_cohorts` (E) | 10 |
| Billing §14 | O1 banner, K10, K14 | `set_billing`, `record_subscription_payment`, `extend_subscription`, `set_feature_flag`, `billing_overview`, `platform_metrics`, `my_salon_billing`, `my_features`, Automation I (`run_billing_lifecycle`) | 11 |
| DPDP §16A.4 | C13, K11 | `record_consent`, `request_data_export`, anonymise | 12 |

---

## 7. Screen build checklist

Apply to **every** screen before calling it done. This is `DESIGN.md` §13 in a per-screen form.

- [ ] **Four states** — empty, loading (static skeleton, no shimmer), error, **offline**
- [ ] Renders under a **dark brand, a pale brand, and the neutral default**
- [ ] Renders in **light and dark**, stamped and system
- [ ] `en`, `hi` (Devanagari metrics), `hi_Latn` (longest strings) — no clipping
- [ ] **200% text scale** — no clipping, no overlap
- [ ] Targets ≥48dp; primary action reachable one-handed
- [ ] Money: tabular figures, Indian grouping, labelled
- [ ] No raw hex, no raw font size, no off-scale spacing
- [ ] Reduced motion honoured; **no money animates**
- [ ] Every interactive element has a semantic label
- [ ] Reads are tenant-scoped through `SupabaseGateway`
- [ ] Writes that can happen offline carry a `client_action_id`
