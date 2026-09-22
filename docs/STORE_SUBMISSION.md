# Store Submission — Molokheya

> **iOS: read `docs/IOS_LAUNCH.md` instead.** It supersedes the iOS half of
> this file. The build path is settled (Codemagic, configured in
> `codemagic.yaml` at the repo root), Sign in with Apple is implemented, and
> the listing copy, privacy manifest, App Privacy answers and review notes
> are all written. The Google Play half of this file is still current.


Account creation, payments, and the actual submission are things you do
yourself (developer account sign-up and app-store payments aren't actions I
can take on your behalf). This doc is the checklist and the "what happens at
each step" explanation. Start the account/testing tracks in parallel with
development, not after it — both stores have calendar-time costs that don't
compress no matter how fast the code is ready.

## Costs

- **Apple Developer Program**: $99/year.
- **Google Play Developer account**: $25 one-time.

## iOS build path — SETTLED, see `docs/IOS_LAUNCH.md`

_Kept for the reasoning; Option B is the one we took._

### Original options

**Option A — you have access to a Mac**: install Xcode, run
`flutterfire configure` and `flutter create` steps from `SETUP.md` there (or
copy this whole repo over), then `flutter build ipa` and upload via Xcode's
Organizer or the Transporter app.

**Option B — cloud Mac CI (e.g. Codemagic)**: no Mac needed. Connect this
repo, let Codemagic handle code signing (it can auto-manage certificates via
an Apple Developer account connection, or you supply a certificate +
provisioning profile manually), configure a build workflow that runs
`flutter build ipa`, and have it publish straight to TestFlight. Free tier is
enough for occasional builds; costs scale with build minutes.

Either way, you'll need an Apple Developer Program membership first — Xcode
and Codemagic both gate signing/upload on it.

## Sign in with Apple — DONE (commit `d29eb6d`)

_Implemented in the app. The remaining half is the capability toggle on the
Apple Developer portal, covered in `docs/IOS_LAUNCH.md` step 3._

### Why it is required

The app offers Google Sign-In and requires an account to use its core
features (planning meals, shopping lists). Apple's App Store Review
Guideline 4.8 requires that if you offer any third-party/social login under
those conditions, you must **also** offer **Sign in with Apple** as an
equivalent option — App Review can and does reject submissions over this.
Email/password alone wouldn't trigger this requirement, but since Google
Sign-In is in the app, Sign in with Apple needs to be added (via
`firebase_auth`'s `AppleAuthProvider` + the `sign_in_with_apple` package, the
`com.apple.developer.applesignin` entitlement, and an App ID configuration in
the Apple Developer portal) before iOS submission specifically. This isn't
needed for the Android/Play Store side.

The claim that this "needs a Mac/Xcode either way" was wrong: the entitlement
is a file in the repo (`app/ios/Runner/Runner.entitlements`, already
committed) and the App ID capability is a checkbox on developer.apple.com.
Neither needs Xcode.

## Apple App Store

1. Enroll in the Apple Developer Program (developer.apple.com).
2. In **App Store Connect**, create a new app record — bundle id must match
   `com.molokheya.app` (set in `SETUP.md` step 2).
3. Fill in the store listing: name, subtitle, description, category (Food &
   Drink), screenshots per required device size, keywords.
4. **App Privacy** section (required). **This list is out of date — use the
   table in `docs/APP_STORE_LISTING.md`.** Email and uid are only part of
   it: Molokheya+ also collects health data (age, sex, height, weight,
   allergies, weight logging) and religious dietary preferences, which Apple
   counts as sensitive information, plus purchase history. Under-declaring
   health or sensitive data gets an app pulled rather than merely
   rejected. Cooked-meal photos are deliberately NOT declared: the
   feature is switched off for launch, and over-declaring sends a
   reviewer looking for a button that is not there.
5. Add **Sign in with Apple** first (see above) — required given Google
   Sign-In is offered.
6. **Privacy Policy URL** (required) — see "Privacy policy" below.
7. Upload a build via Option A or B above, then submit to **TestFlight**
   first for your own testing before submitting for App Review.
8. Submit for review from App Store Connect once you're satisfied.

## Google Play

1. Create a Google Play Developer account (play.google.com/console).
2. Create a new app: name, default language, Food & Drink category, free.
3. **Store listing**: short + full description, feature graphic, phone
   screenshots (at least 2), app icon.
4. **App content** section: complete the content rating questionnaire
   (expect "Everyone"), target audience, and the **Data safety** form —
   declare **email address** (collected, used for account functionality,
   not shared with third parties) and **user IDs** (the Firebase uid, used
   for app functionality — storing each account's plan/shopping list).
   **This is also incomplete.** Play's Data safety form has a Health and
   fitness category, and Molokheya+ collects exactly that, plus in-app
   purchase state. Do not declare photos; the feature ships off. Work
   from the table in
   `docs/APP_STORE_LISTING.md` and map it onto Play's categories; the
   underlying facts are the same for both stores.
5. Build a release artifact: `flutter build appbundle` from `app/` produces
   an `.aab`. Let Google **Play App Signing** manage the signing key (default,
   recommended) rather than self-managing a keystore.
6. Upload the `.aab` to a **Closed testing** track first. Google requires new
   developer accounts to run a closed test with a minimum tester count over
   roughly a two-week window before production access opens up — this is the
   calendar-time cost mentioned above, so start it as soon as you have a
   working build, not right before you want to launch.
7. Promote to **Production** once the testing requirement is satisfied and
   you're happy with the build.

## Privacy policy

Both stores require a hosted, publicly reachable privacy policy URL. Since
the app now collects real account data (email address, uid), this policy
needs to actually describe that — not something to leave as boilerplate.
Host the page somewhere reachable by URL — Firebase Hosting is a convenient
option since you already have a Firebase project set up:

```
cd Goodtalk
firebase init hosting     # point it at a new folder, e.g. public/
# put a privacy.html file in that folder
firebase deploy --only hosting
```

I can draft the privacy policy text on request — ask me and I'll write it to
a file for you to review before it goes anywhere public.

## Before either submission

- Real screenshots from a running device/emulator (placeholder icons won't
  pass review) — see `SETUP.md` step 7 to get the app running, then step 8
  for a real app icon.
- Re-read `firestore.rules` once more before going to production traffic —
  it's the entire security model for user data.
