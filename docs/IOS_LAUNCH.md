# iOS launch, from a Windows machine

Current build configuration: Flutter 3.47.5 uses Swift Package Manager for all
of this app's iOS plugins. The Xcode project, workspace and scheme already have
Swift-package integration. The legacy Podfile was removed after the cloud build
showed that it introduced a stale CocoaPods manifest check. There are no custom
non-Flutter pod dependencies or remaining Pods references in the committed
project/configuration files. Older Podfile setup notes are historical.

The current unsigned GitHub Actions build uses no Apple account or signing keys.
It proves compilation only; installing on an iPhone still requires signing.

Everything below can be done without ever touching a Mac. The build happens
on a cloud Mac (Codemagic), and every Apple artefact — signing certificate,
provisioning profile, the `.ipa`, the TestFlight upload — is produced from an
App Store Connect API key rather than exported from somebody's Keychain.

`docs/STORE_SUBMISSION.md` is the older, two-store overview and still holds
the Google Play side. This file supersedes its iOS half.

---

## Read this before anything else: you do need an iPhone

A Mac is genuinely optional. **An iPhone or iPad is not**, for two reasons
that no amount of CI works around:

1. **Enrolment.** Apple now pushes individual enrolment through the Apple
   Developer app on an iOS device, which verifies your identity against your
   government ID. Web enrolment at `developer.apple.com/programs/enroll`
   still exists, but it is the slower path and Apple frequently bounces it
   back to the app.
2. **Testing.** TestFlight is an iOS app. There is no web, Windows or Android
   TestFlight client, and no official simulator that runs here. Without a
   device, the first time anyone sees Molokheya running on iOS is App Review
   — and they will be seeing a build nobody has ever opened.

Submitting a never-once-launched build is the single biggest avoidable risk
in this plan. Borrow a device if you do not have one; an old iPhone on a
recent-enough iOS is fine.

If you truly cannot get a device, say so and we will talk about what a
device-less submission actually looks like — but it should be a deliberate
decision, not a surprise at step 9.

---

## Order of operations

The slow parts are calendar time, not work, so start them first and do the
rest while they run.

| # | Step | Elapsed |
|---|------|---------|
| 1 | Apple Developer Program enrolment | **1–7 days**, occasionally longer |
| 2 | App Store Connect API key | minutes |
| 3 | App ID capabilities (Sign in with Apple) | minutes |
| 4 | Firebase: enable the Apple provider | minutes |
| 5 | Connect Codemagic, run a build-only workflow | ~30 min |
| 6 | Agreements, Tax and Banking | **days** — bank details, tax forms |
| 7 | Create the app record + subscriptions | ~1 hour |
| 8 | Store listing + screenshots | mostly done — see below |
| 9 | First TestFlight build | ~20 min per build |
| 10 | Submit for review | **1–3 days** review |

Steps 1 and 6 are the ones that will actually decide your launch date.

---

## 1. Enrol in the Apple Developer Program

$99/year, renewing. Individual is fine and much faster; an Organization
enrolment additionally needs a **D-U-N-S number**, which is free but can add
a couple of weeks on its own. Enrol as an individual unless you specifically
need the app published under a company name.

Have ready: government photo ID, and the Apple ID you intend to own this app
forever. **Use an Apple ID you control personally and will not lose**, with
two-factor on. Moving an app between Apple IDs later is a support-ticket
affair.

---

## 2. Create an App Store Connect API key

This key is what replaces a Mac. It lets Codemagic create certificates and
profiles and upload builds with no human and no Keychain involved.

1. App Store Connect → **Users and Access** → **Integrations** →
   **App Store Connect API** → **Team Keys**.
2. **Generate API Key**. Name it `codemagic`. Access role: **App Manager**
   (Admin also works; App Manager is the smaller blast radius).
3. Download the `.p8` file. **Apple lets you download it exactly once.** Put
   it straight into your password manager, not Downloads.
4. Note the **Issuer ID** (top of the page) and the **Key ID** (the row).

Those three things — Issuer ID, Key ID, `.p8` — are the whole no-Mac trick.

---

## 3. Configure the App ID

1. developer.apple.com → **Certificates, Identifiers & Profiles** →
   **Identifiers** → **+**.
2. App IDs → App. Description `Molokheya`. Bundle ID **explicit**:
   `com.molokheya.app` — this must match exactly; it is set in
   `app/ios/Runner.xcodeproj` and `app/lib/firebase_options.dart`.
3. Capabilities: tick **Sign in with Apple**, and **In-App Purchase**
   (usually on by default).

Sign in with Apple is not decoration. App Review guideline 4.8 requires it
because Molokheya offers Google Sign-In and gates the app behind an account.
The code and the entitlement are already in place
(`app/ios/Runner/Runner.entitlements`); this checkbox is the half that lives
on Apple's side. If it is missing, authorization fails at *runtime*, not at
build time — so a build can look completely fine and still fail in a
reviewer's hands.

---

## 4. Enable Apple as a Firebase sign-in provider

What finally worked on Molokheya, found over a long TestFlight session on
2026-10-14 and 2026-10-15. The first version of this section said to leave
the extra fields empty. That was wrong, and it cost a day.

**In Apple's developer account**

1. **App ID** `com.molokheya.app` with **Sign In with Apple** ticked.
2. **A Sign In with Apple key** (Certificates, Identifiers & Profiles, Keys),
   configured with the app's App ID as primary. Note its Key ID and keep the
   `.p8`, which Apple gives once.
3. **The Team ID**, from Membership details.

**In the Firebase console** (Authentication, Sign-in method, Apple)

| Field | Value |
|---|---|
| Enable | on |
| Services ID | `com.molokheya.app` (the bundle id; a Services ID created for the web flow made it fail) |
| Apple team ID | the Team ID |
| Key ID | the Sign In with Apple key's id |
| Private key | the contents of that key's `.p8` |

The Services ID, `com.molokheya.app.signin`, that was created in Apple's
account for the web flow is unused and harmless.

**In the app**: Firebase's own flow,
`FirebaseAuth.signInWithProvider(AppleAuthProvider())`. Do not fetch the
identity token with the `sign_in_with_apple` package and pass it to
`signInWithCredential`. That route sent a token that was right in every
respect that could be checked (audience, nonce, expiry) and Firebase refused
it as `invalid-credential` ("Invalid OAuth response from apple.com") on
every build, while the built-in flow signed in at once.

**Errors seen, in order, and what each meant**

| Message | Meaning |
|---|---|
| The identity provider configuration is not found | the Apple provider was not enabled in Firebase |
| Invalid OAuth response from apple.com | Firebase refused the token; see above |

One more note: for Apple, the account's name arrives only on the first
sign-in and Firebase's flow requests the `name` scope; nothing in the app
reads the display name today.

---

## 5. Connect Codemagic and get a green build

`codemagic.yaml` at the repo root is already written. It has two workflows:

- **`ios-build-only`** — builds an unsigned `.ipa`. Needs no Apple account at
  all, so you can run it the moment the repo is connected. Run this **first**:
  it proves the Podfile, the iOS 15 deployment target, all the plugins and
  the Swift build hold together, which is where first-time iOS builds
  actually break. Do not wait on enrolment to find that out.
- **`ios-testflight`** — the real one. Signs, builds, uploads to TestFlight.

Setup:

1. codemagic.io → sign in with GitHub → add the `Molokheya` repository.
   (It lives on the `Mennaahady` account — see `SETUP.md`.)
2. Run `ios-build-only`. Fix anything red before going further.
3. **Teams → Integrations → Apple Developer Portal → Connect.** Paste the
   Issuer ID, Key ID and `.p8` from step 2. Name the integration exactly
   **`molokheya_app_store_connect`** — `codemagic.yaml` refers to it by that
   name, and the build fails immediately if it does not match.
4. After step 7 below, put the app's Apple ID (a ~10-digit number from the
   App Store Connect URL) into `APP_STORE_APPLE_ID` in `codemagic.yaml`,
   replacing the `0000000000` placeholder. Without it the build-number lookup
   falls back to 1 and your upload is rejected as a duplicate.

Both workflows are set to manual (`events: []`). Shipping a TestFlight build
on every push burns build minutes and spams testers; turn it on later if the
cadence earns it.

---

### One secret the cloud build needs: the Firebase options file

`app/lib/firebase_options.dart` is deliberately gitignored, so a clean
checkout on Codemagic cannot compile (found on 2026-10-14: the first real
build died at Analyze, the same step it would have died at on any fresh
clone). Rather than commit the keys, the build rebuilds the file from a
secure variable.

1. Codemagic -> the Molokheya app -> **Environment variables**.
2. Add a variable named `FIREBASE_OPTIONS_B64`, group `firebase`, and tick
   **Secure**. The value is the file base64-encoded on a single line:
   `python -c "import base64;print(base64.b64encode(open('app/lib/firebase_options.dart','rb').read()).decode())"`
3. Both workflows read the `firebase` group and write the file in their
   first step, and fail with a clear message if the variable is missing.

Re-do step 2 whenever `firebase_options.dart` changes (a new platform app
or key). The Codemagic integration is named `codemagic`, not
`molokheya_app_store_connect`; that is the name the key was saved under.

### A second secret: the distribution certificate's private key

The TestFlight workflow signs with the Codemagic CLI, and creating or
reusing the distribution certificate needs an RSA private key that only we
hold. Without it the build stops at "Set up code signing" with "Cannot save
Signing Certificates without certificate private key".

1. Generate one: `ssh-keygen -t rsa -b 2048 -m PEM -f cert_key.pem -q -N ""`
   (the file must start with `-----BEGIN RSA PRIVATE KEY-----`).
2. Base64-encode it on one line and add it in Codemagic as a **Secure**
   variable named `CERTIFICATE_PRIVATE_KEY_B64`, in a group named
   `signing`.
3. Keep the original `.pem` in a password manager. If it is lost, the next
   build simply creates a new certificate and the old one can be revoked,
   but Apple allows only a few distribution certificates per account.

The automatic route (`ios_signing` plus the integration) answered "No
matching profiles found" on this new account twice and was dropped.

---

## 6. Agreements, Tax and Banking — start this early

Molokheya+ is a paid subscription, so this is **not optional and not fast**.
Until the **Paid Applications Agreement** is active, your subscription
products cannot be submitted and `in_app_purchase` returns nothing — the
paywall will look broken in TestFlight for a reason that has nothing to do
with the code.

App Store Connect → **Business** (or Agreements, Tax, and Banking):

1. Accept the **Paid Applications Agreement**.
2. Add **Bank Account** details — an Egyptian account is fine; Apple pays in
   the currency you nominate.
3. Complete the **Tax Forms** (a W-8BEN for a non-US individual).

Start this the day enrolment clears. Bank verification is the step most
likely to add a week you did not plan for.

---

## 7. Create the app record and the subscriptions

App Store Connect → Apps → **+** → New App.

- Platform: iOS. Name: **Molokheya**. Primary language: English.
- Bundle ID: `com.molokheya.app`. SKU: `molokheya-ios`.

Then **Monetization → Subscriptions**. Create one subscription group
(`Molokheya+`) containing two subscriptions. The product IDs must match
`app/lib/core/subscription/subscription_config.dart` **character for
character** — the app queries the store by these exact strings and throws
`Product … was not returned by the store` otherwise:

| Product ID | Duration | Reference price |
|---|---|---|
| `molokheya_plus_monthly` | 1 month | EGP 79 |
| `molokheya_plus_yearly` | 1 year | EGP 699 |

Prices are read live from the store at runtime, never hardcoded, so you can
change them in App Store Connect later without shipping an update.

Note the app's numeric **Apple ID** from the URL and put it into
`codemagic.yaml` (step 5.4).

---

## 8. Listing, screenshots, App Privacy

All written for you:

- **`docs/APP_STORE_LISTING.md`** — name, subtitle, keywords, description,
  promotional text, category, age-rating answers, the **App Privacy**
  answers, and the **App Review notes** (including the demo account and the
  `MOLOKHEYA-TEST` promo code a reviewer needs in order to see Molokheya+ at
  all).
- **Screenshots** — `tools/ios_screenshots/` generates them at Apple's exact
  required pixel sizes from the running web build, on Windows. See the README
  in that folder.

The privacy manifest (`app/ios/Runner/PrivacyInfo.xcprivacy`) and the App
Privacy answers in the listing doc say the same thing deliberately. If you
change what the app collects, change both, or Apple's automated check flags
the mismatch.

---

## 9. TestFlight

Run `ios-testflight`. ~20 minutes. It will:

- ask TestFlight for the last build number and use the next one,
- run `flutter analyze` and `flutter test` (a red test stops the build before
  it wastes a review cycle),
- create the certificate and provisioning profile if they do not exist,
- build, sign, and upload.

Then, in App Store Connect → TestFlight:

- Apple runs an automated pass over the binary first — usually minutes.
  **Watch your email for `ITMS-` warnings**; they arrive as email rather than
  failing the build, and the privacy-manifest one (`ITMS-91053`) is the
  classic silent rejection later.
- Add yourself as an **Internal Tester** — internal testing needs no review
  and is available immediately.
- **Install it and use it properly.** Sign in with Apple, sign in with
  Google, add a cooked-meal photo (this is what exercises the camera and
  photo-library permission strings), redeem `MOLOKHEYA-TEST`, and buy a
  subscription with a **Sandbox** account.
  (The photo step is impossible while `kCookedPhotosEnabled` is `false`. See
  the warning under "What still needs a decision from you".)

---

## 10. Submit for review

Fill the listing from `docs/APP_STORE_LISTING.md`, attach the build, submit.
Currently 1–3 days typically.

The most likely rejection reasons for this app specifically, in order:

1. **Guideline 4.8 — Sign in with Apple.** Covered, provided step 3's
   checkbox is actually ticked.
2. **Guideline 2.1 — no demo account.** The app is gated behind login; a
   reviewer cannot see anything without credentials. The listing doc has the
   review notes — fill in a real working account.
3. **Guideline 3.1.2 — subscription disclosure.** The paywall must state
   duration, price and auto-renewal, and link to Terms and Privacy. Both are
   in-app already (`app/lib/features/legal/`); confirm the paywall links to
   them.
4. **Missing privacy manifest / App Privacy mismatch.** Covered above.
5. **Broken layout on iPad.** Avoided: the app is now iPhone-only
   (`TARGETED_DEVICE_FAMILY = 1`), because every screen is laid out for phone
   width. This also means you do not owe Apple iPad screenshots. Revisit when
   the layouts genuinely respond to a tablet.

---

## What changed in the repo for this

- `app/ios/Runner/Info.plist` — camera and photo-library usage strings (the
  app *hard-crashes* on iOS without them the moment the picker opens),
  `ITSAppUsesNonExemptEncryption` so every upload stops asking the export
  question, `CFBundleLocalizations` for en + ar, and portrait-only.
- `app/ios/Runner/PrivacyInfo.xcprivacy` — new, and wired into the Xcode
  project's Resources phase, without which it would not reach the bundle.
- `app/ios/Podfile` — new; pins iOS 15 across every pod (the floor Flutter 3.47 itself needs).
- `app/ios/Runner.xcodeproj` — iPhone-only.
- `app/ios/Runner/Base.lproj/LaunchScreen.storyboard` + LaunchImage assets —
  brand green with the mark, instead of a white flash.
- `app/lib/data/services/auth_service.dart` — passes the Google iOS client id
  explicitly, because `GoogleService-Info.plist` is gitignored and therefore
  absent on the cloud Mac. Google sign-in would otherwise have hung silently.
- `codemagic.yaml` — new.

## What still needs a decision from you

> **Photos: decided. Shipping without them, declarations stripped.**
> `kCookedPhotosEnabled` in `app/lib/data/services/cooked_photo_storage.dart`
> is `false` because Firebase Storage was never provisioned, and on
> 2026-09-22 the call was to ship rather than hold the submission for a
> console action with a permanent region choice.
>
> Already done, so nothing here is outstanding: the photo row is out of the
> App Privacy table, the PHOTOS paragraph is out of the review notes, and
> `NSPrivacyCollectedDataTypePhotosorVideos` is out of
> `app/ios/Runner/PrivacyInfo.xcprivacy`. The camera and photo-library usage
> strings in `Info.plist` stay; unused strings are harmless and the feature
> itself is finished.
>
> Skip the photo step in the TestFlight pass. To bring photos back in 1.1,
> provision Storage, flip the flag, deploy `storage.rules` and restore all
> three declarations in one commit — plus `landing/privacy.html`, which
> currently describes no photo collection and would then have to.

- `APP_STORE_APPLE_ID` in `codemagic.yaml` (after step 7).
- The demo account credentials in `docs/APP_STORE_LISTING.md`.
- Whether you have an iPhone for TestFlight (see the top of this file).
