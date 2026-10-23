# New landing page: the Shopfront

Status: **draft for Menna's review.** The look was chosen and refined in chat on
2026-10-23 (direction B of three, then brand colours and fonts, anime dish art,
the feature stickers, the profile section, and the Arabic page). Nothing in
`landing/` has been changed yet. This is the written design that the
implementation plan will be cut from.

## Goal

Replace the pre-launch waitlist page on launch day, once the apps are live and
everything else is done. A visitor should leave knowing what Molokheya does
(not only that dishes have a price), try it without signing in, and tap through
to install. The page has three jobs at once: convert to installs, show the
product working, and carry the full marketing story.

## Decisions

1. **Direction: the Shopfront.** One neighbourhood shop: striped awning,
   gold-framed sign, anime plates stuck on like window stickers with price
   tags. Chosen over a till-receipt direction and a checked-tablecloth one.
   The aim is a page that does not look like a typical software or AI page.
2. **Brand stays.** Three greens, gold, `#FBF6EF` surface, `#122016` dark, and
   IBM Plex Sans Arabic only (weights 400 to 700). No second typeface. No
   terracotta or berry. The code wins over `docs/BRAND_IDENTITY.md` if they
   disagree.
3. **Dish art is the anime set**, not the flat SVGs that `landing/assets/dishes/`
   holds today. Source: `social/art/anime/*.jpg` (1440 px). Only 11 of the 95
   dishes have anime art, so the page uses those 11 (see Data).
4. **The hero shows the whole product, not only cost.** Headline "Your week of
   dinner, sorted." Six stickers, each carrying one thing the app does: cost per
   serving, plan all 7 days, one shopping list, Arabic and English, free to
   start, and calories and macros (marked Molokheya+). They slap on one after
   another on load, the page's single orchestrated motion. A rolling sign under
   the hero lists the rest.
5. **Sign: the big word follows the language.** English page: "Molokheya" large,
   ملوخية small beneath. Arabic page: ملوخية large, "MOLOKHEYA" small and
   tracked beneath. The sign spans the full width of the hero.
6. **A real, working demo** on the page, no sign-in, no backend:
   - **Profile card** runs the app's own calorie formula (Mifflin-St Jeor,
     activity factors, -400 or +300 goal adjustment, 1,200 and 1,500 safety
     floors, 25/45/30 macro split, dinner share 30%) and shows the same
     breakdown rows as the app.
   - **Preferences** (11 allergies and intolerances, 4 of the 13 dietary
     preferences) rule dishes out of the planner, with the reason shown.
   - **Weekly board** (seven dinner slots) shows cost per serving, calories per
     dish, the week's total in EGP, and how the week's average compares with
     the visitor's dinner share.
7. **Two real pages, same URLs.** `landing/index.html` (English, LTR) and
   `landing/ar/index.html` (Arabic, `<html lang="ar" dir="rtl">`). Canonical,
   hreflang, `og:*` and the sitemap entries stay as they are, so no SEO URL
   changes. Recipe pages, privacy, terms and delete-account are untouched.
8. **Copy rules** (from the brand doc and store listings): no em dashes; "free
   to start", never "free"; never claim there is nothing to install; EGP in
   English, جنيه in Arabic; Western digits in both; Latin runs in Arabic
   (`Molokheya+`, store names) isolated LTR. Arabic page voice is the existing
   Egyptian-dialect site voice. The profile card's Arabic follows the app's own
   strings in `app/lib/l10n/app_ar.arb` (كالوري, الكربوهيدرات, حساسية الحليب,
   نباتي صرف) so demo and app agree.

## Page, top to bottom

| # | Section | Notes |
|---|---|---|
| 1 | Awning and nav | Logo, Features, How it works, Molokheya+, language switch. "Open app" returns here, per the PRE-LAUNCH comment in the current page. |
| 2 | Hero | Full-width sign, headline, lede, App Store and Google Play badges, "Free to start" line, six feature stickers. |
| 3 | Rolling sign | Ten short feature lines. Static wrapped row under reduced motion. |
| 4 | Profile | Molokheya card form, daily target, macros, allergy and diet chips. Marked Molokheya+. |
| 5 | The board | Green band. Planner on a menu board, tray of 11 dishes. |
| 6 | How it works | Three tickets: plan, list, shop. A true sequence, so numbered. |
| 7 | The app | Three phone frames with real screenshots (slots in the mockup). |
| 8 | Molokheya+ | Gold-framed sign, four benefits, optional-upgrade wording. |
| 9 | Close and footer | Closing line, repeat badges, Recipes, Privacy, Terms, Delete account, language. |

## Parts

- `landing/index.html`, `landing/ar/index.html`: rewritten. Each carries its own
  text table; markup mirrors the other.
- `landing/home.css`: rewritten for the Shopfront. `landing/ar/rtl.css` shrinks
  to what logical properties cannot do (marquee direction, no letter-spacing on
  Arabic, LTR isolates).
- `landing/planner.js`: the profile calculation, preference filtering and board.
  No framework, no build step. Reads `landing/assets/planner-data.js`.
- `tools/landing_page/build_data.py`: writes `planner-data.js` from
  `seed/seed_data/meals.json` for the dishes that have anime art: id, English and
  Arabic name, cost per serving (rounded, matching the recipe pages), calories,
  allergen and diet tags. Numbers are generated, never typed, so the page cannot
  drift from the catalog.
- `tools/landing_page/build_images.py`: resizes the anime art to 720 px and
  360 px JPEGs under `landing/assets/anime/`.
- `landing/app.js`: waitlist form and dialog code removed at launch. Analytics
  stay, with `data-cta="app-store"` and `data-cta="play-store"` on the badges.
- Structured data: keep Organization, WebSite, WebApplication. Update the
  description, keep `offers` price 0 with "Free to start. Molokheya+ is an
  optional paid upgrade", add the store URLs as `installUrl` when live. Still no
  `aggregateRating`: there are no reviews to cite.

## Data

The mockup used these 11 dishes, with their real cost per serving: Koshari 21,
Ful Medames 8, Ta'meya 17, Om Ali 14, Stuffed Grape Leaves 17, Molokhia with
Chicken 44, Hawawshi 38, Okra and Beef 46, Fattah 52, Grilled Kofta 54,
Basbousa 9 (EGP). Allergen and diet tags come from the seed data, which derives
them from each recipe's ingredients. Nutrition status in the seed is
"calculated", not "verified", so the demo carries the app's "estimate, not
medical advice" line.

## Behaviour details

- **First paint is complete without JavaScript.** The default card (30-year-old
  woman, 165 cm, 65 kg, light activity, maintain gives 1,884 kcal, 118 g
  protein, 212 g carbs, 63 g fat) and a five-dish board (104 EGP) are rendered
  into the HTML. JavaScript only takes over from there.
- **Input limits match the app:** age 10 to 120, height 100 to 250 cm, weight
  20 to 300 kg. Out of range shows an inline message and leaves the last result.
- **Safety floor:** a result under 1,200 (female) or 1,500 (male) is raised to
  the floor, with the same explanation the app gives.
- **Preferences:** a conflicting dish is greyed with the reason ("Contains
  lactose", "فيه لاكتوز") and is removed from the board if it was on it.
- **Under 18:** the app refuses automatic goal-based calculation for anyone
  under 18, so the demo shows the app's own redirect message ("we recommend
  manual targets and a conversation with a qualified professional") and keeps
  the last result. Ages 10 to 17 are inside the form's limits but never get a
  number.
- **Blocked dishes stay reachable:** a dish ruled out by a preference is marked
  `aria-disabled`, not `disabled`, so keyboard and screen-reader visitors can
  still reach the reason it shows. Clicks on it do nothing.
- **Open app:** the nav carries an "Open app" link to the web app when
  `stores.json` has a `web` URL.
- **Motion:** the sticker slap-on and the rolling sign are transform-only and
  are off under `prefers-reduced-motion`.
- **Arabic:** letter-spacing and capitals are never applied to Arabic text. The
  signed calorie adjustment is LTR-isolated so "+300" cannot become "300+".

## Launch day

Deploy `landing` with `firebase deploy --only hosting:landing`. The
`index.html` no-cache header is already set. Before deploying, confirm:

1. Both store listings are live and both badge URLs resolve. The Play URL is
   `https://play.google.com/store/apps/details?id=com.molokheya.app`. The App
   Store URL is not known yet. A dead store link costs more trust than no link,
   so a badge ships only when its listing is live.
2. Real phone screenshots replace the three slots (`tools/ios_screenshots`).
3. `sitemap.xml` is unchanged (same URLs). Run `tools/recipe_pages/audit.py`.
4. Rollback is the previous Firebase Hosting release.

The waitlist: the page stops collecting it. The Firestore rule and the existing
entries stay until everyone on the list has had their 90 days of Molokheya+
applied, because the offer promised to add them automatically at sign-up.

## Testing

- **Calculator parity:** a Node test reads `app/lib/core/nutrition/nutrition_constants.dart`
  and fails if the activity factors, goal adjustments, floors or macro split
  differ from `planner.js`. Golden cases: the default card above, and a small
  profile that hits the 1,200 floor.
- **Audit:** reuse the Latin-unit check from `tools/recipe_pages/audit.py` on
  `landing/ar/index.html` (no "kcal" or "g" in Arabic).
- **Visual:** Playwright screenshots at 390, 768 and 1280 px, English and
  Arabic, light only, with and without reduced motion. Check no horizontal
  scroll and no clipped sign.
- **Contrast:** run the brand doc's contrast method on cream text over the
  green band, over gold on dark, and over the Arabic small sign.

## Known deviations to resolve in the build

These are in the mockup and need a decision, not silent carry-over:

- **Hard offset shadows** on tags, tiles, buttons and tickets. The brand doc
  specifies soft green-tinted shadows. The hard shadow is the Shopfront's
  character. Keep, or soften.
- **Gold as a fill.** The brand rule: gold is an accent for small marks, never a
  panel, except the paid-tier upsell. Feature tags and selected chips are
  pills. The Google Play button and a selected dish tile are larger gold fills.
- **Gold sheen on the board total.** Resolved in the build: the sheen is the
  Molokheya+ mark and the board total is a free feature, so it is flat gold.
- **Cream body text on the green band** was about 4.4:1, under 4.5 for small
  text. Resolved in the build: small copy on the band is white (4.7:1), cream
  stays for large headings. `tools/landing_page/contrast_check.py` pins it.

## Open questions

1. **Teaser or open calculator?** The profile and calories are Molokheya+ in the
   app. Fully open on the page may weaken the upgrade. Alternative: free
   calorie number, with macros, weekly plan and filters behind a Molokheya+
   lock.
2. **"No card needed"** appears on the Free to start sticker. Confirm it is
   true for both stores before it ships.
3. **The other 84 dishes** have no anime art. Generating them uses Superdesign
   credits. Until then the planner has 11 dishes.
4. **Native Arabic read** of the headline "أكل أسبوعك كله، متظبط." and the
   sticker lines.
5. **OG card** (`assets/og-card.png`) still shows the old look. Refresh to the
   Shopfront sign, or leave.

## Not in this change

Generating the remaining anime dish art, capturing the real screenshots,
removing the waitlist Firestore rule, refreshing the OG card, a blog, or
changes to the web app (PWA) itself.

## Mockups

`2026-10-23-landing-shopfront-mockups/en.html` and `ar.html` are the approved
look and behaviour, as single files. They expect a sibling `anime/` folder with
the 720 px dish JPEGs. They are references, not code to ship: the shipped page
is built from the parts above.
