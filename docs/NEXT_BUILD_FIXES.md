# Next build (1.0.1) fix list

Started 2026-11-11, after the Android launch. One update, shipped once the iPhone 1.0 review is done. Add to the bottom as things are found.

Release order: iPhone 1.0 approved and released first, then 1.0.1 for both stores. Android can go earlier if a fix is urgent.

## Waiting for the build

| # | Item | State |
|---|------|-------|
| 1 | Notification icon: the status-bar glyph was a plain white leaf and looked like a blob. Now traced from the real two-leaf mark. | Fixed, uncommitted. `app/android/app/src/main/res/drawable/ic_stat_reminder.xml`, made by `tools/store_assets/notification_icon.py`. Check it on a phone after the build. |
| 2 | International meals: the kitchen dropdown (the only filter on that screen) does nothing when changed. | Reported by Menna 2026-11-11. Read on 2026-11-11: the code in `international_kitchens_screen.dart` looks right (the dropdown sets the kitchen and the list is rebuilt from it), the 40 world dishes (10 each of Italian, Mexican, Asian, Lebanese) are in Firestore `world_meals`, the rules allow reads, and `world_kitchens_test.dart` passes (25 tests). Not reproduced. **2026-11-16:** the live data was checked again with an anonymous test account: `world_meals` has 40 dishes with the right cuisine and a guest can read them. One real weakness found and fixed, not proven to be her bug: `MealRepository.fetchWorld` returns an empty list when the read fails (offline, or asked before sign-in finished) and the provider keeps that empty list for the whole session, so every foreign kitchen shows "No dishes" and the dropdown looks dead. The screen now asks again once when it opens and shows a Retry button when the dishes are missing (`international_kitchens_screen.dart`, test in `international_kitchens_screen_test.dart`). Still to confirm on a phone. |
| 3 | Guest mode: a new user can look around before making an account. | **Built 2026-11-12, uncommitted, not released.** "Continue as a guest" on the sign-in screen (Firebase anonymous sign-in, with the Terms and Privacy links under it). A guest can browse, plan and use the shopping list. Molokheya+, promo codes, restore purchases and the assistant need a real account, because both Workers refuse anonymous tokens on purpose (a script could mint unlimited anonymous accounts, each with its own free trial and daily allowance). The Molokheya+ screen and Settings show a "Create a free account" card for a guest; the assistant button is hidden. Making the account links it to the guest's uid (`linkWithCredential`), so the plan is kept; the ID token is refreshed so the Workers see the new provider. Signing out as a guest warns that the plan is lost. Code: `auth_service.dart` (`signInAsGuest`, `linkWith*`, `isGuestProvider`), `auth_gate_screen.dart` (`linkMode`), `guest_prompt.dart`, `subscription_screen.dart`, `settings_screen.dart`, `assistant_providers.dart`. Tests: `guest_mode_test.dart`, and the sign-in accessibility tests still pass. **Not covered:** linking to a Google or email account that already exists (Firebase says `credential-already-in-use`; the screen shows its generic error, and the guest would have to sign out and sign in), and no phone test yet. |
| 4 | App analytics: the app sent no events, so there was no funnel. | **Built 2026-11-12, uncommitted, not released.** `firebase_analytics` added; `core/analytics/analytics.dart` wraps it (no personal data in an event, never throws, event names are constants). Events: `language_chosen`, `guest_started`, `sign_up_started`, `sign_up_done`, `sign_in_done`, `account_linked`, `plan_meal_added`, `promo_redeemed`, `purchase_started`, `assistant_opened`, plus `screen_view` per screen (ids stripped), and Firebase's own `first_open` and `session_start`. Test: `analytics_test.dart`. |


## Not part of the build (website, can ship now)

| # | Item | State |
|---|------|-------|
| W2 | The website privacy page said "no third-party analytics" while the site uses Google Analytics (G-KWGSL5C8GG). | Fixed 2026-11-16 in `landing/privacy.html` and `landing/ar/privacy.html` (website analytics paragraph, meta descriptions, intro). Uncommitted until committed with the site; deploy with the W1 command. The app analytics text goes on the site with the release, not before. |
| W1 | The website sends few visitors to the store: 548 visitors in 28 days, 12 clicked an app button (about 2%). Deploy the combined landing, which has a clear Google Play button on the first screen and tracks it as `play-store`. | Ready on branch `landing-combined`, not deployed. Run `cd C:\Personal\Molokheya\_site; npx firebase-tools deploy --only hosting:landing --project molokheyaapp`. After deploying, compare the click share for a week. |

## Already on a branch, will ship with it

- Assistant uses Claude Haiku for free and Plus (worker side, already deployed).
- In-app "report this answer" button (branch `assistant-consent`).

## Before this build can be released (blockers)

Done in code on 2026-11-16 (still uncommitted until the commit step):

1. **In-app privacy policy and terms** now describe analytics and guests, in English and Arabic (`legal_content.dart`; the wording comes from `docs/ANALYTICS_GUEST_PRIVACY_DRAFT.md`, sections A1 to A6 and B). The camera line now says the camera is used only when you choose to photograph a meal. Retention says "no more than 14 months", which stays true even before the Google Analytics setting is changed.
2. **Anonymous sign-in is already on** in Firebase (checked 2026-11-16: an anonymous sign-up through the API returned 200, and the test account was deleted). Nothing to switch on.
3. **Firestore rules allow a guest** to read `meals` (117 dishes) and `world_meals` (40 dishes), checked with the same anonymous test account. Writes under the guest's own uid are covered by the same `request.auth.uid` rules as a signed-in user; confirm in step 6 on a phone.

Still to do by hand (Menna), none of it can be done from the code:

4. **Google Analytics settings** (analytics.google.com, Admin): Data settings, Data retention, set event data retention to 14 months; Data collection, turn off Google signals; turn off ad personalisation for the property.
5. **Store forms.** Play Console, App content, Data safety: add App activity (App interactions) and Device or other IDs (app instance ID), collected, not shared, for analytics. Leave the Advertising ID declaration at No (the permission is removed in the manifest). App Store Connect, App Privacy: Usage Data (Product Interaction) and Identifiers (Device ID), for analytics, not linked to identity, not used for tracking.
6. **Test on a phone:** guest start; building a week as a guest; creating an account from Settings with email and with Google; the Molokheya+ screen as a guest; signing out as a guest; the notification icon; the promo code box (use an account with no free days running, type `tiktok30` in lowercase); the international meals dropdown, switching between kitchens.
7. **Guest data cleanup:** abandoned guest accounts leave a plan in Firestore. The policy does not promise cleanup. Decide later whether to add a periodic job.

## Before building

- Live Android build is version code 28 (1.0.0), checked in Play Console on 2026-11-16. This build is set to 1.0.1+29 in `pubspec.yaml`. iPhone builds take their number from Codemagic.
- The code to ship is the `assistant-consent` branch, which already contains build 28 plus the assistant work, so 1.0.1 builds on top of the live release.
- Do not build the bundle until Menna confirms everything above is done (her instruction, 2026-11-16).

## Added 2026-11-16 (after "build the rest")

| # | Item | State |
|---|------|-------|
| 5 | Recipe catalogue fallback: when the live read of `meals` or `world_meals` fails (offline, or asked before sign-in finished) the app uses the copy from the last good read instead of an empty screen. | In this build. `data/repositories/catalog_cache.dart`, wired in `meal_repository.dart`, tests in `catalog_cache_test.dart` (the whole real catalogue round-trips unchanged). The live read always wins, the copy is never read first. A first-ever read that fails still fails. |
| 6 | Guest cleanup: an anonymous account unused for 60 days is removed with its plan data. | Server side, `_billingworker` commit 77e24c4 (`guest-cleanup.js`). **Ships as a dry run**: `wrangler.toml` has `GUEST_CLEANUP_DRY_RUN = "true"`, so after Menna deploys it only logs what it would remove. To switch on: read the log (`npx wrangler tail`) at the next hour mark, then set the variable to `"false"` and deploy. The service account must be allowed to manage Firebase Authentication users; if it is not, the log shows an `auth 403` and nothing happens. |
| 7 | Recipe pages on the website: regenerated from the current catalogue, 117 dishes in both languages, fresh prices, still no cooking method. | `_site` commit f03cf97, audit clean (236 pages). Deploy with the W1 command. The 22 newer dishes were missing from the site and the prices were from September. |
| 8 | Referral program: invite a friend, you both get 30 days, 5 friends at most. | **For 1.0.2, not in this build.** Branch `referral-program` (worktree `C:\Personal\Molokheya\_referral`, commit 36161fb) and `_billingworker` commit 6b3c1db. See `docs/REFERRAL_PROGRAM.md` on that branch. |

Finding: the domain `molokheya-app.com` now serves the site (HTTP 200, Cloudflare nameservers), so the old "domain suspended" note is out of date. The canonicals already point at it.

## Ideas, not in this build

- Read the cached catalogue first and refresh in the background, for a faster start (the fallback above only helps after a failure).
