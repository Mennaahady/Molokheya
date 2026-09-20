# Molokheya social cards

Generates branded social carousels from the recipe data in `seed/seed_data/`.
That data is the only source of truth, so a card can never disagree with the app.

## Setup

```bash
pip install -r social/requirements.txt
```

The typeface is IBM Plex Sans Arabic, read straight from `app/assets/fonts/`, the same
files the Flutter app bundles. No second copy lives here, so the cards cannot drift
away from the product the day someone changes the font again. There is no 800 weight:
a request for one snaps down to Bold.

## Use

```bash
python social/render_cards.py --check              # font coverage, renders nothing
python social/render_cards.py --week --lang both   # 7 recipes across categories
python social/render_cards.py --meal koshari --lang ar
python social/render_cards.py --all --lang en      # all 95
```

Output lands in `social/out/<lang>/<meal_id>/`, four PNGs per recipe, plus a
`_contact-sheet.png` per language for reviewing a batch at a glance. The whole
catalog in both languages is 760 slides and takes about two minutes.

`--week` is random but `--seed N` makes it reproducible, so a chosen week can be
re-rendered after a copy tweak without the lineup changing underneath you.

## The four slides

| Slide | Holds |
|---|---|
| 1 cover | Dish name in both scripts, category, total time, servings, calories, cost |
| 2 ingredients | Full list with quantities, scaled to the default servings |
| 3 nutrition | Calories, macro split by calorie contribution, cost per serving, dietary chips |
| 4 cta | Brand mark and the call to action |

**The cooking method is deliberately absent.** Ingredients and macros are the hook;
the method is what the app is for. Putting the steps on a card gives away the
catalog and removes the reason to install.

## Two things that will bite you

**Arabic shaping.** Pillow here has no raqm, so `brand.shape()` does the contextual
forms and bidi reordering itself before anything reaches `ImageDraw.text`. Every
string must go through it. Skipping it produces disconnected, reversed Arabic.

**Fonts differ in presentation-form coverage.** Cairo, the previous typeface, shipped
initial, medial and final forms but no isolated ones, so a default-configured reshaper
emitted codepoints it lacked and Pillow silently drew empty boxes. IBM Plex Sans Arabic
carries 336 forms and covers everything we draw, but `use_unshaped_instead_of_isolated`
stays on as the safer default.

Boxes on a published card cannot be taken back, so **run `--check` before any batch**.
It walks every meal name, ingredient name and UI string in both languages and fails
loudly if a single codepoint is uncovered.

## The nutrition gate

Recipes listing a cup or more of cooking fat do not render, because their calorie
figure counts the whole amount. Ta'meya reads 1304 kcal a serving off 436 g of
frying oil scored in full, when food absorbs only 10 to 15 percent of a frying bath.
A card puts that number in front of strangers who will check it.

Six recipes are currently held back: `taameya`, `zalabya`, `balah_el_sham`, `kahk`,
`ghorayebah`, `koshari`. `--check` lists them with their figures.

The rule cannot tell a frying bath from a genuinely fat-rich dough, so baked goods
land here too. `kahk` and `ghorayebah` are probably fine, since that butter is in the
dough and gets eaten. Once a figure has been verified by hand, add the id to
`REVIEWED_FAT_OK` in `render_cards.py` with a note saying why, and it renders again.

`--include-unverified` overrides the gate for a one-off render. Don't use it for
anything you are about to publish.

## Adding a language or changing copy

All user-facing strings live in the `L10N` dict at the top of `render_cards.py`.
Set `rtl` and every slide mirrors: alignment, column order, the stat strip order and
the macro bar direction all follow from it.

House copy rules carry over from the landing page: no em dashes, "free to start"
rather than "free", and never claim there is nothing to install.

## Palette

`brand.py` mirrors the code, not `docs/BRAND_IDENTITY.md`, which lags behind it. Green as *text* on a light surface uses
`GREEN_TEXT` (#1C7A43), not `PRIMARY` (#1E8449), which scores 4.47 on cream and misses
the 4.5 AA floor. Fills, gradients and icons keep `PRIMARY`. Gold is a small accent,
never a large fill. If the brand doc changes, change `brand.py` to match rather than
letting them drift.
