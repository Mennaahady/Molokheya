# Molokheya: brand identity reference

Regenerated 2026-09-20 from `app/lib/core/theme/app_theme.dart`, `app/pubspec.yaml` and
`landing/index.html`. Hand this whole file to another Claude session to work on UI or
identity; it is self-contained.

> **This doc lags the code, and has twice been wrong enough to cause damage.** On
> 2026-09-20 it still said "Cairo only" six commits after the typeface changed, and it
> described a five-tone category ramp that the app had already tried and deleted. A session
> reading it nearly reintroduced five greens to the site on the day the app removed them.
>
> **When this file and the code disagree, the code is right.** Open
> `app/lib/core/theme/app_theme.dart`. Regenerate this doc rather than hand-editing it.

## One file controls iOS and Android

Molokheya is Flutter: one codebase, rendering natively on both. There is no separate iOS
theme and Android theme.

- **App, both platforms:** [`app/lib/core/theme/app_theme.dart`](../app/lib/core/theme/app_theme.dart)
- **Website:** [`landing/index.html`](../landing/index.html), CSS custom properties in the
  `:root` block; and [`landing/legal.css`](../landing/legal.css) for privacy and terms
- **Social cards:** [`social/brand.py`](../social/brand.py), which reads the app's own font
  files rather than keeping a copy

## Colour

| Token | Hex | Role |
|---|---|---|
| `primaryGreen` / `--primary-green` | `#1E8449` | The brand. Fills, gradients, app bars, icons. **Never type on a light surface.** |
| `greenText` / `--green-text` | `#1C7A43` | **Type only.** Green words on a light surface use this. |
| `secondaryGreen` / `--secondary-green` | `#2F6B3A` | Secondary accent |
| `accentGold` / `--accent-gold` | `#F4C542` | The one accent. Small marks only |
| `surfaceLight` / `--surface` | `#FBF6EF` | The light page background |
| `cream` / `--cream` | `#FFF8EE` | **Not a background any more.** See below |
| `darkColor` / `--dark` | `#122016` | Deep contrast, type, gradient endpoint |
| `flagRed` / `--flag-red` | `#CE1126` | Errors and warnings only. From the Egyptian flag, not a general accent |

**The brand has exactly three greens.** A five-tone category ramp was built and dropped: it
read as five different greens on a phone. Every meal category is now `primaryGreen`, and
categories are told apart by their labels rather than by colour.

**Terracotta `#B5502E` and berry `#B5335C` are gone.** Together with the greens they read as
a rainbow. Removed from the app in September and from the site on 2026-09-20. Do not
reintroduce them.

### The two greens

`#1E8449` scores **4.47** on the light background, just under the 4.5 AA floor for small
text. So green *type* on a light surface uses `#1C7A43` instead. Fills, gradients, app bars
and icons keep `#1E8449`: icons are non-text and need only 3.0.

Adding green type anywhere without the text variant fails AA.

### cream is a foreground now

`cream` used to be the light background. It is not any more, but the token still exists,
because the **premium dark theme uses it as a foreground**: `onSurface`,
`onSecondaryContainer` and the whole dark text theme. Repointing the token would repaint
type on the premium screens. The site has the same trap: `--cream` is the text colour on
the green buttons and the floating scroll cue.

`#FFF8EE` sits at 100% saturation, which is what made it read as artisan-food beige. The
background is `#FBF6EF`: still warm, far less yellow.

### Cards are white

Cards take an explicit `Colors.white`. They used to fall through to `colorScheme.surface`,
so a card and the page behind it were the same colour, separated only by a shadow. Nothing
layered, and screens leaned on green bands to supply structure the surfaces should have.

Contrast on the background: muted `#6B6558` 5.38, `greenText` 4.99, `darkColor` 15.70. On
the white cards: 5.79, 5.37, 16.88.

**`surfaceContainerHighest` `#F3EADA` and `secondaryContainer` `#EFE7D7` are not card
colours**, whatever the names suggest. They fill chips, unselected pills, photo fallbacks
and tinted blocks. Whitening them erases all of those.

### The gold sheen

`AppTheme.goldSheen`, a diagonal highlight band through the gold, so a Molokheya+ mark reads
as struck metal rather than a flat swatch. Stops `#D9A520`, `#FBE58F`, `#F4C542`, `#C9951A`.

**Gold carries the surface and dark carries the type, never the reverse.** Gold *as type*
scores 1.54:1 on a light card and never clears 3.93:1 on any brand green, so there is
nowhere light it can legibly sit. Dark on the sheen holds 6.27:1 to 13.43:1 wherever the
highlight falls.

Used by `GoldPlusBadge`, so every "+" in the app matches, and by the Molokheya+ upsell CTA.
The site has its own animated version on `.plus-badge`.

**Still an accent, not a fill: small marks, a badge or a pill, never a panel.** The upsell
CTA is the single sanctioned exception, because selling the tier is that card's whole job.
If gold appears as a fill where a paid tier is not the subject, the rule wins.

### Gradients

| Token | Shape |
|---|---|
| `brandGradient` | The site's hero exactly. Full-screen brand surfaces: splash, auth gate, onboarding |
| `brandGradientVertical` | Same tones, strictly vertical, for `BrandHeaderBand` so the flat app bar above continues with no seam |
| `premiumGradientVertical` | `#1B4A2E` into `premiumSurface`, for subscriber-only headers |

All three stop at 0.85, so the last 15% is flat dark rather than still transitioning. That
is what gives the hero its weight, and it matters as much as the angle.

### Premium dark

`premiumSurface` `#122016`, `premiumCard` `#1B2E22`, with `cream` as the foreground and gold
as type, where it reaches 10.38:1.

## Typography

**IBM Plex Sans Arabic**, bundled at `app/assets/fonts/`, not fetched. Weights **400, 500,
600, 700**. There is no 800: a request for one snaps to Bold.

It replaced Cairo in September. Cairo also lacked the isolated Arabic presentation forms,
which silently rendered empty boxes in the card renderer; IBM Plex carries 336 forms.

Headings carry real weight so a screen title does not read like its body copy:

| Style | Size | Weight |
|---|---|---|
| headlineLarge / Medium / Small | 30 / 25 / 21 | 700 |
| titleLarge / Medium / Small | 19 / 16.5 / 14.5 | 700 |
| labelLarge | 14 | 700 |
| bodyLarge / Medium | 15.5 / 14 | 400, line height 1.5 |

The site loads the same family from Google Fonts at the same four weights.

## Shape

- Card radius **20** (`cardRadius`), input and chip radius **14** (`inputRadius`)
- Cards: elevation 1.5 with a wide, soft green-tinted shadow, not a tight dark edge
- Material 3

## Copy rules

These are not style preferences; each was a deliberate fix.

- **No em dashes.** Commit `eff1bae` stripped them. Titles use a colon.
- **"Free to start", never "free."** Molokheya+ is paid.
- **Never claim there is nothing to install.** The PWA installs to the home screen.
- **Money follows the reader's language:** `جنيه` in Arabic, `EGP` in English, via
  `formatCostEgp`. Hard-coding the Latin unit put it in front of its own number under RTL.
- **Mixed fractions are decimals in Arabic.** `1½` is laid out reading `½1`, because the
  fraction glyphs are bidi class ON. See `formatCookingQuantity`.

## Imagery

**There is no food photography, and generated art is not the answer.** Three attempts were
built and abandoned: `dish_illustration.dart`, `meal_medallion.dart`, and a procedural motif
generator rejected on 2026-09-20 for reading as AI. The first two were deleted in `cea2b83`.

The objection is to the whole category, so a better generator does not help. An empty state
uses type, category colour or space. Real photographs are coming from users, attached to the
cooked-meal log.

## Loose ends

- `--blue: #1C6EA4` is defined on the site and used nowhere.
- The site has five feature cards in a two-column grid, so the fifth sits alone on desktop.
