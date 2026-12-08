# Cray Salon — regulatory position

**Written for: Jyotiranjan (Crayora), and whoever you hand this to for legal or CA review.**

This is an engineering assessment of what the system does against what the law requires. It is
not legal advice, and two things in it need a professional's signature rather than mine: the
**retention periods** under tax and company law, and the **contracts** between Crayora, each
salon, and our sub-processors. Everything else is mechanical, and where it is mechanical it is
either built and tested, or listed below as a gap with the milestone that closes it.

Last reviewed: **28 September 2026**, against the DPDP Rules as notified on 14 November 2025.

---

## 1. Who is who — this decides everything else

| Party | Role under DPDP | Why |
|---|---|---|
| **The salon** | **Data Fiduciary** | It decides the purpose: it runs the salon, holds the customer relationship, sends the reminders, keeps the money |
| **Crayora** | **Data Processor** | It processes on the salon's instructions. It sells software; it does not decide why a customer's number is held |
| **The customer** | Data Principal | |
| Supabase, Cloudflare R2, Razorpay, **2Factor** (every OTP, since 0122), Message Central (salons' own WhatsApp/SMS, when on), Sentry, Google (FCM), Cloudflare (hosting, files, and Crayora's own mail from `hello@craysalon.app`; Gmail SMTP 0124 - 8 Dec 2026, removed) | Sub-processors | Engaged by Crayora, used on the salon's behalf |

This is already stated in `RULES.md` 11.7 and the app is built around it: the grievance contact a
customer sees must be **the salon's**, not only Crayora's.

**The consequence people get wrong:** the penalties under the Act (up to ₹250 crore for a security
failure) land on the **Data Fiduciary** — the salon. Crayora's exposure is contractual and
reputational, and its obligation is to give every salon a product that lets them comply. That is
the standard this document measures against.

---

## 2. The clock

The DPDP Rules, 2025 were notified on **14 November 2025** with phased commencement. The
substantive operating obligations — notice, consent, data-principal rights, breach reporting,
security safeguards — become enforceable at the end of the **18-month** window, i.e. around
**13 May 2027**. Some provisions (the Board's constitution, definitions) took effect immediately.

We are therefore inside the runway, not past a deadline — but the runway ends before this product
will have any meaningful number of salons on it, so nothing below should be treated as "later".

---

## 3. DPDP Act 2023 + Rules 2025 — obligation by obligation

Legend: **Built** = implemented and covered by a CI gate · **Partial** = mechanism exists, surface
missing · **Gap** = not built · **Decision** = needs a business/legal answer, not code.

### 3.1 Notice and consent (ss. 5, 6)

| Requirement | Status | Where |
|---|---|---|
| Consent is free, specific, informed, unambiguous, by clear affirmative action | **Built** | Marketing consent is opt-in and starts **unticked**; `join_flow_test`, `bind_flow_test` assert defaults at binding |
| Consent limited to the purpose stated | **Built** | Purposes are separate rows: `service_communication`, `promotional`, `whatsapp`, `photos` |
| **Itemised notice before/with the consent request** — what data, what purpose, how to withdraw, how to complain to the Board | **Gap** | The app shows a one-line service note and two tick-boxes. There is no itemised notice. **This is the single largest compliance gap in the product.** Closing it: §7 item 1 |
| Notice available in English or any Eighth Schedule language, at the principal's option | **Built** | `en` / `hi` / `hi_Latn` from day one; Hindi is Eighth Schedule. The notice text (once written) must ship in all three |
| **Withdrawal as easy as giving** (s.6(4)) | **Built (server)** / **Gap (screen)** | `public.set_consent` + `public.my_consents` (migration 0051), gated by `privacy/data_rights_test.sql`. The customer-facing screen is §7 item 2 |
| Consent ledger, not a boolean — history survives | **Built** | Append-only `consents`; withdrawal is a new row; the gate asserts the original row is still readable afterwards |
| Processing stops within a reasonable time of withdrawal | **Partial** | The state flips immediately; the messaging ladder that must read it arrives at M8 and will read `my_consents` |

A note on `service_communication`: it is granted at binding without a separate tick, on the basis
that booking confirmations and payment receipts **are the service the customer asked for**
(s.7(a) — voluntarily provided for that purpose). Marketing is never treated this way. If counsel
disagrees, the fix is small: add it as a fourth tick at binding.

### 3.2 Rights of the Data Principal (ss. 11–14)

| Right | Status | Where |
|---|---|---|
| **Access** — a copy of their data | **Built** | `request_data_right('access')` raises a tracked request with a 30-day due date; the console produces the copy by request id (`access_request_export`, 0091) and closes it with how it reached the person, which the customer sees. Gated in `data_rights_test` |
| **Notice before consent** | **Built** | 27 Oct 2026: the join notice is one card that must be opened and scrolled to its end before "I have read the notice and agree to the Terms of Service" can be ticked; no OTP is sent until it is. Nothing is pre-ticked; marketing stays a separate opt-in |
| **Correction** | **Built** (0118) | Me -> Edit profile: the customer changes their own name and language (`update_my_profile`); anything else - above all a new phone number - is `request_data_right('correction')`, on the same 30-day clock. A new number is then a **transfer** by a Crayora super-admin once the salon confirms who is asking: the binding never moves from the app (RULES 4). Gate: `privacy/profile_test.sql` |
| **Erasure** | **Built** | `app_admin.anonymise_customer` (0051): name, number, birthday and the login link go; the salted hash and every financial row stay. Gated |
| **Grievance redressal** | **Built (channel)** / **Decision (who answers)** | `request_data_right('grievance')`. The salon must name a contact — see §6 |
| **Nomination** (s.14) | **Built** (0112) | Your data -> Someone to act for you. See §7 item 5. Gate: `nominee_test.sql` |
| Requests are answered, and a refusal is explained | **Built** | Every request carries `status` + `outcome`; erasure writes its outcome sentence automatically |

### 3.3 Children (s. 9)

| Requirement | Status | Notes |
|---|---|---|
| No account for under-18s without verifiable parental consent | **Built, 14 Oct 2026 (0110)** | The join screen asks "18 or older / under 18", nothing pre-selected. Under 18 needs a parent or guardian, present, to give their name and confirm; `otp-verify` refuses without it and `record_age_declaration` records it on the customer. Erasure clears the guardian's name. **Decided 14 Oct 2026:** the declaration by the parent or guardian present in the salon is the mechanism; DigiLocker or other identity verification of the guardian is not required |
| A child is never sent marketing | **Built, 14 Oct 2026 (0110)** | The join screen does not offer the box; Your data locks it; a trigger on `consents` refuses promotional or WhatsApp consent for a minor from any path (asserted in `age_test.sql`) |
| No tracking or targeted advertising directed at children | **Built (by absence)** | There is no behavioural tracking or ad targeting anywhere in the product |
| **A child's details kept as a note on an adult's record** | **Flag** | This is still a child's personal data, processed by the salon. A stylist writing "Aarav, 6, short back and sides" is processing under s.9. See §7 item 6 |

### 3.4 Security safeguards (s. 8(5), Rules)

| Safeguard | Status | Evidence |
|---|---|---|
| Access control | **Built** | Row-level security, enabled **and forced**, on every tenant table; the customer-scope and write-scope gates prove one customer cannot read or write another's data, and that a stylist cannot promote themselves |
| Encryption at rest / in transit | **Built** | Supabase (AES-256 at rest, TLS in transit); credentials in Vault; phone numbers stored as a **peppered HMAC** with the pepper outside the table |
| Secrets never readable back | **Built** | Exactly **one** function in the schema reads a decrypted credential; asserted by gate, with the pepper reader named alongside it |
| Logging and monitoring | **Partial** | `audit_log` covers every admin action; Sentry covers crashes with PII scrubbed (`sendDefaultPii = false` plus explicit scrubbers). **No access logging of ordinary reads** — see CERT-In in §4 |
| Data backup | **Assumed** | Supabase's automated backups. Retention and restore have never been tested. §7 item 8 |
| Breach detection and response | **Gap** | §7 item 3 |

### 3.5 Breach notification (s. 8(6), Rules 2025)

**Nothing exists for this today.** The obligation on becoming aware of a personal data breach:

1. notify **each affected Data Principal** without delay, in plain language: what happened, what
   data, what they can do, and whom to contact;
2. notify the **Data Protection Board** without delay, and a fuller report within **72 hours** —
   facts, circumstances, mitigation taken, and findings about who caused it.

Separately, CERT-In's 6-hour rule (§4) may apply to the same incident, on a much shorter clock.

This is **the most serious gap in the list**, because it is the one where being unprepared turns a
contained incident into a regulatory failure. §7 item 3.

### 3.6 Processors and contracts (s. 8(2))

| Requirement | Status |
|---|---|
| A Fiduciary may engage a Processor **only under a valid contract** | **Decision** — each salon needs a signed agreement appointing Crayora as Processor. There is no template in this repo |
| Crayora's own sub-processors must be under equivalent terms, with a published list | **Decision** — §6 |

### 3.7 Cross-border (s. 16)

| Where data lives | Status |
|---|---|
| **Database, auth, Edge Functions** — Supabase, `ap-south-1` (Mumbai) | **In India** ✓ |
| **Payments** — Razorpay | India ✓ |
| **OTP** — 2Factor | India ✓ |
| **SMS/WhatsApp reminders** — Message Central (off while the paid fallback is off) | India ✓ |
| **Files (QR packs, later logos/photos/invoices)** — Cloudflare R2, region `auto` | **Flag** — `auto` means Cloudflare chooses; the objects may sit outside India. Fixable at bucket creation with a location hint. §7 item 7 |
| **Crash reports** — Sentry | **Flag** — likely US/EU. PII is scrubbed, so the exposure is low, but it is a transfer and should be named in the notice and the sub-processor list |
| **Push** — Firebase Cloud Messaging | Global. Tokens only |

s.16 permits transfer except to countries the government restricts (none notified as of this
review). The work is disclosure and contracts, not blocking.

### 3.8 Significant Data Fiduciary

Unlikely to apply — SDF status is by government notification based on volume and sensitivity. If
any single salon or Crayora is ever notified, the extra obligations are a DPIA, an annual audit, an
India-resident Data Protection Officer and algorithmic due diligence. Worth re-checking yearly, not
now.

---

## 4. Other law that applies to this product

### CERT-In Directions, 2022 — **in force, and the shortest clock in this document**

| Requirement | Status |
|---|---|
| Report listed cyber incidents to CERT-In within **6 hours** of becoming aware | **Gap** — no process, no named person. §7 item 3 |
| Enable ICT logs, retain **180 days**, **within Indian jurisdiction** | **Built** (0099, 13 Oct 2026) — `ict-logs.yml` copies API, auth, PostgREST and Edge Function logs hourly (database and pooler logs: security-relevant lines only) into `ops.ict_logs` in `ap-south-1`, and deletes rows past 180 days. The scheduler's own successful heartbeat (the every-minute calls to `dispatch-notifications` and `platform-mailer` and their service-only RPCs, and the Edge runtime's boot/shutdown lines) is **counted per hour, not copied** (6 Dec 2026): it was 97% of the rows and would have needed ~1.7 GB for 180 days against a 500 MB database. A failed heartbeat call is still copied in full. A failed run goes red; a gap of more than 23 hours is lost, so watch the job. **Still outside India: Sentry's crash copy** |
| Clocks synchronised to NIC/NPL NTP | **Assumed** (managed infrastructure) |

### RBI — why this wallet is not a PPI requiring authorisation

The wallet is a **closed-system** instrument: credit is issued by a salon, redeemable **only at
that salon**, with **no cash-out and no refund to bank**. Those properties are enforced in the
schema and gated — a transfer between salons moves the binding and explicitly **not** the money.
Keep it that way: making credit spendable at another salon, or refundable to a bank account, would
turn it into a semi-closed PPI and require RBI authorisation. `RULES.md` §2 already lists both as
capabilities that deliberately do not exist.

### Payment aggregator rules

Customer money settles into **the salon's own Razorpay account**. Crayora never holds funds, so it
is not acting as a payment aggregator. This is enforced in code: there is no platform Razorpay
account to fall back on, and a salon without its own keys simply cannot take top-ups.

### Consumer Protection Act 2019 + the CCPA dark-pattern guidelines (2023)

| Pattern | Our position |
|---|---|
| Basket sneaking | **Add-ons are never pre-selected** — a rule, and a test |
| Drip pricing | The quote states the bonus, its expiry and that top-ups are non-refundable **before** payment |
| Subscription trap | No consumer subscription exists |
| Forced action | Marketing consent is not required to use the app |
| Confirm-shaming | No such copy; the app says "Not now", not "No, I don't want offers" |
| Pre-ticking | Nothing is ticked for the person. The join screen's WhatsApp box used to tick "offers" when ticked; since 14 Oct 2026 it needs "offers" first and never ticks it (and is not shown while WhatsApp is off). The age question has no default |
| Drip / hidden fees | Menu prices are GST-inclusive (0094 extracts the tax), and the app adds no booking or convenience fee; Razorpay's fee is the salon's. Stated in the Terms |
| False urgency | None: no countdowns, "only N left" or limited-time copy (audited 14 Oct 2026) |
| Fake reviews / disguised ads | The product shows no reviews, ratings or testimonials, and no advertising |
| Interface interference | Withdrawing consent is one tap, as easy as giving it (s.6(4)); the cancel-a-booking sheet shows Keep and Cancel at equal size, Keep filled |

### TRAI / TCCCPA and the Telecommunications Act, 2023

OTPs go out under Message Central's own DLT-registered header, so no DLT registration is needed by
us. **Promotional** SMS is different: unsolicited commercial communication is regulated, and
consent has to be demonstrable and scrubbed against preferences. We hold per-purpose consent with
timestamps, which is the evidence side. **Decision:** confirm with Message Central who is the
registered Principal Entity for promotional traffic and whether their scrubbing covers us. Until
that is answered, prefer push and WhatsApp (which carry their own opt-in rules and we honour them).

### GST, Companies Act, books of account

Invoices, payments and ledgers are retained in anonymised form for the statutory period rather than
deleted. **The exact period needs a CA's answer** — it is already flagged in `ARCHITECTURE.md` §13.

### Google Play

The privacy policy is published (`/privacy`, `/privacy-hi`), with `/terms`, `/refunds`, `/cookies`,
`/about` and `/delete-account` beside it (14 Oct 2026). The Data Safety declaration is still to be
filled in the Play Console, from the SDK table below.

### Third-party SDKs in the app (audited 14 Oct 2026)

| Package | What it touches | Goes to |
|---|---|---|
| `supabase_flutter` | Sign-in session; every read and write the app makes | Supabase, Mumbai |
| `firebase_core`, `firebase_messaging` | The device's push token; notification payloads | Google (outside India) |
| `sentry_flutter` | Crash reports: device and error detail. `sendDefaultPii = false`, and `beforeSend` scrubs phone numbers, codes and keys | Sentry (outside India) |
| `razorpay_flutter` | The payment sheet; card / UPI details are entered into Razorpay, never seen by the app | Razorpay, India |
| `google_fonts` | Downloads typefaces; Google sees the device's IP address | Google (outside India) |
| `mobile_scanner` | The camera, only while the person scans a QR; decoding is on the device and nothing is kept | Nowhere |
| `shared_preferences`, `drift`, `app_links`, `url_launcher`, `go_router`, `flutter_riverpod`, `intl` | Local only | Nowhere |

No analytics, advertising or attribution SDK is in the app. Android backup and device-to-device
transfer are off (`allowBackup="false"`, data-extraction rules), so the session and the offline cache
do not leave the phone. The join site sets no cookies and loads no third-party script.

### Data collected, against need (audited 14 Oct 2026)

`customers.birthday` is collected since 15 Oct 2026 for the birthday offer (0113): **day and month
only** (stored in the year 2000; the year is never asked), optional, added and removed by the customer
alone, never for an under-18 (a trigger clears it for a minor whatever path writes it), and in the
privacy policy. `anniversary` is still collected by nothing.

**Column grants (0113).** `authenticated` held UPDATE and INSERT on every column of `customers`, and
row policies never limit columns - a customer could rewrite their own loyalty points, status, identity
columns or `is_minor`, and staff could flip a child to an adult. The grant is now UPDATE on `name` and
`language` only; every other write is a server function. Asserted in `birthday_test.sql`.

---

## 4A. The salon website (0123, 5 Dec 2026)

The website at `craysalon.app` collects the **owner's** name, email and mobile,
the salon's address and GSTIN, and a privacy contact. For this data **Crayora is the Data
Fiduciary** (it is Crayora's customer relationship), not the salon. What is built:

- The mobile is verified by OTP before anything is stored; the application is then reachable only
  with a token whose hash is stored.
- The form links the subscription and **data-processing terms** (`/salon-terms`, version
  `2026-12-05`, now `2026-12-06`) and records acceptance of each separately, with the version, before payment. The
  DPA states the salon is Fiduciary for its customers and Crayora is Processor, lists the
  sub-processors and the 6-hour CERT-In clock.
- `robots.txt` keeps `/start` out of search; the page sets a strict CSP; no analytics or cookies.

Gaps: the website has no privacy notice of its own for owner data (it links the join site's
customer policy), and abandoned draft applications are not yet purged on a schedule. **Both closed
7 Dec 2026 (0137), below.**

**0124 (6 Dec 2026).** The website now also stores the owner's **city** at sign-up and keeps their
application as an account. What changed for data protection:

- **Reminder emails** about an unfinished application are limited to three, only after the owner
  has chosen a plan, and each carries a one-click unsubscribe (`/unsubscribe`, plus a
  `List-Unsubscribe` header). Unsubscribing also cancels anything already queued. Withdrawal is as
  easy as the original act (RULES 11.6). Operational mail - application received, a note from
  Crayora, live - is not marketing and has no unsubscribe.
- **Owner Razorpay keys** entered on the website go straight to Vault; the page and every
  response see only the key id, the last four characters and the mode. Nothing logs them. Locked
  at go-live (RULES 8.12a).
- **Sub-processor:** Google (Gmail SMTP, from `crayoratech@gmail.com`) carried the owner's
  name, email, phone and salon name in Crayora's own emails. Listed as a sub-processor in the
  data-processing terms from version `2026-12-06`. *Removed 8 Dec 2026: Cloudflare Email Sending
  only (below).*
- Emails to Crayora contain the owner's phone (to call the lead); they go only to active operators.
- Login tokens expire after 30 days idle; logging in elsewhere logs the old browser out.

Gap unchanged: abandoned applications are still not purged on a schedule. *(Closed 7 Dec 2026, 0137.)*

**0131-0136 (7 Dec 2026): client records, documents by email, the owner's reach-out.** New
personal data, and how each piece is held:

- **Customer email** (`customers.email`, optional). Purpose: to email the customer's own receipts and
  invoices, in the salon's name. Given by the customer in the app (Edit profile, `set_my_email`), or
  typed by the owner or a manager at the counter when the customer asks (`set_customer_email`; the
  panel says "Only add an email the customer gave you"). Removed by emptying it, and **erased with
  the customer's identity**, together with any email still queued to it (asserted in the
  client-records gate). Used for nothing else - no marketing goes by email.
- **Customer notes and follow-ups** (`customer_notes`): what the salon records about a customer to
  serve them. Tenant-scoped, owner/manager only, erased with the identity (same assertion). The
  salon is the Fiduciary for these as for the rest of its customer data.
- **WhatsApp from the owner**: click-to-chat on the owner's own phone, one customer at a time, and
  only within the customer's current consent - an offer needs promotional consent, decided by the
  catalogue, not by the caller (RULES 11.6d, 0134; negative control). We record that a message was
  opened, never its delivery or reading. Nothing is billed and nothing is sent in bulk.
- **The salon's bank account** (business data; for a proprietor it is also personal): encrypted,
  shown as the last four digits; the full number only to a super admin, with a recorded reason. The
  Re 1 check goes through **RazorpayX**, which therefore receives the account number, IFSC and
  holder name. *Listed as a sub-processor in the data-processing terms from version `2026-12-07`.*
- **Tax IDs** (GSTIN, PAN, TAN, Udyam), only from a registered business, format-checked, and
  printed on the documents the law requires them on.
- **Cloudflare Email Sending** now carries Crayora's own mail (from `hello@craysalon.app`). *Listed
  in the data-processing terms from version `2026-12-07`, and in both privacy notices.* **8 Dec
  2026:** the Gmail fallback is gone from the code, the salon terms (`2026-12-08`) and both privacy
  notices; replies and every public contact address are `hello@craysalon.app`, forwarded by Email
  Routing.

**0137 (7 Dec 2026): the consent and policy audit.** Every policy, terms page and tick-box was
checked against the system as it now runs - the owner wizard, the website, the customer app.

- **The owner's own notice** (`craysalon.app/privacy`, `/privacy-hi`; RULES 11.7c). Crayora is the
  Fiduciary for the applicant's details: what is collected (number, name, email, city, salon details,
  tax IDs, privacy contact, bank account, Razorpay keys, payments), why, the emails, the website (no
  analytics or cookies; login in browser storage; 180-day logs), seven sub-processors, retention, the
  rights and how to use them, breach, age, the Board. Linked at `/login` (which used to say "by
  continuing you agree to be contacted" - consent by continuing, now a notice), beside the wizard's
  two agreement boxes, on the account page and in every footer.
- **Erasure and retention of applications** (RULES 11.9b). `public.signup_delete` lets the owner
  delete an unpaid application from `/account` at once; `app.purge_abandoned_applications`, daily as
  `cray-retention`, erases one idle for 90 days and clears OTP challenges older than a day. One
  `app.application_erase` takes the row, its Vault key, its bank account (whose FK is `SET NULL`
  and whose CHECK would otherwise have made the delete fail), its emails and its codes. Paid or
  provisioned: never. Gate `privacy/application_retention_test.sql` (18) with two negative controls.
- **Salon terms `2026-12-07`**: RazorpayX and Cloudflare Email added as sub-processors, Gmail as
  fallback only; s.7 adds the salon's duty for its own WhatsApp messages, for customer emails, and
  for notes (nothing about health or children). The wizard records the new version.
- **The customer policy was out of date** (RULES 11.7b broken twice): it named Message Central as the
  login-code sender (2Factor since 0122) and said nothing of the optional receipt email, the
  salon's notes or the owner's WhatsApp (0131-0136). Fixed in English and Hindi, effective
  7 Dec 2026; the app's notice now lists the email among the optional items, in all three languages.
- **Checked and found in place**: the wizard's two required agreements (terms, data processing), each
  recorded with the version and re-checked by the server before payment (`signup_missing`); the
  privacy-contact step; the app's itemised notice that must be read to the end, the agreement to it
  and the Terms of Service, the age question with nothing pre-selected, the guardian confirmation,
  offers unticked, WhatsApp only after offers; Your data; the unsubscribe link.
- **Still open**: the RULES 11.9b schedule must be applied to the hosted project
  (`node scripts/db/run.mjs file scripts/db/schedule.sql`) - until then the owner's own delete works
  and the 90-day purge does not run.

**0138 (8 Dec 2026): yearly billing and coupons - dark-pattern check.** Monthly is pre-selected on
the home page, in the wizard and in the console; yearly is shown with its full 12-month price and
the rupee saving, never only a per-month figure. The payment step shows the list price, the yearly
discount, the code's discount and the total before Razorpay opens. A free trial says plainly that
it takes Re 1 now and that the plan price is due when it ends; the salon terms (`2026-12-08.2`, s.3)
say the same, and that a started year is not refunded once live (the full first payment is refunded
if we cannot set the salon live). A coupon limited to one mobile stores only its hash and last four
digits. No new personal data, processor or purpose.

## 5. What changed today

Built and gated this session (migrations 0051–0052, `privacy/data_rights_test.sql`, 22 assertions):

- **Consent withdrawal by the customer themselves**, appended to the ledger, with the original
  consent still readable afterwards.
- **A salon cannot tick a consent box for a customer** — asserted; consent someone else gave is
  not consent.
- **Access, erasure and grievance requests**, raised against the salon with a 30-day due date and
  an outcome that must be filled in.
- **Erasure as anonymisation**: name, number, birthday and login link removed; the salted hash and
  every financial row retained, so the books survive and one-phone-one-salon stays enforceable.
- A bug the gate caught immediately: "latest consent wins" tied when two changes landed in the same
  transaction, and the tie resolved **in favour of still-consented** — the worst available answer.
  Fixed with a monotonic tiebreak (0052).

---

## 6. Decisions taken, 28 September 2026

These were open questions. They are answered now, and the answers are binding on the code — where
one has a mechanism, the mechanism is named.

| # | Question | Decision | Where it lives |
|---|---|---|---|
| 1 | Who is the grievance contact per salon? | **The salon answers; Crayora escalates.** A named person plus at least one reachable channel, captured before activation | `salons.grievance_name/email/phone`, `app_admin.set_grievance_contact` (0053); `activate_salon` **refuses** without one; published pre-login by `resolve_join_code` (0055); console page at `/salon/[id]/privacy` |
| 2 | Crayora's own contact, and a DPO? | **A named person, no DPO title.** We are not a Significant Data Fiduciary and inventing the title would claim a status we do not hold | Privacy policy, contact block |
| 3 | A published privacy policy | **Written**: `join/public/privacy.html`, served at `join.craysalon.app/privacy` | Linked from `/`, `/s/<code>`, the in-app notice and the Play listing. **Rewritten and filled 12 Oct 2026**; Hindi copy at `/privacy-hi` (12 Oct 2026); open: confirm Crayora's contact, and a lawyer's read — see `join/README.md` |
| 4 | Retention of financial records | **8 years** from the end of the financial year, **to be confirmed with a CA**. Applied as the stated period now, so the promise and the behaviour match | Privacy policy. The offboarding purge (0089) removes personal data and keeps these records, anonymised. Deleting them when the period ends is not built - no record is old enough yet |
| 5 | Contracts | **Data-processing terms inside the salon agreement**, plus a published sub-processor list | Sub-processor table is in the privacy policy; the salon agreement is a lawyer's document |
| 6 | Message Central's DLT position for promotional SMS | **No promotional SMS until Message Central confirms in writing** that its registration covers salon marketing content. Transactional/service SMS and the OTP are unaffected — those go under Message Central's own registration | New entry in `RULES.md` §2: promotional SMS is a capability that deliberately does not exist yet |
| 7 | Sentry region, and file location | **Pin files to India/Asia-Pacific, keep Sentry where it is, and disclose both.** Crash reports are technical, not customer records; moving them would buy little and cost a working error pipeline | Privacy policy names both, and says plainly which two sub-processors are outside India. R2 bucket location is a deployment instruction, still open (work queue #7) |

**What decision 6 means in practice:** we can send an OTP and a booking confirmation today. We
cannot send "20% off this Friday" by SMS until that confirmation exists. Push notification and
WhatsApp are unaffected — and push is the preferred channel anyway (RULES 12).

---

## 7. The work queue, in priority order

| # | Item | Why it ranks here | Milestone |
|---|---|---|---|
| 1 | ~~**Itemised consent notice** in the join flow~~ | **Done.** `ConsentNotice`, shown above the number field on U4 and again on "Your data", in `en`/`hi`/`hi_Latn`. Carries the salon's own privacy contact | Done |
| 2 | ~~**"Your data" screen**~~ | **Done.** `/your-data`, one tap from the customer's home. 13 widget tests assert the entitlements, including that a failed read is never shown as "consent off" | Done |
| 3 | **Breach runbook** | **Written** (`RUNBOOK-BREACH.md`): three clocks, containment by what leaked, who says what to whom, named owner. **Rehearsed 15 Oct 2026** (tabletop, real read-only queries; `docs/drills/2026-10-15-breach-tabletop.md`). It found a step needing raw SQL (fixed, 0115) and no notice drafts (fixed). **Open:** the contacts and the Board's channel, the owner's to fill | Contacts owed |
| 4 | ~~**Grievance contact per salon**~~ | **Done** (0053/0055 + console). The *app* half — showing it — is part of item 1 | Done |
| 5 | ~~Nomination (s.14)~~ | **Done (0112).** Your data -> Someone to act for you: the customer names, changes or removes a nominee; the salon can read it; it is in the copy of their data and erased with their identity. Gate: `nominee_test.sql` + control | Done |
| 6 | ~~Children's-details rule~~ | **Done.** No date of birth is ever asked (only 18+ / under 18, 0110); photos consent is refused for a minor from every path (0112). Free-text notes now exist (salon panel, 0131): the panel tells the owner beside the box to write nothing about health or children, and the salon terms (`2026-12-07`, s.7) make that the salon's duty. Not enforceable by code; the §3.3 flag stands | Done |
| 7 | ~~R2 bucket pinned to India/APAC at creation~~ | **Done.** Both buckets (`craysalon-assets`, `craysalon-brand`) report location APAC (checked 14 Oct 2026) | Done |
| 7b | Fill the privacy policy's placeholders, and have a lawyer read it | A published policy naming nobody is evidence the obligation was noticed and skipped | Before first real salon |
| 7c | ~~Hindi translation of the policy~~ | **Done** - and of every public page (14 Oct 2026). Hinglish readers get the English pages, as the app decides | Done |
| 8 | Test a backup restore | An untested backup is a belief, not a safeguard. **Built** (M12): `restore-drill.yml` restores into an empty stack, re-seeds the pepper, verifies and runs every gate. **Ran green 13 Oct 2026** | Done |
| 9 | Play Data Safety declaration + privacy policy URL | Blocks release | M13 |
| 10 | Access-log retention aligned to 180 days in India | CERT-In. **Built** (0099): hourly copy into `ops.ict_logs`, Mumbai, 180 days | Before first real salon |

---

## 8. What is genuinely strong already

Worth saying plainly, because most of this was built before the compliance question was asked:

- **Data minimisation**: the pre-auth surface is two functions; a salon code resolves to a name and
  a palette and nothing else; the customer list refuses partial phone-number search.
- **Purpose limitation**, enforced by database policy rather than by intention: a customer reads
  only their own rows; the catalogue is writable only by an owner or manager; visits and ledger
  rows are written only by server functions.
- **Phone numbers as peppered hashes**, with erasure designed around keeping the hash so exclusivity
  survives anonymisation.
- **Consent as an append-only ledger** from the first migration that touched it.
- **An audit trail that cannot be skipped**: every admin action writes `audit_log` in the same
  transaction as the change, asserted by a gate with a deliberate saboteur.

The gaps above are real, but they are gaps in *surfacing* obligations — notice, screens, runbooks —
rather than in the architecture that would be expensive to change.
