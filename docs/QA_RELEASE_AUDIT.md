# Release audit, 31 October–1 November 2026

For current build results, source integration and rollout holds, read [MOBILE_RELEASE_STATUS.md](MOBILE_RELEASE_STATUS.md). It supersedes historical local-only, build-pending and dependency findings below. Earlier failures and limitations remain as evidence, not as current passing claims.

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

Status: **not approved for paid launch**. This audit uses build 24, `c0cb674`, with local changes in `C:/Users/menna.adel/.codex/worktrees/latest-app-preview/Molokheya`. The older build 18 checkout and its unrelated user work were not changed. No deployment, store upload, production seed, real purchase, or real password-reset email was performed. Google and Apple developer accounts were not accessed or configured.

## Billing boundary and preserved features

By user agreement, the unfinished billing refactor was isolated and the original build 24 billing, trials, promo, restore and assistant entitlement behavior restored. The draft is preserved outside the checkout at `C:/Users/menna.adel/.codex/visualizations/2026/10/31/01a1907a-3652-7d20-901f-418b4a57f7d3/billing-draft-20261031/`, including source, hash manifest and pre-isolation diff. Its mixed-file snapshots contain other feature work too: do not restore them wholesale.

Kept: Home reorder; ingredient brand prices and View stores; removed pills/dropdown/intro copy; EN/AR price formatting and spacing; price refresh and cache fallback; password recovery; updated localized startup splash; reproduced QA/layout fixes. Price catalog security rules remain server-owned. The local scheduled collector remains stopped, and cloud collection was not deployed.

**Critical unresolved paid-launch blocker:** clients can create a premium entitlement record trusted by both app and assistant. The realistic denial regression remains enabled and fails because the write succeeds. Restoring compatibility did not fix this vulnerability. A coordinated, reviewed verification/migration solution remains required; deploying tighter rules alone would break legitimate grants and purchases. Promo-code access also needs separate security review.

## Automated and runtime evidence

| Layer | Actual result |
| --- | --- |
| Full Flutter regression | **649 passed**; artifact `flutter-final-suite.log` |
| Last full coverage run | **4,194 / 10,039 lines, 41.8%**; coverage is a measurement, not release certification |
| After final control-label edits | **39 focused tests passed**: bilingual recovery/price flows, shopping aggregation/cost, accessibility and six goldens |
| Analysis | Whole-app analysis passed after final control-label edits |
| Visual/accessibility | EN/AR sign-in at 320px with 1x/2x text; price comparison at 320/375/768; all six final baseline images visually reviewed; onboarding 3 scenarios and rating 3 scenarios passed |
| Assistant Worker | **89 tests passed**, TypeScript typecheck passed after billing isolation |
| Price collector | **11 tests passed** after isolation; no scheduled collection started |
| Firestore/Storage rules | **8 passed, 1 failed**, reproducing the entitlement forgery above; user-data isolation, public price restrictions and photo protections passed |
| Android debug build/runtime | Separate `com.molokheya.app.qa` APK verified before install; launcher, onboarding, email sign-in, cross-platform plan sync and Arabic RTL manually verified on `emulator-5554`, Pixel 6 / Android 14 / x86_64 |
| Android integration | **1 end-to-end scenario passed**: server round-trip of plan, shopping generation, persisted checkoff, EN→AR directionality, disposable-data cleanup and sign-out; artifact `android-integration.log` |
| Android native lint | Initial run: 2 local SDK-path escaping errors and 8 warnings. Corrected the ignored local.properties drive-colon escaping without changing SDK paths; the first recheck reused the stale pre-fix lint report and still failed. A fresh `:app:lintAnalyzeDebug --rerun :app:lintDebug` is running (artifact `android-native-lint-fresh.log`), so native lint is not recorded as passed. |
| Profile/memory | Profile build and 1 navigation/memory scenario passed with `--no-dds`; 1,178 frame timings exported; RSS 290.92, 291.82, 295.63 MiB after 0/5/10 measured cycles. Directional emulator evidence only |
| iOS static checks | Four source plists parsed; AppDelegate exists; camera/photo-library purpose strings present. No native build or simulator/device execution on this Windows host |

The integration runner prints a teardown count too; that is not a second business-flow test. Auth sign-out can produce transient permission-denied messages for listeners being disposed; rules correctly reject private reads after sign-out. No rule was relaxed to silence these messages.

## Reproduced bugs fixed

- **Android startup crash:** manifest referenced `com.molokheya.app.MainActivity`, but source was absent. Added the minimal Java FlutterActivity subclass, preserving the existing launcher component. Root ignore rule `molokheya/`, meant for an old scaffold, also hid nested Android package folders; narrowed it to `/molokheya/` so the launcher survives fresh checkouts. Rebuilt APK, verified launcher in DEX, and confirmed native sign-in and Home rendering.
- Onboarding overflowed on short, landscape and large-text screens. A scrollable constrained layout keeps language choices reachable.
- Faint sign-in divider text failed contrast. Explicit dark text passes the accessibility check.
- Rating stars and Settings gear lacked accessible names. Added localized labels; saved ratings also expose their value. Rating targets use standard touch sizing. A 320px dialog regression then caught a 48px overflow; narrower side insets and scrolling fix it.
- Serving controls now distinguish increase/decrease in both languages; shopping removal icons have a name.
- The old sign-up test selected the newly inserted Forgot password button. It now selects the localized sign-up action and scrolls it into view. Price unit formatting follows the established localized formatter boundary.

## Manual flows exercised with disposable accounts

- Browser email sign-in/sign-out, invalid recovery-email validation, pending request controls and successful local reset confirmation. No SMTP email was delivered. Google/Apple sign-in and store transactions were not exercised.
- Free plan: add Koshari to Sunday, view recipe, generate shopping list, check rice, add custom item, increase servings with recalculated quantities/cost, combined view and reload persistence.
- EN/AR switching, saved locale and updated Arabic HTML splash on refresh. Shopping servings/checkoff and plan survive refresh; the web session currently returns to Home after a reload.
- Recipe search, favorites, cooked log, rating save and history. Plus fixture has separate favorites/plan from the free fixture.
- Ingredient section remains expanded while scrolling; brand modal remains open; Arabic and English quantities/prices, View stores chooser, and refresh feedback “latest available prices” verified. No purchase was made and no merchant checkout was opened.
- Plus fixture: existing access loads, Profile tab appears, synthetic profile saves, seven-day plan generates, single-slot change works after weekly refresh, and full-week shopping generates. A server-side check of the generated milk-allergy fixture found 22 unique catalog meals, no missing meals and no milk-tagged meals. This tests catalog-tag behavior, not medical suitability certification.
- Settings navigation, account-deletion confirmation guard and cancellation. Actual account deletion was not performed manually.
- Android QA: onboarding language selection, local email sign-in, previously browser-created Koshari plan visible, Settings name present in accessibility tree, and Arabic screenshot visually reviewed.

Screenshots in the task artifact directory: `qa-prices-en.png`, `qa-prices-ar.png`, `qa-shopping-ar.png`, `qa-reset-confirmation.png`, `qa-android-ar.png`. These show synthetic accounts only.

## Profile capture details

Target: Android 14 Pixel 6 emulator, x86_64, 1080×2400, density 420, measured refresh rate 60 Hz. AOT profile build, two warm-up cycles, ten Planner → Shopping → Home cycles, with the same Home idle interval before RSS samples. Raw response is `profile-results/integration_response_data.json` in the task artifacts.

| Thread | Mean ms | P90 ms | P99 ms | Worst ms | Frames over 16.67 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| UI build | 2.630 | 4.852 | 25.162 | 52.220 | 24/1178 (2.0%) |
| Raster | 19.921 | 32.803 | 72.667 | 165.504 | 540/1178 (45.8%) |

Counts in this table are recomputed from raw microsecond timings at the measured 60 Hz budget. SDK summary fields use their own nominal budget and have different counts. Rendering exceeded the budget on this emulator; this is not a passed 60 fps release gate. Validate equivalent flows on representative physical devices before drawing production performance conclusions.

Resident-memory samples were 290.92, 291.82 and 295.63 MiB, a 4.71 MiB change across ten measured cycles. These are test-harness RSS observations, not heap snapshots or proof of leak freedom. No forced garbage collection/cache clearing was used to hide growth.

The first profiling attempt failed to connect to the VM service with DDS; the documented `--no-dds` retry completed. Command: `flutter drive --profile --no-dds --use-application-binary=<verified-profile-apk> --target=integration_test/performance_smoke_test.dart --driver=test_driver/qa_driver.dart -d emulator-5554`. Set `FLUTTER_TEST_OUTPUTS_DIR` to retain JSON. The normal QA app was restored after measurement and the owned emulator/session shut down, preserving emulator data and the original main app.

## Test environment and reproducibility

Use only **demo-molokheya-qa** with loopback Auth 9099, Firestore 8080 and Storage 9199. Android uses `10.0.2.2`; QA web defaults to `localhost`. Fixtures refuse live endpoints. Public test accounts are `free@example.test`, `plus@example.test`, `e2e@example.test`, local password `LocalQa123!`. The Plus record is an Admin-created fixture, not a verified purchase.

Build Android QA with `flutter build apk --debug --no-pub --target lib/main_qa.dart --android-project-arg=localQa=true --target-platform android-x64`. On this Windows host the environment-property spelling was normalized to uppercase and silently ignored by Gradle: **use the explicit project argument**, then verify APK package is `com.molokheya.app.qa` before installation. The initial normal-ID test build was not installed. QA entrypoint refuses release mode. Debug/profile local HTTP is enabled only by the QA flag.

Build integration APK using the same explicit QA argument and target `integration_test/launch_smoke_test.dart`; verify identity first. Run the verified prebuilt APK with `flutter drive --debug --use-application-binary=<verified-apk> --target=integration_test/launch_smoke_test.dart --driver=test_driver/qa_driver.dart -d emulator-5554`. This prebuilt route avoids the test runner's lack of a direct Android project-argument option and prevents replacing the personal main installation.

Autonom CLI and local Java/emulator caches live outside source in the task artifact directory. Android keeps JDK 17; Firebase test emulators use a private Java 21 runtime. A process-scoped Java TCP fallback handles a Windows Unix-socket failure; no firewall or system security setting was changed. One profile-build permission review timed out; the single authorized retry succeeded in starting the build.

## Dependency and release limits

- `npm audit --omit=dev --audit-level=high`: Worker zero findings; price-sync eight moderate transitive findings in Firebase Admin dependencies (uuid advisory); QA-only package thirteen entries (eight moderate / five high, including grpc-js). No forced major upgrades/downgrades were applied. QA dependencies are not shipped in the client/Worker; price-sync findings still need review before service deployment.
- Price refresh tests use a local publication. They do not establish that all 586 retail observations are freshly checked. Earlier live checks accepted eight observations and four source smoke checks; Gourmet/Carrefour failures retained old observations. Cloud refresh activation remains unperformed.
- Native iOS, real device/OS matrix, real recovery-email delivery, Google/Apple authentication, purchase/restore/renewal/refund behavior, release signing and store submission remain unverified. No prohibited developer-account operation was attempted.
- Profile emulator numbers are directional; physical-device performance and retaining-path/leak analysis are separate release gates. RSS growth alone cannot establish a leak or absence of leaks.
- Manual coverage is broad but not exhaustive. Reminders/OS permission delivery, destructive account deletion, all offline/network variants, all screen-reader interactions and long-running physical-device soak testing are not certified by this pass. Minor singular/plural recommendation copy also needs polish.

Keep paid launch blocked until entitlement verification and the remaining platform/store gates have been reviewed and validated. Do not interpret passing functional tests as complete launch approval.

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
