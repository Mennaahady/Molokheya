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

Two recipes are currently held back: `kahk` and `ghorayebah`. `--check` lists them with
their figures. The fried dishes that used to sit here left once `consumed_fraction` was
written into the seed data, because the gate then weighs only the fat that reaches the
plate.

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

## Publishing to Instagram

`publish.py` carries the rendered carousels to **@Molokheya.eg** through Meta's official
Content Publishing API. Nothing here drives a browser, logs into anything, or touches an
account that is not Molokheya's own.

```bash
python social/publish.py plan --count 7 --lang ar   # pick, render, caption, schedule
python social/publish.py review                     # writes out/review.html
python social/publish.py approve --all              # or: approve <post-id>
python social/publish.py stage                      # PNG -> JPEG, ready to deploy
npx firebase-tools deploy --only hosting:media      # Meta fetches the slides from here
python social/publish.py publish                    # says what it would post
python social/publish.py publish --live             # posts it
```

`status` shows the queue, `doctor` proves the credentials work, `unapprove` sends a post
back to draft.

`review` writes `out/review.html`, where each thumbnail links to the slide at full size.
`review --inline` writes `out/review-inline.html` instead, with the slides embedded, which
is one portable file to send to someone who does not have the repo.

**A draft is never published.** `publish` only looks at posts a human moved to `approved`,
and even then prints what it would do unless it is given `--live`. The approval step is the
reason the file exists rather than a formality on the way to posting: an unreviewed bot on
the brand account is one bad recipe away from an apology.

The queue lives in `social/queue.json` and is committed, so what went out and when is part
of the history rather than something on one laptop.

### What the API insists on

- **A professional account** (Business or Creator) connected to a Facebook Page.
- **JPEG only.** `stage` converts the rendered PNGs at quality 92, which is visually
  lossless on flat colour and text.
- **A public URL.** Meta fetches every slide itself, so the staged files must be deployed
  before publishing. The `media` hosting target exists for this, and `publish` checks each
  URL with a HEAD request first, because an undeployed slide otherwise fails deep in the
  flow with an error that does not say which one was missing.
- **Ten children to a carousel.** Four slides a post leaves room.
- **A quota** of API-published posts in a rolling 24 hours. `doctor` prints how much of it
  is used.

Instagram builds a carousel container asynchronously, so `publish` polls `status_code`
until it reads `FINISHED` before it calls `media_publish`.

### Credentials

Copy `.env.example` to `.env` and fill it in. `.env` is gitignored, and nothing in this
directory prints a token, including inside an error message.

| Variable | What it is |
|---|---|
| `IG_USER_ID` | The account's numeric id, not the handle |
| `IG_ACCESS_TOKEN` | Long-lived Instagram token, about 60 days |
| `MEDIA_BASE_URL` | Where the staged JPEGs are served from |
| `IG_API_VERSION` | Only to move off the version pinned in `publish.py` |

Scopes: `instagram_business_basic` and `instagram_business_content_publish`.

A long-lived token expires in roughly 60 days. `doctor` fails plainly when it has, which is
the point at which to refresh it.

### One-time setup

The `media` hosting target is configured but its site does not exist yet:

```bash
npx firebase-tools hosting:sites:create molokheya-media
```

The slides are served `noindex`: they are Instagram's copy of the cards, not pages meant to
rank, and the landing page is the thing that should show up in a search result.

Once a post is live, Instagram serves its own copy of the images, so an old folder under
`out/media/` can be deleted without touching the post.

### Posting times

The default slot is 20:00 local, one post a day. That is an assumption about Egyptian
evenings, not a measurement: the market study has the platform split, not the hour. Replace
it from Instagram Insights once the account has three or four weeks of its own data, and
pass `--slots 13:00,20:00` meanwhile.

Posts default to Arabic. The app's interface is English by decision, but the people this
account reaches are searching and scrolling in Egyptian Arabic. `--lang alternate` mixes
the two.

### Facebook

Facebook is 2.6x Instagram in Egypt, and its largest cohort is much closer to the person
actually planning a household's week. Instagram is built here first because it is what was
asked for, not because it is the bigger channel. Page posting runs through the same Graph
API and is the obvious next thing to add.

## Brand cards for the account

`promo_cards.py` draws posts about Molokheya rather than posts about a dish. The
recipe carousels give the catalogue away on purpose; these introduce the brand
while there is still nothing to install.

```bash
python social/promo_cards.py --check                    # glyph coverage, renders nothing
python social/promo_cards.py --card name --lang both    # white and gold, the default
python social/promo_cards.py --card dish --theme green  # the alternate theme
```

Output lands in `social/out/promo/<theme>/<lang>/<card>/`, beside a `caption.txt`.

**The feed is white and gold.** Decided 2026-09-20 with both themes rendered side
by side. Green is kept for stories and a launch moment, and the two do not mix in
one grid: they are strong enough separately that alternating them reads as two
accounts rather than one with range.

**Gold cannot carry text on white.** `#F4C542` on white is about 1.7:1 against a
4.5 floor. The white theme makes gold dominate as fill instead, with near-black
type on top at roughly 9:1, which is better contrast than the green theme
manages. Small text that gold cannot carry uses `#1C7A43`.

**Nothing carries an install call to action.** The app is not launched. Cards end
on "follow along" rather than a link in bio.

### Where things live

| File | Holds |
|---|---|
| `promo_cards.py` | The renderer, the glyph gate, the theme flag |
| `promo_copy.py` | Copy for the ten statement posts |
| `promo_posters.py` | Copy for the ten posts with layouts of their own |
| `promo_layouts.py` | The ten compositions, and both palettes |

Copy sits apart from drawing because it gets argued with far more often than the
layout does. Adding a post is usually a copy edit and nothing else.

### The same two gates, plus one

Glyph coverage and the nutrition gate both still apply, and `--check` walks every
string on every card across all four weights. It has to include anything a layout
draws directly rather than through a copy field: the pull quote's quotation marks
were missed on the first pass, and that is exactly the character that ships as an
empty box unnoticed.

**Keep harakat off the cards.** The reshaper preserves them and at display size a
mark collides with the letter under it. `مجانًا` rendered as something reading
`مجائا`, which is a different word. Captions are set by the platform's own text
engine and keep theirs.
