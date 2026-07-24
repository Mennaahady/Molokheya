# Store Submission — Molokheya

Account creation, payments, and the actual submission are things you do
yourself (developer account sign-up and app-store payments aren't actions I
can take on your behalf). This doc is the checklist and the "what happens at
each step" explanation. Start the account/testing tracks in parallel with
development, not after it — both stores have calendar-time costs that don't
compress no matter how fast the code is ready.

## Costs

- **Apple Developer Program**: $99/year.
- **Google Play Developer account**: $25 one-time.

## iOS build path (pick one — this Windows machine can't build iOS directly)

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

## Sign in with Apple — required if you keep Google Sign-In on iOS

The app offers Google Sign-In and requires an account to use its core
features (planning meals, shopping lists). Apple's App Store Review
Guideline 4.8 requires that if you offer any third-party/social login under
those conditions, you must **also** offer **Sign in with Apple** as an
equivalent option — App Review can and does reject submissions over this.
Email/password alone wouldn't trigger this requirement, but since Google
Sign-In is in the app, Sign in with Apple needs to be added (via
`firebase_auth`'s `AppleAuthProvider` + the `sign_in_with_apple` package, an
Xcode capability toggle, and an App ID configuration in the Apple Developer
portal) before iOS submission specifically. This isn't needed for the
Android/Play Store side. Ask me to add this when you're ready to build for
iOS — it needs a Mac/Xcode to configure the capability either way.

## Apple App Store

1. Enroll in the Apple Developer Program (developer.apple.com).
2. In **App Store Connect**, create a new app record — bundle id must match
   `com.molokheya.app` (set in `SETUP.md` step 2).
3. Fill in the store listing: name, subtitle, description, category (Food &
   Drink), screenshots per required device size, keywords.
4. **App Privacy** section (required): declare **Contact Info → Email
   Address** as collected and linked to the user's identity (used for
   account creation/sign-in via email/password or Google), and **Identifiers
   → User ID** (the Firebase uid, used to store each account's weekly plan
   and shopping list). Declare that none of it is used for tracking across
   other companies' apps/websites, and none is sold.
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
