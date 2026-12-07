# Feature test results — every feature, click by click (7 Dec 2026)

Plan: `2026-12-07-feature-test-plan.md`. Six anomalies found, all six fixed and re-tested in the
same pass. Nothing below was left in the hosted database: every server journey ran inside a
transaction that was rolled back.

## Results by channel

| Channel | What ran | Result |
|---|---|---|
| **A. Server journeys** | `supabase/tests/e2e/journey_test.sql`: A1–A13 as the real roles, against the hosted functions. One dummy salon (Studio Nine), a second (Studio Ten) for activation and transfer, owner, manager, stylist, three customers, an operator, and a website applicant (Kavya Studio) | **233 / 233** after 0129. Before it: AN-1 and AN-6 failed |
| **B. App clicks** | `app/test/click_crawl_test.dart`: every tappable control on every screen, one fresh app per tap, then Back | customer 111 taps on 13 screens, owner 107 taps on 16, stylist 70 taps on 16: **0 problems**. Before the fixes: AN-2 crashed, AN-3 offered failing controls |
| **C. Website clicks** | Playwright, phone and desktop: landing, login, the nine-step application, account, salon panel, other pages, against a stateful fake backend | **99 / 99**. Before: 98 / 99 (AN-4); headers checked at 320, 360, 390 and 1280 px (AN-5) |
| **D. Console** | every console action's `app_admin` function in A1, A11–A13; `tsc`, vitest, build | tsc clean, **18 / 18** unit tests, build complete |
| **E. Live smoke** | deployed site, join site, console, Edge Functions, harmless requests only | site pages 200, unknown page 404, join `/s/<code>` 200, console 302 to Cloudflare Access, every Edge Function refuses malformed or unauthenticated input |
| **F. Regression** | all 41 DB test files, negative controls, plpgsql / orphan / call checks, Flutter suite, lint gates, l10n, secret scan | all green: DB 41 files, **negative controls all red when they should be** (new: journey canary), 219 plpgsql bodies, 280 / 280 functions reachable, 146 calls, Flutter **320** passed (2 skipped, as before), gates, l10n (752 keys × 3), secret scan clean |

## Anomalies and fixes

| ID | Where | What happened | Fix | Proven by |
|---|---|---|---|---|
| **AN-1** | DB: `app_admin.activate_salon` | A salon could be switched on with no published branding, no service and no stylist: customers could join a salon with nothing to book | 0129: `app.salon_setup_gaps` names what is missing; normal activation refuses with "still to do: branding, menu, team"; **Activate anyway** still can, with a reason, and lists them as skipped. Console marks those three steps required and words the skipped list. RULES §6.4 and ARCHITECTURE updated | journey A11b, `billing_test` (42), `activate_anyway_test` (6) |
| **AN-2** | App: staff hours, Save | Opened directly (link or restored route), Save crashed with "nothing to pop" | Goes back if it can, otherwise to the team | crawler, owner and stylist |
| **AN-3** | App: stylist role | A stylist could reach the dashboard, banners, billing and logins by route, and the hours editor, logins switch and banners "Add" were offered to roles the database refuses | Router sends a stylist from `/dashboard`, `/more/banners`, `/more/billing` to the day, and anyone but the owner from `/staff/logins`; hours are read-only (no switch, time or Save) unless owner or manager; logins Add and switch owner-only; banners Add owner or manager | new test "stylist: owner-only screens are not reachable, and hours are read-only"; `banners_test` |
| **AN-4** | Website: application, owner email | After an error on the email field, typing a misspelt domain showed no "Did you mean…" — the error had replaced the hint, and clearing the error removed both | The hint is always rendered, hidden while an error shows, and comes back when the error clears | website click test 99 / 99 |
| **AN-5** | Website: login, application, panel headers | On a phone the full help address squeezed the brand to "Cray Sa…" | On phones the link reads "Help" (same mailto, full address in its label); desktop unchanged | header check at 320 / 360 / 390 / 1280 px: no cut, no horizontal scroll |
| **AN-6** | DB: `app_admin.set_whatsapp_template` | Could never save a template: the name pattern `{1,512}` is past PostgreSQL's 255-repetition limit, so every call raised "invalid repetition count(s)" | 0129: `^[a-z0-9_]+$` plus a length check | journey A11b |

0129 is applied to the hosted database (`scripts/db-push.sh`).

## Observations (not defects)

- The app's dashboard in the click test shows its error state, because the fake backend serves no
  dashboard numbers; the dashboard's numbers are checked server-side in A10.
- Wallet credit, bonus and receipts (A8), the referral release after a paid first visit (A9) and
  erasure keeping the books (A11) behaved as RULES require; the journey canary (a bonus quietly
  never paid) turns the journey red.

## Needs a person (cannot be automated here)

1. A real SMS code arrives and signs in: customer, staff, owner, panel, website.
2. A real Razorpay payment in test mode: the website's first month, and a customer top-up.
3. Console click-through as an operator with MFA: provision, branding publish, catalogue,
   credentials, QR pack download, billing and activation (including the new refusal and
   Activate anyway), logins, support mode, binding, leads, metrics, audit.
4. A push notification arrives on a phone and is acknowledged.
5. At release: publish `assetlinks.json` with the release signing key's fingerprint so app links
   open the app.
