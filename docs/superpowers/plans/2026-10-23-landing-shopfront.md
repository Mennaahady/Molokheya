# Shopfront Landing Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the pre-launch waitlist homepage (English and Arabic) with the Shopfront page: feature stickers, a working calorie profile with preferences, and a cost-per-serving weekly board.

**Architecture:** Both pages are generated from one HTML template and two text tables, the way `tools/recipe_pages/generate.py` already generates the recipe pages. The calorie formula, preference rules and board maths live in one pure file, `landing/calc.js`, used by the browser and by the Python page generator (through Node) so the pre-rendered first paint cannot disagree with the live widget. Dish data is generated from the seed catalog, never typed.

**Tech Stack:** Static HTML/CSS/vanilla JS on Firebase Hosting target `landing`. Python 3 `unittest` and Pillow for tooling. Node 22 built-in `node --test` for JS. Playwright (Node, global install) for the browser check. No new dependencies, no build step for the site.

**Spec:** `docs/superpowers/specs/2026-10-23-landing-shopfront-design.md`. Reference mockups (look and behaviour, and the source of every string): `docs/superpowers/specs/2026-10-23-landing-shopfront-mockups/en.html` and `ar.html`.

## Global Constraints

- Brand tokens only: `--primary-green #1E8449`, `--green-text #1C7A43`, `--secondary-green #2F6B3A`, `--accent-gold #F4C542`, `--surface #FBF6EF`, `--cream #FFF8EE`, `--dark #122016`, `--flag-red #CE1126` (errors only). No terracotta, no berry.
- One typeface: IBM Plex Sans Arabic, weights 400, 500, 600, 700 (no 800), from Google Fonts as on the live site.
- Copy: no em dashes (U+2014). "Free to start", never "free" alone. EGP in English, جنيه in Arabic. Western digits in both languages. Latin runs in Arabic (`Molokheya+`, store names) are LTR-isolated. Arabic never gets letter-spacing or text-transform.
- Arabic profile-card wording comes from `app/lib/l10n/app_ar.arb` (كالوري, الكربوهيدرات, حساسية الحليب, نباتي صرف and the activity and goal labels). Rest of the Arabic page keeps the Egyptian-dialect voice of the current site.
- Sign: English page "Molokheya" large and ملوخية small. Arabic page ملوخية large and "MOLOKHEYA" small and tracked. Sign spans the hero's full width.
- URLs, canonical, hreflang and `og:*` stay exactly as in the current `landing/index.html` and `landing/ar/index.html`. `landing/sitemap.xml` is not touched.
- Calculator: Mifflin-St Jeor (male +5, female -161); activity factors 1.2, 1.375, 1.55, 1.725, 1.9; goal adjustment lose -400, maintain 0, gain +300; safety floor female 1200, male 1500; macro split protein 25%, fat 30%, carbs 45% at 4, 9, 4 kcal per gram; dinner share 30% of the daily target. Input limits: age 10 to 120 whole years, height 100 to 250 cm, weight 20 to 300 kg.
- Default card: female, 30, 165 cm, 65 kg, light activity, maintain gives 1884 kcal, 118 g protein, 212 g carbs, 63 g fat. Default board: Koshari, Ful Medames, Ta'meya, Om Ali, Molokhia with Chicken = 104 EGP, 629 kcal average.
- Seven dinners maximum on the board. Dishes: the 11 that have art in `social/art/anime/`.
- Motion: the sticker slap-on and the rolling sign are transform-only and off under `prefers-reduced-motion`.
- Shipped site files stay dependency-free. Tests and tools live under `tools/landing_page/`, never under `landing/` (everything in `landing/` is published).

## Review Focus

1. Blank, non-numeric, fractional or out-of-range profile fields show an inline message, keep the last good result, and never print "NaN" (Tasks 2 and 5).
2. A preference that rules out dishes already on the board removes them and renumbers the day labels; un-ticking the preference does not bring them back (Task 5).
3. Arabic bidi: the signed adjustment, percentages and Latin brand runs keep their order (Tasks 3 and 5).
4. `planner-data.js` or an image fails to load: the pre-rendered default stays readable and nothing throws (Task 5).
5. No JavaScript, or reduced motion: stickers visible at rest, ticker static, full default content on screen (Tasks 3 and 4).

## Decisions the spec left open (defaults taken; each is a one-file change)

- Calculator is fully open (as mocked). A teaser would only change `landing/planner.js` and the template's profile block.
- The "No card needed" sticker line is replaced by "upgrade is optional" / "والاشتراك اختياري" until the claim is confirmed. Lives in `texts.py`.
- Board total is flat gold, not the Molokheya+ sheen. Body text on the green band is `#FFFFFF`, not cream, to clear 4.5:1.
- Hard offset shadows and the gold Play button and selected tile stay as mocked; flagged in the spec for Menna's call.
- Support link (mailto plus copy-to-clipboard toast, from the current page) is kept in the footer.

## File Structure

| Path | Responsibility |
|---|---|
| `tools/landing_page/build_data.py` | Seed catalog to `landing/assets/planner-data.js` |
| `tools/landing_page/build_images.py` | Anime art to 720 px and 360 px JPEGs |
| `tools/landing_page/render_defaults.js` | Prints the default card and board as JSON, from `calc.js` |
| `tools/landing_page/texts.py` | English and Arabic copy tables for the page |
| `tools/landing_page/page.html` | The one page template |
| `tools/landing_page/build_pages.py` | Renders both pages, launch gate |
| `tools/landing_page/test_*.py`, `test/*.test.js` | Python and Node tests |
| `tools/landing_page/browser_check.js` | Playwright layout, behaviour and screenshot checks |
| `tools/landing_page/contrast_check.py` | Token contrast pairs |
| `landing/calc.js` | Pure formula, preference and board logic (browser and Node) |
| `landing/planner.js` | DOM wiring for the profile, preferences and board |
| `landing/planner-text-en.js`, `landing/planner-text-ar.js` | Widget strings per language |
| `landing/assets/planner-data.js`, `landing/assets/anime/*` | Generated data and art |
| `landing/home.css`, `landing/ar/rtl.css` | Rewritten styles |
| `landing/index.html`, `landing/ar/index.html` | Generated output, committed |
| `landing/app.js` | Trimmed to CTA tracking and the support-link copy |
| `docs/LANDING_LAUNCH.md` | Launch-day steps |

---

### Task 1: Planner data and dish images

**Files:**
- Create: `tools/landing_page/build_data.py`, `tools/landing_page/build_images.py`
- Create: `tools/landing_page/test_build_data.py`, `tools/landing_page/test_build_images.py`
- Create (generated): `landing/assets/planner-data.js`, `landing/assets/anime/<id>.jpg`, `landing/assets/anime/<id>-360.jpg`

**Interfaces:**
- Produces: `window.PLANNER_DATA = [{id, en, ar, cost, kcal, protein, carbs, fat, tags}]`, sorted by id. `cost`, `kcal`, `protein`, `carbs`, `fat` are `round()`ed ints, `cost` matching the recipe pages' `round(m["cost_per_serving"]["egp"])`. `tags` is a sorted list drawn from `gluten, wheat, lactose, milk, tree_nuts, egg, peanuts, sesame, soy, fish, shellfish, red_meat, poultry, vegan, vegetarian` (from the seed's `contains_*` and `is_vegan`/`is_vegetarian` flags only when true).
- Produces: `planner_rows(meals: list[dict], art_ids: list[str]) -> list[dict]`, `art_ids(anime_dir: str) -> list[str]`, `write_data_js(rows: list[dict], path: str) -> None`, `resize_all(src_dir: str, dst_dir: str, widths: tuple = (720, 360)) -> list[str]`.
- Consumes: `generate.MEALS` from `tools/recipe_pages/generate.py` (import by adding `tools/recipe_pages` to `sys.path`; it already filters to complete cost and nutrition data and reads seeds from `git show HEAD`).

- [ ] **Step 1: Write failing tests** in `test_build_data.py`: `test_values_match_recipe_pages` (every row's `cost` equals `round(cost_per_serving.egp)` and `kcal` equals `round(calories)` for the same meal); `test_pinned_values` (koshari cost 21, kcal 717, tags exactly `["gluten","vegan","vegetarian","wheat"]`; molokhia_chicken cost 44, kcal 1155, tags exactly `["lactose","milk","poultry"]`; fattah cost 52; basbousa cost 9); `test_missing_meal_fails_loudly` (an art id with no complete meal raises `ValueError` naming that id); `test_art_ids_come_from_directory` (temp dir with `a.jpg`, `b.jpg`, `notes.txt` gives `["a","b"]`). In `test_build_images.py`: `test_sizes_and_names` (a 1440 px square temp JPEG gives `x.jpg` 720x720 and `x-360.jpg` 360x360, both JPEG).
- [ ] **Step 2: Run** `python3 -m unittest discover -s tools/landing_page -p "test_build_*.py"`. Expected: FAIL, modules missing.
- [ ] **Step 3: Implement** the four functions above plus `main()` in each script (data: writes `landing/assets/planner-data.js` for the ids in `social/art/anime`; images: `social/art/anime` to `landing/assets/anime`). Use `json.dumps(rows, ensure_ascii=False, sort_keys=True)` so output is deterministic; Pillow with `quality=82, optimize=True, progressive=True`, LANCZOS.
- [ ] **Step 4: Run** the tests again. Expected: PASS. Then run both `main()`s; expect 11 rows and 22 JPEGs.
- [ ] **Step 5: Commit**

```bash
git add tools/landing_page landing/assets/planner-data.js landing/assets/anime
git commit -m "Generate the landing planner data and anime dish images"
```

### Task 2: Calculator, preference and board logic

**Files:**
- Create: `landing/calc.js`
- Test: `tools/landing_page/test/calc.test.js`, `tools/landing_page/test/parity.test.js`

**Interfaces:**
- Produces (UMD style: sets `window.MolokheyaCalc` in a browser, `module.exports` in Node):
  - `CONSTANTS`, `ALLERGY_KEYS` (`lactose, milk, gluten, wheat, egg, peanuts, tree_nuts, sesame, soy, fish, shellfish`), `DIET_KEYS` (`vegetarian, vegan, no_red, no_poultry`), `MAX_DINNERS = 7`, `DEFAULT_PROFILE`, `DEFAULT_PICKED` (the five default dishes, in order).
  - `calculateTarget(profile) -> {ok:true, rmr, tdee, adj, raw, floor, below, final, proteinG, carbsG, fatG} | {ok:false, field:'age'|'height'|'weight'}` where `profile = {sex:'f'|'m', age, heightCm, weightKg, activity:'sedentary'|'light'|'moderate'|'very'|'extreme', goal:'lose'|'keep'|'gain'}`. Numbers unrounded. Fields are checked in the order age, height, weight; `age` must satisfy `Number.isInteger`.
  - `blockReason(dish, prefs) -> {kind:'allergy'|'diet', key} | null`, `prefs = {allergies:{[key]:true}, diets:{[key]:true}}`. Order: allergies in `ALLERGY_KEYS` order, then `vegan`, `vegetarian`, `no_red`, `no_poultry`. A dish is `{id, tags}`.
  - `summarizeBoard(dishes, pickedIds, targetKcal) -> {count, totalEgp, avgEgp, avgKcal, dinnerKcal}`; `avgEgp` and `avgKcal` are `null` when empty; `dinnerKcal` is `targetKcal * 0.30`, or `null` when `targetKcal` is `null`.

- [ ] **Step 1: Write failing tests.** `calc.test.js` (load real dishes by evaluating `landing/assets/planner-data.js` in a `vm` context): `default card gives 1884/118/212/63` (rounded), `male default gives 2112`, `lose is 400 below and gain 300 above default` (1484 and 2184), `female floor` (45 kg, 150 cm, 40, sedentary, lose: `below` true, `final` 1200), `male floor` (same body, male: `final` 1500), `field order and limits` (age 9, 121 and 30.5; height 99, 251; weight 19, 301 each `{ok:false, field}`, and the boundary values 10, 120, 100, 250, 20, 300 are ok), `non-numbers` (`NaN`, `undefined`, `''` for each field give `{ok:false}` for that field, covering Review Focus 1), `blockReason` cases (om_ali with lactose and milk both set returns `lactose`; vegan blocks om_ali, not koshari; vegetarian blocks molokhia_chicken; no_red blocks fattah; no_poultry blocks molokhia_chicken; no prefs returns null), `summarizeBoard default` (count 5, total 104, avgEgp 20.8, round(avgKcal) 629, dinnerKcal about 565.2) and `empty board with and without target`. `parity.test.js` regex-reads `app/lib/core/nutrition/nutrition_constants.dart` and asserts every constant in the Global Constraints calculator line equals the one in `CONSTANTS` (activity factors, goal kcal, floors, macro percents, kcal per gram, `'dinner': 0.30`).
- [ ] **Step 2: Run** `node --test "tools/landing_page/test/*.test.js"`. Expected: FAIL, `landing/calc.js` missing.
- [ ] **Step 3: Implement** `landing/calc.js` to the interface above, no DOM access, no dependencies.
- [ ] **Step 4: Run** the same command. Expected: all pass.
- [ ] **Step 5: Commit**

```bash
git add landing/calc.js tools/landing_page/test
git commit -m "Add the landing calculator with parity tests against the app's constants"
```

### Task 3: Page template, text tables and generator

**Files:**
- Create: `tools/landing_page/texts.py`, `tools/landing_page/page.html`, `tools/landing_page/build_pages.py`, `tools/landing_page/render_defaults.js`, `tools/landing_page/test_pages.py`
- Create: `landing/planner-text-en.js`, `landing/planner-text-ar.js`
- Modify (generated): `landing/index.html`, `landing/ar/index.html`

**Interfaces:**
- Consumes: `landing/calc.js` (`DEFAULT_PROFILE`, `DEFAULT_PICKED`, `calculateTarget`, `summarizeBoard`), `landing/assets/planner-data.js`.
- Produces: `render_defaults.js` prints JSON `{target:{rmr,tdee,adj,final,proteinG,carbsG,fatG}, board:{count,totalEgp,avgEgp,avgKcal,dinnerKcal}}`. `texts.TEXT: dict[str, dict[str, str]]` keyed `'en'` and `'ar'`. `build_pages.render(template: str, values: dict) -> str` replaces `{{key}}` and raises `KeyError` for a missing key. `build_pages.build(lang: str, stores: dict, defaults: dict) -> str` where `stores = {'play': str|None, 'app_store': str|None}`. `main()` writes `landing/index.html` and `landing/ar/index.html`.
- Page element ids that Task 5 relies on: `pform age height weight activity perr kcal rest act adj final gP gC gF floor allergies diets rows count avg total fit tray`; radio names `sex` and `goal`; sign spans `big`/`small` with `latin`/`arabic`; stickers `.sticker` with `--r` and `--i` inline variables; support link `id="support-link"` and `id="toast"`.

- [ ] **Step 1: Write failing tests** in `test_pages.py` (build both languages with `stores={'play': 'https://play.google.com/store/apps/details?id=com.molokheya.app', 'app_store': None}`): `one_h1_each`; `canonical_and_hreflang_unchanged` (EN canonical `https://molokheya-app.com/`, AR `https://molokheya-app.com/ar/`, both carry the three hreflang links currently in the live pages); `sign_big_word_follows_language` (EN contains `class="big latin"` and `class="small arabic"`, AR contains `class="big arabic"` and `class="small latin"`); `no_em_dash`; `arabic_is_rtl` (`<html lang="ar" dir="rtl">`); `arabic_has_no_latin_units` (after stripping `script`, `style` and JSON-LD, no `kcal` or `EGP`); `defaults_pre_rendered` (both pages contain `1,884` and `104` as Western digits, no JavaScript needed); `no_waitlist_or_firebase` (no `waitlist`, `firebasejs`); `free_always_free_to_start` (EN: every case-insensitive `free` is followed by ` to start`); `play_badge_only_when_configured` (Play anchor with `data-cta="play-store"` present, no App Store anchor, both pages); `json_ld` (parses, has `WebApplication` with `offers.price` `"0"`, no `aggregateRating`, and `installUrl` equal to the Play URL when only Play is configured); `arabic_latin_runs_isolated` (on the Arabic page every `Molokheya+` sits inside an element with class `ltr`); `missing_key_raises` for `render`. Add `test_noscript_complete` (default board rows and profile numbers are in the HTML, covering Review Focus 5).
- [ ] **Step 2: Run** `python3 -m unittest discover -s tools/landing_page -p "test_*.py"` (add an empty `tools/landing_page/__init__.py` if import needs it). Expected: FAIL.
- [ ] **Step 3: Implement.** Port the mockups' markup into `page.html` with `{{key}}` placeholders and every string into `texts.py` (English from `en.html`, Arabic from `ar.html`, with the sticker line change from the Decisions section). Keep the current pages' head: title, description, canonical, hreflang, `og:*`, `twitter:*`, favicon, `theme-color`, the GA4 snippet with id `G-KWGSL5C8GG`, and JSON-LD (Organization, WebSite, WebApplication, `offers.price` "0", description updated). Add the footer Support link and toast from the current page. Pre-render the profile numbers, macro bars and five board rows from `render_defaults.js` (called with `subprocess`), and the 11 tray tiles and chips from `planner-data.js`. Load order at the end of body: `assets/planner-data.js`, `calc.js`, `planner-text-<lang>.js`, `planner.js`, `app.js`. Copy `planner-text-*.js` from the mockups' inline `T` tables (`window.PLANNER_TEXT = {...}`).
- [ ] **Step 4: Run** the tests. Expected: PASS. Then `python3 tools/landing_page/build_pages.py` and confirm both files changed.
- [ ] **Step 5: Commit**

```bash
git add tools/landing_page landing/planner-text-en.js landing/planner-text-ar.js landing/index.html landing/ar/index.html
git commit -m "Generate the Shopfront pages in English and Arabic from one template"
```

### Task 4: Styles, layout checks and contrast

**Files:**
- Modify: `landing/home.css` (rewrite), `landing/ar/rtl.css` (rewrite)
- Create: `tools/landing_page/browser_check.js`, `tools/landing_page/contrast_check.py`
- Modify: `.gitignore` (add `tools/landing_page/out/`)

**Interfaces:**
- Consumes: the page structure and class names produced by Task 3.
- Produces: `node tools/landing_page/browser_check.js` (run as `NODE_PATH=$(npm root -g) node tools/landing_page/browser_check.js`, one-time `npm i -g playwright` elsewhere): serves `landing/` on a local port with a tiny `http` server, loads `/` and `/ar/` at 390, 768 and 1280 px, exits non-zero on any failed check, writes screenshots to `tools/landing_page/out/`. `contrast_check.py`: `ratio(fg: str, bg: str) -> float` and a table of (text colour, background, size class) pairs.

- [ ] **Step 1: Write failing checks.** In `browser_check.js`: `no horizontal scroll` (`document.documentElement.scrollWidth <= innerWidth`) for all six page and width combinations; `sign inside viewport` (`.signboard` bounding rect within 0..innerWidth); `tags not clipped` (every `.tagp` has `scrollWidth <= clientWidth`); `arabic letters not spaced` (on the Arabic page, computed `letter-spacing` of `.eyebrow`, `.hero h1` and `.ticket .top` is `normal` or `0px`, and `.small.latin` keeps its spacing); `reduced motion` (with `reducedMotion: 'reduce'`, `.track` computed `animation-name` is `none`, and the first sticker is visible with no transform animation); `no-JS content` (with JavaScript disabled the profile card shows `1,884` and the board shows `104`). In `contrast_check.py` a `unittest` asserting, for the pairs in use: `--dark` on `--surface`, `#FFFFFF` on `--primary-green` (small text, at least 4.5), `--green-text` on `--surface`, `--accent-gold` on `--dark`, `--dark` on `--accent-gold`, `--flag-red` on `--cream`, and cream on `--primary-green` only for large or bold text (at least 3.0).
- [ ] **Step 2: Run** `NODE_PATH=$(npm root -g) node tools/landing_page/browser_check.js` and `python3 tools/landing_page/contrast_check.py`. Expected: layout checks FAIL (old CSS); contrast PASS only once the `#FFFFFF` rule is encoded.
- [ ] **Step 3: Rewrite `landing/home.css` and `landing/ar/rtl.css`** from the mockups' `<style>` block, split so the RTL file holds only: marquee direction (`roll-rtl`), no letter-spacing or text-transform on Arabic, `.ltr` isolation, and anything logical properties cannot express. Use logical properties (`inset-inline-start`, `margin-inline`, `padding-inline`) in `home.css`. Apply the Decisions section (flat gold board total, white body text on the green band). Link `home.css` from both pages and `rtl.css` from the Arabic page only (Task 3's template already emits the links).
- [ ] **Step 4: Run** both checks. Expected: all pass. Open the `out/` screenshots for a human look at 390 px and 1280 px, English and Arabic.
- [ ] **Step 5: Commit**

```bash
git add landing/home.css landing/ar/rtl.css tools/landing_page/browser_check.js tools/landing_page/contrast_check.py .gitignore
git commit -m "Style the Shopfront page, with layout and contrast checks"
```

### Task 5: Planner wiring

**Files:**
- Create: `landing/planner.js`
- Modify: `tools/landing_page/browser_check.js` (add behaviour checks)

**Interfaces:**
- Consumes: `window.MolokheyaCalc` (Task 2), `window.PLANNER_DATA` (Task 1), `window.PLANNER_TEXT` (Task 3: `dishes`, `days`, `allergies`, `nouns`, `diets`, `kcal`, `g`, `count(n)`, `avg(x)`, `empty`, `contains(key)`, `notVegan`, `notVeg`, `red`, `poultry`, `errAge`, `errH`, `errW`, `floor(n)`, `fit(d,a)`), and the element ids listed in Task 3.
- Produces: no exports. On load it enhances the pre-rendered page; with `window.PLANNER_DATA` or `MolokheyaCalc` missing it returns without touching the DOM.

- [ ] **Step 1: Write failing checks** (extend `browser_check.js`, both languages): `default matches pre-render` (after load `#kcal` is `1,884`, `#total` is `104`); `lactose chip` (click the first allergy chip: the `om_ali` tile is disabled and shows the language's reason, the board shows 3 dinners and `#total` 46, covering Review Focus 2 for the removal half); `unticking does not restore` (untick the chip: the tile is enabled again, the board still has 3 dinners, and day labels read Sat, Sun, Mon in English and السبت, الأحد, الاثنين in Arabic); `invalid age keeps last result` (set `#age` to `9`: `#perr` has text, `#kcal` still `1,884`; set `30.5` and blank, same; no element text contains `NaN`); `seven dinner cap` (click tiles until 7 picked, the eighth click changes nothing); `floor message` (45 kg, 150 cm, age 40, sedentary, lose shows `#floor` visible and `#kcal` `1,200`); `arabic bidi` (on the Arabic page `#adj` text starts with U+2066 and ends with U+2069 plus unit); `data missing` (abort the request for `planner-data.js`: page still shows `1,884` and `104`, and no `pageerror` fires, covering Review Focus 4).
- [ ] **Step 2: Run** the browser check. Expected: new checks FAIL.
- [ ] **Step 3: Implement `landing/planner.js`** as a classic IIFE using `calculateTarget`, `blockReason`, `summarizeBoard` for all logic; it owns only DOM reads, writes and events. Read inputs with `Number(el.value)` so blank becomes 0 and is rejected by the calculator. A picked dish that becomes blocked is dropped from the board; days are labelled by position. Wrap the signed adjustment in `⁦ ... ⁩`.
- [ ] **Step 4: Run** the browser check. Expected: all pass.
- [ ] **Step 5: Commit**

```bash
git add landing/planner.js tools/landing_page/browser_check.js
git commit -m "Wire the landing profile, preferences and weekly board"
```

### Task 6: Trim app.js

**Files:**
- Modify: `landing/app.js`
- Modify: `tools/landing_page/browser_check.js`

**Interfaces:**
- Consumes: markup from Task 3 (`[data-cta]` elements, `#support-link`, `#toast`).
- Produces: `landing/app.js` keeping only (a) `gtag('event', 'open_app_click', { placement })` on every `[data-cta]` click, and (b) the support-link copy to clipboard with the toast (address `support@molokheya-app.com`). Removed: the Firebase imports, waitlist form and dialog, dish rotator, reveal and nav observers.

- [ ] **Step 1: Write failing checks:** `no firebase request` (no network request to `gstatic.com/firebasejs` on either page); `cta tracking` (with a stub `gtag`, clicking the Play badge records `open_app_click` with placement `play-store`); `support copy` (clicking `#support-link` shows `#toast` containing the address); `no console errors` on both pages.
- [ ] **Step 2: Run** the browser check. Expected: FAIL (old app.js still loads Firebase and queries missing elements).
- [ ] **Step 3: Rewrite `landing/app.js`** to the behaviour above. Keep the file's header comment style; update it to say the waitlist was removed at launch and that the Firestore rule and entries remain until every 90-day grant is applied.
- [ ] **Step 4: Run** the browser check. Expected: all pass.
- [ ] **Step 5: Commit**

```bash
git add landing/app.js tools/landing_page/browser_check.js
git commit -m "Trim landing app.js to analytics and the support link"
```

### Task 7: Launch gate, real screenshots and launch doc

**Files:**
- Modify: `tools/landing_page/build_pages.py`, `tools/landing_page/page.html`, `tools/landing_page/test_pages.py`
- Create: `tools/landing_page/stores.json`, `docs/LANDING_LAUNCH.md`
- Modify: `docs/superpowers/specs/2026-10-23-landing-shopfront-design.md` (tool paths now `tools/landing_page/`, `landing_planner` becomes `landing_page`; mark the Known deviations the plan resolved)

**Interfaces:**
- Produces: `check_launch(stores: dict, landing_dir: str) -> list[str]` returning one problem string per issue (store URL null, or `assets/screens/plan.jpg`, `list.jpg`, `recipe.jpg` missing). `python3 tools/landing_page/build_pages.py --launch` exits non-zero and prints the problems when the list is non-empty. `stores.json` starts as `{"play": "https://play.google.com/store/apps/details?id=com.molokheya.app", "app_store": null}`. When all three screen files exist the phone frames render them as `<img>`; otherwise the mock screens from the mockups.

- [ ] **Step 1: Write failing tests:** `launch_blocked_without_app_store` (null `app_store` gives a problem naming it); `launch_blocked_without_screens` (empty temp `landing_dir` lists all three files); `launch_passes_when_complete` (both URLs set and three files present gives `[]`); `real_screens_replace_mock` (with the three files present the built HTML references `assets/screens/plan.jpg` and contains no mock-screen markup; without them it contains the mock markup).
- [ ] **Step 2: Run** `python3 -m unittest discover -s tools/landing_page -p "test_*.py"`. Expected: FAIL.
- [ ] **Step 3: Implement** `check_launch`, the `--launch` flag and the screens switch. Write `docs/LANDING_LAUNCH.md`: the Global Constraints check list, `python3 tools/landing_page/build_pages.py --launch`, `NODE_PATH=$(npm root -g) node tools/landing_page/browser_check.js`, `firebase deploy --only hosting:landing`, rollback via the previous Firebase Hosting release, and the waitlist note (rule and entries stay until every 90-day grant is applied). Update the spec as listed.
- [ ] **Step 4: Run** the full suite: `python3 -m unittest discover -s tools/landing_page -p "test_*.py"`, `node --test "tools/landing_page/test/*.test.js"`, the browser check, `python3 tools/recipe_pages/audit.py`. Expected: all pass, and `build_pages.py --launch` fails today with the App Store and screenshots problems (correct until launch).
- [ ] **Step 5: Commit**

```bash
git add tools/landing_page docs/LANDING_LAUNCH.md docs/superpowers/specs/2026-10-23-landing-shopfront-design.md
git commit -m "Add the landing launch gate and launch-day doc"
```
