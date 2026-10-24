# Landing page: launch day

The Shopfront page replaces the waitlist homepage once both apps are live.
Design: `docs/superpowers/specs/2026-10-23-landing-shopfront-design.md`. Plan:
`docs/superpowers/plans/2026-10-23-landing-shopfront.md`.

Both pages (`landing/index.html`, `landing/ar/index.html`) are generated. Do not
edit them by hand: change `tools/landing_page/texts.py` (copy),
`tools/landing_page/page.html` (structure), `landing/home.css` and
`landing/ar/rtl.css` (style), then rebuild.

## Before you deploy

1. **Both store listings are live and their links open.** Put the URLs in
   `tools/landing_page/stores.json`. Both `play` and `app_store` are `null` until
   each listing is live (Google Play had not approved production access as of
   2026-10-23). The Play URL to put back when it is live is
   `https://play.google.com/store/apps/details?id=com.molokheya.app`. `web` is the web
   app (`https://molokheyaapp.web.app`) shown as "Open app" in the nav; remove
   it to hide the link. A dead store link
   costs more trust than no link, so a badge is only built when its URL is set.
2. **The QR code and `/get/`.** Once a store link is set the home page shows a QR code on computers (never on
   phones). It holds one fixed address, `https://molokheya-app.com/get/`, which sends an iPhone or iPad to the
   App Store, an Android phone to Google Play, and everyone else (or a phone whose store link is not set) to the
   home page. So the code never changes when a link does. Until a link is set the code is hidden. `landing/get/`
   is built with the pages (`pip install -r tools/landing_page/requirements.txt` once, for the QR library) and
   is served with no cache, like the home pages, so a link change takes effect at once.
3. **If the catalog or the art changed**, regenerate the data first:
   `python3 tools/landing_page/build_data.py` and
   `python3 tools/landing_page/build_images.py`. The build stops if a dish with
   art has no complete cost and nutrition data.
4. **Native read of the Arabic copy** and a decision on the open questions in the
   spec (teaser or open calculator, the "upgrade is optional" sticker line,
   hard shadows, gold fills).

## Build and check

```bash
python3 tools/landing_page/build_pages.py --launch    # refuses, and says why, until 1 and 2 are done
python3 -m unittest discover -s tools/landing_page -p "test_*.py"
node --test "tools/landing_page/test/*.test.js"
python3 tools/landing_page/contrast_check.py
NODE_PATH=$(npm root -g) node tools/landing_page/browser_check.js   # needs: npm i -g playwright
python3 tools/recipe_pages/audit.py
```

Everything must pass. The browser check also writes screenshots to
`tools/landing_page/out/` (git-ignored); look at the 390 px and 1280 px ones in
both languages before deploying.

## Deploy

```bash
firebase deploy --only hosting:landing
```

Both homepages are served with no-cache (`/`, `/index.html`, `/ar/` and
`/ar/index.html` in `firebase.json`), and every stylesheet and script URL in the
generated pages carries a `?v=` hash of the file, so a returning visitor never
gets the new HTML with an old cached `home.css` or `app.js`. Rebuild the pages
after any change to those files (a test fails if the committed pages are stale).
Check the headers after deploying:

```bash
curl -sI https://molokheya-app.com/ | grep -i cache-control
curl -sI https://molokheya-app.com/ar/ | grep -i cache-control
```

Both should say `no-cache, no-store, must-revalidate`. Then open `https://molokheya-app.com/` and
`https://molokheya-app.com/ar/`, click both store badges, and change one field
in the profile card in each language.

## Roll back

Firebase console, Hosting, the `landing` site, release history: roll back to the
previous release. Nothing else changes with a deploy of this page.

## The waitlist

The page no longer collects it. Do **not** delete the `waitlist` Firestore rule
or its entries yet: the offer promised 90 days of Molokheya+ added automatically
when someone signs up with the address they left. Remove them only after every
grant has been applied.
