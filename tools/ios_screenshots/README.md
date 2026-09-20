# App Store screenshots, from Windows

`capture.py` renders the Flutter web build in headless Chrome at an iPhone's
logical size with a 3x device pixel ratio, and writes PNGs at exactly the
pixel size App Store Connect demands.

```bash
python capture.py --setup     # once: sign in, in a visible window
python capture.py --all       # then: capture everything
```

Output lands in `out/` as `iphone-6.9-<name>.png`, 1290 x 2796.

## Should you actually ship web captures to the App Store?

Read this before uploading anything.

Apple's guideline is that screenshots must show the app in use, and must not
mislead about what the app does. Flutter draws through the same engine on web
and on iOS, so a capture here is a true picture of the same screens rather
than a mock-up, and this is a common and accepted practice for Flutter teams
without a Mac.

It is still not identical to iOS. Known differences:

- No iOS status bar. The captures have the app's own content where a real
  device shows carrier, time and battery. Apple accepts this.
- No home indicator or notch cutout.
- Font rasterisation differs slightly from CoreText.
- Anything genuinely native looks different: the Sign in with Apple sheet,
  the photo picker, the StoreKit purchase sheet. **Do not screenshot those
  screens here.** They would misrepresent the app. The five configured shots
  deliberately avoid all of them.

**The better path, once you have an iPhone:** install the TestFlight build
and take real screenshots on the device. That is what the App Store guideline
is actually asking for, and it also gets you the status bar and the correct
safe-area insets for free. Use these web captures to get a listing filled in
and reviewable, and replace them with device captures when you can. The same
reasoning is in `docs/IOS_LAUNCH.md` under "you do need an iPhone".

## How sign-in is handled

Molokheya gates everything behind an account, so a naive headless capture
photographs the sign-in screen five times.

`--setup` opens a visible Chrome using a dedicated profile directory
(`.chrome-profile/`). Sign in there once. Firebase keeps its session in
IndexedDB inside that profile, so every later headless run is already signed
in.

**That directory holds a live authentication session.** It is gitignored, and
it must stay that way. Delete it when you are finished:

```bash
rm -rf .chrome-profile
```

Use a purpose-made screenshot account rather than your own, and give it a
real weekly plan, a nutrition profile, and Molokheya+ via the
`MOLOKHEYA-TEST` promo code. Empty screens make a bad product page.

## Shooting a local build instead of the live one

By default it captures `https://molokheyaapp.web.app`. To shoot changes that
are not deployed yet:

```bash
cd app && flutter build web
cd build/web && python -m http.server 8766
python tools/ios_screenshots/capture.py --all --url http://localhost:8766
```

## Which shots, and why that order

Run `python capture.py --list`. The order is the order they appear on the
product page, and it leads on cost per serving, because that is what makes
Molokheya different from a recipe app. Most people never scroll past the
second image.

## When a capture comes out blank

A flat green or flat white image means the canvas had not painted yet. Raise
the settle time:

```bash
python capture.py --all --settle 20
```

The app resolves the auth state before it draws anything, so the first paint
is not instant. The script cannot detect this for you, which is why it tells
you to open every file before uploading. A blank canvas is a silent failure.

## Changing the target device

`DEVICE` at the top of `capture.py`. Apple currently wants the 6.9 inch
iPhone set and scales it down for smaller phones, so one set covers the
range, and no iPad set is needed while the app ships iPhone-only. Every image
in a single upload must share one size.
