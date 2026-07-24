# Setup — Molokheya

This project was written without a local Flutter/Firebase toolchain (this
machine has none installed), so nothing here has been run or compiled yet.
Follow these steps in order the first time.

## 1. Install the Flutter SDK

Install Flutter from `flutter.dev` (Windows install guide), then verify:

```
flutter doctor
```

Resolve anything it flags. You'll need the Android toolchain at minimum:
Android Studio + Android SDK, then accept licenses:

```
flutter doctor --android-licenses
```

iOS builds require Xcode on macOS — not possible on this Windows machine.
See `STORE_SUBMISSION.md` for iOS options (a Mac, or a cloud Mac CI service).

## 2. Generate the Android/iOS/web platform folders

`lib/`, `pubspec.yaml`, and `test/` under `app/` are already written, but the
`android/`, `ios/`, and `web/` folders (Gradle project, Xcode project, web
shell) are toolchain boilerplate that should come from `flutter create`, not
be hand-authored. Generate them into a throwaway folder and copy them in, so
nothing here gets overwritten:

```
cd Goodtalk
flutter create --platforms=android,ios,web --org com.<yourname>.molokheya app_platforms_tmp
```

Then copy `app_platforms_tmp/android`, `app_platforms_tmp/ios`, and
`app_platforms_tmp/web` into `app/android`, `app/ios`, and `app/web`, and
delete `app_platforms_tmp`.

`flutter create` sets the on-device/tab app name from the folder name
(`app_platforms_tmp`), not from `pubspec.yaml`, so set it to **Molokheya**
by hand right after copying:

- Android: in `app/android/app/src/main/AndroidManifest.xml`, set
  `android:label="Molokheya"` on the `<application>` tag.
- iOS: in `app/ios/Runner/Info.plist`, set both `CFBundleDisplayName` and
  `CFBundleName` to `Molokheya`.
- Web: in `app/web/index.html`, set `<title>Molokheya</title>`; in
  `app/web/manifest.json`, set `"name"` and `"short_name"` to `Molokheya`.

## 3. Create the Firebase project

In the Firebase console (`console.firebase.google.com`) — note the console's
left sidebar groups things under category headers (**Databases & Storage**,
**Security**, etc.) that you expand to reveal the actual product:

1. Create a new project.
2. **Databases & Storage > Firestore Database** — create a database in
   production mode (the rules in `firestore.rules` at the repo root handle
   access control).
3. **Security > Authentication > Sign-in method** — enable **Email/Password**
   and **Google**.

Email/Password works immediately once enabled — no further setup. **Google
Sign-In needs one more thing before it actually works**, since it has to be
registered per-platform:

- **Android**: Firebase needs your debug keystore's SHA-1 fingerprint to
  trust sign-ins from this machine's builds. Run:
  ```
  keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
  ```
  Copy the `SHA1:` value, then in the Firebase console go to
  **Project settings > Your apps > (the Android app)** and add it under
  **SHA certificate fingerprints**. You'll need to repeat this with a
  release-keystore fingerprint before publishing to Google Play.
- **iOS**: `flutterfire configure` (step 5 below) already writes a
  `REVERSED_CLIENT_ID` into `GoogleService-Info.plist`. Open
  `app/ios/Runner/Info.plist` and add a `CFBundleURLTypes` entry whose
  `CFBundleURLSchemes` value is that `REVERSED_CLIENT_ID` — needed for the
  Google sign-in popup to return control to the app. This only matters once
  you're building on a Mac (see `STORE_SUBMISSION.md`).
- **Web**: usually works once the Google provider is enabled and
  `flutterfire configure` has run with web selected. If the Google button
  fails silently on web specifically, the fix is a
  `<meta name="google-signin-client_id" content="...">` tag in
  `app/web/index.html`, using the web OAuth client ID from Firebase console
  → Authentication → Sign-in method → Google → Web SDK configuration. Bring
  this back to me if it comes up — I can't fully verify this one without a
  live OAuth consent screen to test against.

If Google Sign-In isn't set up yet, email/password still works fine in the
meantime — the app doesn't require both.

## 4. Deploy the Firestore rules

```
npm install -g firebase-tools
firebase login
cd Goodtalk
firebase use --add        # pick the project you just created
firebase deploy --only firestore:rules,firestore:indexes
```

## 5. Wire the Flutter app to Firebase

```
dart pub global activate flutterfire_cli
cd Goodtalk/app
flutterfire configure     # pick the project, select android + ios + web
```

This generates `app/lib/firebase_options.dart` plus
`android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`
— all gitignored since they're project-specific. Selecting **web** here also
auto-registers a web app in the Firebase project and bakes its config into
`firebase_options.dart` (no manual step needed in the Firebase console for
that part). `main.dart` already imports `firebase_options.dart`, so nothing
else to wire up — `DefaultFirebaseOptions.currentPlatform` picks the right
config automatically, including on web.

## 6. Seed the meal/ingredient/store catalog

1. Firebase console → **Project settings → Service accounts → Generate new
   private key**. Save the downloaded file as `Goodtalk/seed/service-account.json`
   (gitignored).
2. Run the uploader:

```
cd Goodtalk/seed
npm install
npm run seed
```

This writes the 24 meals, 57 ingredients, and 10 store types from
`seed/seed_data/*.json` into Firestore. It's safe to re-run — every document
id is deterministic, so re-running overwrites rather than duplicates.

## 7. Run the app

```
cd Goodtalk/app
flutter pub get
flutter test               # runs the shopping-list aggregation unit tests
flutter run                # pick a device — Android emulator or Chrome
```

First launch shows the language picker, then the Home tab with meals loaded
from Firestore.

To run specifically as a web app: `flutter run -d chrome`. Everything in
this codebase (Firestore, anonymous auth, shared_preferences, url_launcher)
has a web implementation, so it runs unmodified — the one rough edge is
`share_plus`'s share sheet, which silently does nothing on desktop browsers
without the Web Share API (Chrome/Edge on Windows don't support it; most
mobile browsers do). Deploying the web build publicly (e.g. Firebase
Hosting, via `flutter build web` + `firebase deploy --only hosting`) is a
separate step from the App Store/Play Store submission in
`STORE_SUBMISSION.md` and isn't required for either of those.

## 8. App icon and splash screen

The web favicon and PWA icons (`app/web/favicon.png`, `app/web/icons/*.png`)
are already real — generated from the same `MolokheyaLogo` drawing used
in-app, not a placeholder. There's also a 1024×1024 master at
`app/assets/icon/icon.png`, ready to feed Android/iOS icon generation:

```
cd Goodtalk/app
flutter pub add --dev flutter_launcher_icons
```

Add a `flutter_launcher_icons.yaml` pointing `image_path` at
`assets/icon/icon.png`, then run `dart run flutter_launcher_icons` — this
covers Android and iOS (web is already done).

**If you change the logo design** (edit
`lib/widgets/molokheya_logo.dart`), regenerate every icon file from it with:
```
flutter test test/tool_generate_icons.dart
```
That script renders the current painter to PNGs at all the sizes above —
re-run it any time the drawing changes rather than hand-editing image files.

Splash screen is still Flutter's default — a smaller cosmetic gap, revisit
later via the `flutter_native_splash` package if desired.

## Troubleshooting

- **"firebase_options.dart not found"** — step 5 (`flutterfire configure`)
  hasn't been run yet.
- **Firestore reads return nothing** — step 6 (seeding) hasn't been run yet,
  or the seed script pointed at a different Firebase project than the app.
- **Permission denied errors from Firestore** — check that Email/Password
  auth is enabled (step 3) and that `firestore.rules` was actually deployed
  (step 4). Every read/write of a user's own plan/shopping list requires
  being signed in.
- **"Continue with Google" does nothing or errors** — the platform-specific
  Google Sign-In setup from step 3 (SHA-1 fingerprint on Android, URL scheme
  on iOS) hasn't been done yet. Email/password sign-in isn't affected by this.
