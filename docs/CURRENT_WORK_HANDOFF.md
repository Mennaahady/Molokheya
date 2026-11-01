# Current work handoff: 31 October 2026

Current release evidence and rollout holds are in [MOBILE_RELEASE_STATUS.md](MOBILE_RELEASE_STATUS.md). That status supersedes historical local-only, build-pending and dependency findings below. The authoritative integration checkout is recorded there; preserve the older preview and original checkout.

## Mobile release integration update

The current release branch is `codex/mobile-launch-build`, based on build 24. It integrates the session's native app, localization, pricing and server-verified billing work. Android emulator functional testing is valid evidence for those flows; physical-device results must not be invented. The existing landing page is already prepared. No web app is being launched.

The six moderate dependency findings described in the historical audit below have been addressed. Billing-service, price-sync and QA now use a scoped `rimraf -> glob@14.0.3` override. The Firebase/store libraries and their public interfaces are unchanged. Node 22 satisfies the helper's supported engine range. All three installs report **zero audit vulnerabilities**. Three Windows compatibility tests exercise actual async glob cleanup, sync cleanup, literal filenames and retained files for all three consumers. After the dependency update, **31 billing tests and 11 price-collector tests pass**. Logs: `release-dependency-compat.log`, `release-billing-after-deps.log`, `release-collector-after-deps.log`.

The iOS unsigned GitHub Actions workflow compiles on a cloud Mac using Flutter 3.47.5 without Apple signing/account integration. Firebase public app configuration is supplied through an encrypted repository secret, never committed. A successful unsigned compilation is not an installable iPhone artifact or a completed store purchase test. Build and integration status will be recorded when the run finishes.

## Confirmed launch scope

Molokheya launches as Android and iOS mobile apps. The user confirms that the existing landing page is already built and prepared for launch. There is no web app launch in scope. Do not rebuild the landing page or add a web app as part of mobile release preparation.

The localhost Flutter browser builds referenced below are internal development/test previews only. Their screenshots and test results are supporting evidence; they do not replace native-device testing and are not a website or web app release deliverable. Remaining app-readiness findings concern the mobile apps and their shared backend, not unfinished landing-page work.

## Current launch preparation: 1 November 2026

### Current-build AOT profile follow-up

The current billing build also compiled in profile/AOT mode: **passed**, 42.0 MB, `launch-final-android-profile-build.log`. The separate QA identity and x86_64 AOT library were verified before installation. Autonom session `s_79c9a156e7` loaded the preserved login, Arabic Home, saved plan and server-verified Plus expiry; navigation to Arabic Settings worked (`qa-android-profile-startup.png`, `qa-android-profile-settings.png`). No real store transaction was exercised.

The first activity launch after booting the emulator exceeded the tool's wait limit, then rendered Home. A later cold app-process start on the already-booted emulator reached its first activity frame in **7,326 ms** (wait 7,338 ms). That frame was still a loading view, not a measurement of data-ready Home. The scoped check recorded zero new app ANRs during this profile session. Firestore's native watch stream logged `RESOURCE_EXHAUSTED / ENHANCE_YOUR_CALM / too_many_pings`; the local connection warning and startup delay are recorded, not treated as a diagnosed cause of the earlier debug ANR. Physical-device startup, first-install behavior and performance remain open gates. See `launch-profile-summary.json` in the evidence directory. The previous frame/memory benchmark remains historical evidence from the earlier build.

Both public Apple trust-root files were independently matched byte for byte to Apple's public PKI downloads. Fingerprints/provenance are documented in `billing-service/certs/README.md`. No developer account or private signing material was accessed.

### Final native-session findings

Autonom session `s_3d65cfc67d` installed the separate QA package on `emulator-5554`. The rebuilt app rendered onboarding and sign-in. Native email sign-in completed against the local emulator; the server-verified Plus status, persisted weekly plan and nutrition profile loaded. Settings displayed the expiry correctly in English, then switched to Arabic/RTL. The native waitlist check returned the correct Arabic no-new-reward result without extending access (`qa-android-billing-result-ar.png`). No store purchase/restore or notification permission was exercised. The first run timed out on an input event and showed Android's ANR dialog; the retry completed these smoke checks after the build daemon stopped. System/UI-automation timeouts and swap activity were also observed, but causation has not been established. Keep startup responsiveness open for a repeat on a stable emulator and physical device. Do not reuse the previous build's successful integration/profile runs as proof of current-build integration or performance coverage.

The accessibility service enable action was rejected by automatic approval review because it would change device-level access. No service was enabled, no workaround was attempted, and screenshot/coordinate testing continued. This is a testing limitation, not evidence of an app accessibility regression.

The final debug-only safe diagnostic edits passed focused analysis: `launch-final-targeted-analysis.log`, no issues. Diagnostics record only error class/code/stack, never receipts, authorization values or provider bodies. `git diff --check` passed. Credential and dependency directories remain ignored; no service-account contents were read.

This update supersedes the earlier billing-isolation status below. Work remains local in the build-24 managed worktree. The original build-18 checkout is untouched. Nothing was pushed, deployed, uploaded to a store, or submitted to a developer account.

The reviewed billing service is now integrated locally. Store purchases require authenticated server verification and an opaque account binding. Clients cannot grant Plus, write entitlement records, or trust legacy subscription documents. Trials, promotions and waitlist rewards are server-only, with private replay ledgers. Store notifications and periodic reconciliation are implemented but not deployed or exercised against either store. Legacy purchases require an explicit private migration approval and actual store verification. Account deletion removes private billing records and installs a short-lived hashed barrier against in-flight recreation; production TTL configuration is prepared, not activated.

Verified locally:

- Full Flutter regression: **671 passed** (`launch-final-flutter-tests.log`). Whole-app analysis clean (`launch-final-analysis.log`).
- Billing service: **31 unit/adversarial tests passed** on Node 22 (`launch-billing-final-unit.log`).
- Real local Firestore/Storage emulator rules: **13 passed** (`launch-final-rules.log`), including rejection of client-granted Plus.
- Real local billing HTTP tests: **8 passed** (`launch-final-billing-http.log`), including erasure. Earlier first-run Windows emulator cold starts timed out; warm and final runs passed. This is not a production latency benchmark.
- **2 purchase-persistence integration tests passed** (`launch-billing-persistence.log`): real local Firestore transactions with synthetic store responses verify commit-before-acknowledgement, concurrent duplicate delivery, exclusive ownership and revoked replacement replay protection. No store is contacted.
- Assistant Worker: **90 tests** and typecheck passed. Collector: **11 tests** passed. Release preflight: **4 tests** passed; Codemagic YAML parsed.
- Native Android lint: **0 errors, 8 warnings**, fresh analysis passed (`android-native-lint-fresh.log`).
- Internal browser test-harness rebuild passed (not a web app release). QA Android rebuild passed after an initial Java loopback transport failure; final package is `com.molokheya.app.qa`, version 1.0.0+24. It is not a signed release artifact.
- Browser manual check with disposable local accounts: email-verification request, completion using the local Auth emulator action, ID-token refresh, server-issued 90-day waitlist reward, and Plus status in Arabic/English passed. No real mail was delivered. Existing Plus fixture and saved data remain available.
- Restore feedback was reproduced successfully after a fresh sign-in on both the waitlist and existing Plus fixtures, in both languages. An earlier generic failure during emulator/build changes was not root-caused. Keep it as an intermittent finding; web feedback does not prove native store restoration. No actual store restore or purchase was performed.

Open release gates:

1. Complete current native smoke testing and retain evidence; physical-device performance remains unverified. Earlier emulator profile showed substantial raster work over frame budget and cannot certify smooth physical-device performance.
2. Compile and test iOS on a Mac/cloud Mac, then test an installable signed build on the owner's iPhone. The owner has an iPhone only. The prepared unsigned Codemagic workflow was not dispatched and cannot itself produce an installable iPhone release.
3. Owner-authorized coordinated backend/rules/client rollout, HTTPS BILLING_URL, store verification credentials, notifications and lifecycle tests: purchase, restore, renewal, cancellation, refund/revocation, account change, sandbox isolation and legacy migration. No Google/Apple developer-account actions are authorized.
4. Review six remaining moderate transitive dependency findings in billing/collector/QA. Firebase Admin was updated to 14.5.0; the QA gRPC high advisory was patched. Do not claim a clean audit or force incompatible dependency overrides. No critical/high advisory remained in these final audits. See `docs/BILLING_DEPENDENCY_REVIEW.md` for the limited reachability assessment and upstream references.
5. Activate and monitor the prepared price collector only with deployment authorization; bundled prices are dated observations, not continuously refreshed live prices. The local timer remains stopped.

Cooked photos and the assistant remain disabled by their current feature/configuration gates. Do not enable them as part of this release preparation. Static privacy updates describe the billing data and deletion behavior; store privacy forms remain an owner/account task.

QA preview: `http://localhost:8767/`, local demo Firebase only. `http://localhost:8766/` is the older production-config preview and was not used to mutate personal data. Evidence lives in `C:/Users/menna.adel/.codex/visualizations/2026/10/31/01a1907a-3652-7d20-901f-418b4a57f7d3/`.

## Resume here

Active implementation: `C:/Users/menna.adel/.codex/worktrees/latest-app-preview/Molokheya`, based on build 24 (`c0cb674`). The original checkout `C:/Personal/Molokheya/Molokheya` is build 18 with unrelated user changes. Do not overwrite, merge, reset or clean that older checkout. No personal chat context belongs in this repository.

Preview: `http://localhost:8766/#/home`. The old `127.0.0.1:8792` tab is obsolete. Keep the localhost origin for Google OAuth. Serve the active checkout's `app/build/web` with `python -m http.server 8766 --bind 127.0.0.1 --directory build/web` from `app/` if disconnected. Latest server session at handoff: 75593 (sessions may not survive app restarts).

## Implemented requests

- Home: Your Week moved above discovery, following For You Today. Preserve this existing change.
- Each recipe: ingredient brand comparisons, including ingredient substitutions and World Kitchens.
- 586 observed retail prices cover all 109 catalog ingredients; 140 brand names have Arabic presentation. Sources, observation timestamps and delivery samples are internal metadata.
- Brand cards: separate brand and price lines, quantities in g/ml for small amounts, unit prices, 16px separation and 18px padding. English and Arabic/RTL supported.
- View stores opens sources matching the selected brand, type and priced quantity. Store names are localized. No affiliate links or paid ordering.
- Explicit user removals: no visible dates or locations; no introductory comparison paragraph; no product-type dropdown; no ranking/recommendation/promotion/status pills; no recommendation explanation. Product types are headings. Do not restore removed UI based on old translations or old research notes.
- Password recovery: Forgot password on sign-in, email validation, localized Firebase reset request, pending-state lock, generic confirmation, network/rate-limit feedback, and social sign-in guidance. Both languages. No real reset email has been sent as part of development.
- Refresh splash: HTML startup now matches the cream shop backdrop, awning, logo and gold sign. It reads only the saved locale preference to show English or Arabic before Flutter renders. PWA background updated too.

## Source map

- `app/lib/widgets/ingredient_brand_prices.dart`
- `app/lib/data/repositories/brand_price_repository.dart`
- `app/assets/data/brand_prices.json`
- `app/lib/features/meal_detail/meal_detail_screen.dart`
- `app/lib/features/auth/forgot_password_dialog.dart`
- `app/lib/features/auth/auth_gate_screen.dart`
- `app/lib/data/services/auth_service.dart`
- `app/lib/l10n/app_en.arb`, `app_ar.arb`, generated localization Dart files
- `app/web/index.html`, `manifest.json`
- `docs/INGREDIENT_BRAND_PRICES.md`, `docs/research/2026-10-31-brand-prices/`
- `app/test/brand_price_catalog_test.dart`, `requested_bilingual_flows_test.dart`

## Price import and limits

The bundle is the offline fallback; the separate local scheduled price collector and remote refresh button are now implemented. See PRICE_REFRESH_DESIGN.md and price-sync/README.md. Rebuild the catalog from saved evidence with `python docs/research/2026-10-31-brand-prices/expand_catalog.py <absolute checkout>`. This includes the six `completion_observations.json` records and preserves Arabic label maps. Do not change dates without rechecking sources. Regular prices age out after seven days; offers need their observed countdown. Uncertain/old prices get a plain caption, never a pill. Nutrition and recipe cost estimates remain separate from retail pack observations.

Whole rabbit is priced per animal with an approximate weight range; pigeon per pair with per-piece arithmetic. No assumed exact animal weight is used to invent a per-kg price. Talabat's single numeric `aid` parameter is an allowed delivery-menu selector; other query strings and unapproved hosts are rejected. Direct shop listings do not guarantee delivery to every Cairo/Giza address.

## Verification and release state

Focused tests cover complete ingredient coverage, Arabic/English labels, unit-price arithmetic, expiry, URL rules, recovery validation/loading/success/errors and pill/dropdown-free card layout. Recovery uses a fake backend in tests and never sends mail. The tests caught a missing Material ancestor inside the sticker card; this was fixed in the actual widget.

Re-run when requested:

```powershell
flutter test --no-pub test/brand_price_catalog_test.dart test/brand_price_sync_test.dart test/requested_bilingual_flows_test.dart test/price_refresh_button_test.dart
flutter analyze --no-pub lib/widgets/ingredient_brand_prices.dart lib/data/repositories/brand_price_repository.dart lib/features/auth/forgot_password_dialog.dart lib/features/auth/auth_gate_screen.dart lib/data/services/auth_service.dart test/brand_price_catalog_test.dart test/requested_bilingual_flows_test.dart
flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run
```

All edits are saved locally in the managed worktree. No push, deploy, Firestore seed, email, purchase, native release build or store submission has been performed. Actual reset-email receipt and native device builds remain unexercised. The user asked for completion and bilingual verification, not cloud publication. The subsequent implementation request authorizes the local scheduled collector, now implemented.

## Latest follow-up

The comparison expansion now has a meal-specific PageStorageKey and maintains its child state. All comparison/source/estimate bottom sheets disable swipe-to-dismiss so downward scrolling cannot close them. English and Arabic regression checks scroll the recipe out of view and back, then drag both the list and modal header; all six bilingual flow checks passed. The existing close/back actions remain available.


## Latest implementation: price refresh

Refresh prices / تحديث الأسعار is implemented, with real remote publication fetch, validated persistent cache, rollback protection and inline updated/no-change/unavailable/failure results. It appears in the meal section and open comparison. No dummy bundle reload is presented as a source check. Production uses server-only Firestore reads; this local build uses PRICE_SYNC_URL=http://localhost:8770.

The separate price-sync/ backend, fixtures, Dockerfile, lockfile and README are complete locally. It has public rendered-source adapters, pack/brand/price validation, anomaly review, last-accepted fallback, local file or distributed Firestore overlap leases, bounded resumable passes and a six-hour local timer. Dedicated Firestore rules prohibit client writes. Cloud deployment is prepared, not performed.

First live batch: eight accepted checks, zero changed prices. Smoke check: four accepted sources, Gourmet HTTP 405, Carrefour transport failure. Failed sources retain original observation dates/prices. The full 586-row catalog was not rechecked by these limited runs.

Verification: 18 focused Flutter tests and 11 collector checks passed, targeted analysis clean, release web build. Local preview server session 75593; price service session 19282, REFRESH_INTERVAL_HOURS=6 (restart after backend edits). No cloud activation, live Firebase mutation, push, native release or real reset email. See docs/PRICE_REFRESH_DESIGN.md and price-sync/README.md for current details. The older checkout was deliberately left untouched.

## QA continuation and billing isolation, 1 November 2026

User agreed to isolate the unfinished billing refactor and preserve existing features while continuing QA. Billing source is restored to build 24 behavior. Draft, snapshots, hashes and original diff are in the task artifact directory `billing-draft-20261031`; mixed snapshots must not be reapplied wholesale. Google/Apple developer accounts remain out of scope. No deployments, store transactions, real reset emails, live seeds or production mutations occurred.

Verified: full Flutter suite 649 passed (last coverage run 41.8%); 39 focused checks after final serving/removal labels; analysis clean; assistant 89 tests/typecheck; collector 11 tests; all six price goldens reviewed. Local security suite is still 8 passed / 1 failed: forged premium entitlement is an unresolved critical paid-launch blocker. Do not skip/weaken the denial test, deploy tighter rules alone, or call the app launch-ready.

Android debug and AOT profile builds use the separate `.qa` identity. A fresh-checkout startup crash was fixed by adding `app/android/app/src/main/java/com/molokheya/app/MainActivity.java` and anchoring the stale-scaffold ignore rule to `/molokheya/`. Include this new Java source when integrating changes. Native email sign-in, browser-created plan sync and Arabic RTL were verified. Functional device integration passed; profile navigation/memory capture passed with `--no-dds`, but emulator rendering exceeded budget and physical-device performance remains unverified. Normal QA app restored and test emulator/session shut down. See `docs/QA_RELEASE_AUDIT.md` for exact metrics and native-lint result.

QA browser is `http://localhost:8767`, serving `app/build/web_qa` from `lib/main_qa.dart`; the QA browser host now defaults to localhost. Original preview at 8766 is separate. Fake local Firebase services use demo-molokheya-qa (Auth 9099, Firestore 8080, Storage 9199), never a live account. Fixture credentials and commands are documented in the audit. Collector timer remains stopped and cloud collection unactivated; refresh tests do not certify all 586 market prices as fresh.

For Android builds use `--android-project-arg=localQa=true`, not the environment spelling Windows normalizes. Verify APK package `com.molokheya.app.qa` before installation. Device tests use a verified prebuilt APK via `flutter drive --use-application-binary=...`; this avoids replacing the pre-existing personal main app. Integration sources are under `app/integration_test/`, driver under `app/test_driver/`. Store verification, native iOS execution/signing, real email delivery, physical-device matrix, permissions/reminder delivery and full release validation remain explicit gates.

## Egyptian Arabic copy review, 1 November 2026

User chose to keep the assistant's current name. `Ask Molokheya` / `اسأل ملوخية` remains unchanged; do not apply the proposed persona rename.

Reviewed app-owned Arabic localization and hardcoded UI text. Applied 241 copy updates (including five new plural patterns), plus six matching EN/AR authentication error messages and three bilingual data-load/subscription-load/account-deletion error messages. Remaining raw exception text is no longer displayed in the reviewed failure states. Egyptian prompts now use consistent verbs such as اختار، ضيف، احفظ، جرّب تاني. Counts distinguish singular/dual/few forms; ingredient, week, star and assistant quota messages no longer produce malformed singular wording. Onboarding language prompt is اختار لغتك. Assistant guide LABEL values match the localized UI. Medical qualifications, payment meaning, legal clauses, price data, thresholds, recipes and identifiers were preserved. This pass does not rewrite the recipe catalog or the marketing/legal site. Unknown sign-in provider details are replaced with localized fallback messages rather than raw English/account details.

Validation after these edits:

- Full Flutter run: 654 passed, two failed only because tests still expected the previous Arabic welcome and refresh sentences. Updated those literal expectations without removing assertions; all 23 tests in the affected assistant/refresh files plus onboarding passed on recheck. After the remaining error-message changes, a second full run passed all 656 tests. Final whole-app analysis also passed. See `arabic-final-tests.log` and `arabic-final-analysis.log`.
- Seven new checks cover Arabic plural boundaries and real sign-in failure rendering in both languages; included in the full run. EN/AR recovery, 320px sign-in at 1x/2x text, six unchanged price goldens and onboarding small/landscape/large-text checks passed.
- `flutter analyze --no-pub`: no issues. Assistant Worker: 89 tests passed, typecheck passed.
- Logs: `arabic-copy-full-tests.log`, `arabic-copy-recheck.log`, `arabic-copy-analysis.log` in task artifacts. Earlier native integration/profile evidence predates this copy pass; native flows were not rerun for wording-only edits.

Paid launch remains blocked by the previously documented entitlement-forgery issue; this copy review does not resolve it. No developer accounts, deployments, production data or real purchases were involved.

Final wording preview: QA web rebuild passed (`arabic-final-web-build.log`). Manually verified EN→AR switching, Home labels, subscription copy and RTL in the local QA browser. Screenshot: `qa-egyptian-copy.png`. User-facing preview remains http://localhost:8767/#/subscription. No recipe catalog or legal policy substance was rewritten.
