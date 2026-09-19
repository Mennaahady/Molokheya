# Molokheya — Brand Identity Reference

This is the source-of-truth summary for Molokheya's visual identity, plus the exact files that hold it in code. Hand this whole file to another Claude session to work on UI/identity — it's self-contained.

## Important: iOS and Android share one file

Molokheya's app is built with **Flutter**, a single codebase that renders natively on both iOS and Android. There is no separate iOS theme file and Android theme file — **one Dart file controls color/typography/shape for both platforms simultaneously**:

- **App (iOS + Android)**: [`app/lib/core/theme/app_theme.dart`](../app/lib/core/theme/app_theme.dart)
- **Website**: [`landing/index.html`](../landing/index.html) — colors are CSS custom properties in the `:root` block near the top of the `<style>` section (around line 23)

Editing `app_theme.dart` changes the look on both iOS and Android at once. There's no third file to find.

## Color palette

The app and website share the exact same hex values — one palette, two files.

| Name | Hex | Role |
|---|---|---|
| Primary green | `#1E8449` | Hero/brand color — app bars, gradients, primary buttons, icons. Fills and non-text only |
| Green text | `#1C7A43` | **Text-only variant.** Anything green set as TEXT on a light surface uses this, never the primary |
| Secondary green | `#2F6B3A` | Secondary accent — used often (FAB, highlights, side-dish category accent) |
| Accent gold | `#F4C542` | Sparing accent only, never large fills — Molokheya+ badge, breakfast category accent, CTA highlights |
| Cream | `#FFF8EE` | Background surface (both light backgrounds) |
| Dark | `#122016` | Deep text/background contrast color, gradient endpoints |
| Terracotta | `#B5502E` | Soup/stew category accent (warm, food-adjacent) |
| Berry | `#B5335C` | Dessert category accent (dusty rose/berry) |
| Flag red | `#CE1126` | Errors/warnings only — taken from the Egyptian flag, not a general accent |
| Blue | `#1C6EA4` | Defined on the website (`--blue`) but currently unused — reserved, not wired to anything yet |

Design intent (from the in-code comments): a **confident, vivid palette** — a bright emerald green as the hero color, chosen for distinctive on-screen presence and to stand apart from competitors trading on a similar deep forest green; gold reserved for small sparing accents rather than big fills.

> **Note:** the hero green moved from `#1E4D2B` (deep forest) to `#1E8449` (bright emerald) in September 2026, a deliberate reversal of the earlier "deep, not vegetable-green" direction. Differentiation from copycat competitors was the driver. Gold-as-accent-only, Cairo typography and the rounded/soft-elevation shape language are unchanged.

### The two greens

`#1E8449` scores **4.47:1** on the cream background, just under the 4.5 AA
floor for small text. So the palette carries a second, slightly darker green
used *only* for type on light surfaces:

- **Fills, gradients, app bars, icons** keep `#1E8449`. Icons are non-text and
  need only 3.0:1, which it clears.
- **Text on cream or white** uses `#1C7A43` (5.09:1).

Both sides implement this: `--green-text` in `landing/index.html` and
`legal.css`, `AppTheme.greenText` in the app. Adding green text anywhere
should use the text variant, or it will fail AA.

## Typography

- **Cairo** (Google Fonts) everywhere, both app and website — full Arabic + Latin support, chosen specifically so the app reads as bilingual-native rather than a Latin app with Arabic bolted on.
- Weights actually loaded on the website: 400, 600, 700, 800.
- In the app: `GoogleFonts.cairoTextTheme()` applied as the base Material text theme, with `GoogleFonts.cairo()` used directly for the app bar title (700 weight, 20px).
- **Cairo only.** The app briefly used `GoogleFonts.changa` for the Featured heading and the roulette labels; both were removed on 2026-09-19. Nothing else should introduce a second family.
- Headings carry real weight rather than Material's default medium, so a screen title does not read the same as its body copy: headlines w800, titles w700, body at 1.5 line height. Defined centrally in `app_theme.dart`'s text theme.

## Shape and elevation

- Card corner radius: **20px** (`AppTheme.cardRadius`)
- Input/chip corner radius: **14px** (`AppTheme.inputRadius`)
- Cards lean rounded with soft elevation (elevation 3, shadow tinted with primary green at 25% opacity) rather than flat or sharp-cornered.
- Material 3 (`useMaterial3: true`) as the base component system.

## Category accent colors (app only — the website has no meal categories)

One green stepped through lightness, not five competing hues. All five share
the primary green's hue (145) and saturation (0.63) and differ only in
lightness, so categories stay tellable apart while reading as one family.

| Category | Color |
|---|---|
| Breakfast | `#1A7440` |
| Main dish | `#176437` |
| Side | `#13532E` |
| Soup/stew | `#0F4225` |
| Dessert | `#0B321C` |

Every tone clears 4.5:1 **both** as a solid fill under white text (the
category buttons) and as text or an icon on cream (the roulette discs, meal
cards, the meal-detail medallion). A category colour is used in both places,
so a tone that only passes one of the two is not usable.

**Changed 2026-09-19.** The previous set was accent gold, primary green,
secondary green, terracotta `#B5502E` and berry `#B5335C`. It read as a
rainbow against the rest of the identity, and putting accent gold on a whole
category contradicted the gold-is-a-small-accent rule below. Terracotta and
berry are no longer used anywhere in the app.

## Iconography

- App icon source: `app/assets/icon/icon.png` (generated into platform icons via `flutter_launcher_icons`).
- Molokheya+ (paid tier) mark: a gold circular "+" badge — see `app/lib/widgets/molokheya_plus_icon.dart`. The convention across the app is *word + gold-circle-plus*, never a standalone "Member" label.
- Meal categories each get a Material icon paired with their accent color (see `app/lib/widgets/category_labels.dart`) rather than custom illustration — breakfast/main-dish/side/soup/dessert.

---

## Prompt for a Claude design session

Paste the block below (plus this whole file) into a new Claude Code conversation to brief it on the identity before asking for UI/design work:

> Molokheya is an Egyptian meal-planning app (free tier + a paid "Molokheya+" tier) built in Flutter, deployed to iOS, Android, and web. The brand identity leads with a bright, confident emerald green chosen to be distinctive and hard to mistake for a competitor, with gold used only as a sparing accent (badges, small highlights) and never as a large fill. Typography is Cairo everywhere (app and website), chosen for full native-quality Arabic + Latin support since the app is bilingual, not translated-as-an-afterthought.
>
> The existing palette (already shared identically between the app and the marketing website) is: primary green `#1E8449`, secondary green `#2F6B3A`, accent gold `#F4C542`, cream `#FFF8EE` (background), dark `#122016` (deep contrast/text), terracotta `#B5502E` and berry `#B5335C` (used as meal-category accents), and flag red `#CE1126` reserved strictly for errors/warnings (pulled from the Egyptian flag, not a general-purpose color).
>
> UI shape language: rounded cards (20px radius) and inputs (14px radius), soft elevation with a green-tinted shadow rather than flat/sharp edges, Material 3 as the component base on the app side.
>
> Because this is a single Flutter codebase, iOS and Android share one theme file (`app/lib/core/theme/app_theme.dart`) — there is no separate native styling to reconcile. The website (`landing/index.html`) is a self-contained static HTML file with the same palette as CSS custom properties.
>
> When proposing changes, keep: the bright-emerald hero green, gold as accent-only, Cairo typography, and the rounded/soft-elevation shape language — unless I explicitly ask you to change the brand direction itself rather than execute within it.

---

*Generated from the current state of `app/lib/core/theme/app_theme.dart` and `landing/index.html`. If either file changes, re-generate this doc rather than hand-editing it out of sync.*
