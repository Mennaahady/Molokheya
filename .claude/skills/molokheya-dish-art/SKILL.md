---
name: molokheya-dish-art
description: "Make or fix dish artwork for Molokheya, the Egyptian meal-planning app — the cel-shaded anime illustrations on the green-rimmed plate. Use this whenever Menna asks for a dish image, meal picture, recipe photo, food art, illustration or thumbnail for Molokheya; wants a dish redone because it came out wrong; asks to cover more of the 95 dishes; asks what a dish should look like; or asks to check whether an existing dish image is right. Also use it before proposing any NEW approach to drawing this food — five approaches have already been tried and four were rejected, and the reasons are recorded here. Carries the working prompt recipe, the staging that IS the branding, the per-dish briefs, the named failure modes, and the Superdesign credit mechanics."
---

# Molokheya dish art

> **These images never go in the app.** Menna's standing rule, stated
> 2026-09-20 and again 2026-10-11. They are for the social posts, reels and
> carousels under `social/` and nowhere else: no asset in `app/assets`, no
> `pubspec.yaml` entry, no widget that loads one, no meal-card thumbnail.
> Do not propose it, and do not wire one in "just for the hero".

Ninety-five Egyptian dishes, one visual set. The style was settled on
2026-09-28 by Menna's own brief: **"realistic enough to recognize the meal
but anime style cartoonish."**

Eleven dishes exist in this style under `social/out/dishes/anime/`. The
generator is `tools/dish_anime/generate.py`. Start there, not from scratch.

**All 95 dishes are briefed**, in `tools/dish_anime/briefs.py`. Eleven are
rendered; the other 84 are written and waiting on credits. There is no
assembly fallback any more and that is deliberate — assembled prompts were
visibly weaker, and silently spending six credits on one is worse than
stopping. A dish with no brief now fails the run.

## The one idea that makes it work

**Stylise the light, never the food.**

The style block buys cel shading, saturated colour, a specular pop on oil and
sauce, a wisp of steam. Every dish block then keeps the real shape, colour
and texture of every component, so the meal stays recognisable underneath the
stylisation. Lose that balance in either direction and it fails the brief:
push the style and you get pretty abstraction nobody can identify, push the
realism and you get a photograph.

This is why the prompt has two separable halves and why they should stay
separable. The style half almost never changes. The dish half is where all
the work is.

## Drawing this food with code is closed — seven attempts, seven rejections

Read this before proposing an eighth. Every one was rejected on **style**,
not on the idea of drawing the food:

| # | Attempt | Fate |
|---|---|---|
| 1 | `MealMedallion` | deleted in `cea2b83`, unreferenced |
| 2 | `DishIllustration` | deleted in `cea2b83` with its preview tool |
| 3 | Procedural ingredient motifs | `e5728c9`, reverted in `72f0cee` — *"they are AI too much and human irrelevant"* |
| 4 | Flat SVG illustrations, all 95 | `f3ae3e4`/`adddaa8` — accurate, consistent, free, and Menna said plainly she did not like them |
| 5 | SVG, cel-shaded, three-quarter view | 2026-09-28, never committed — fixed the composition and still read as cartoon burgers |
| 6 | claude-drawing skill, Anime engine | `ce9431e`, reverted the same day — three rounds, the closest any free route got, and the verdict was *"yuck"* |
| 7 | claude-animation skill, brush-ink + watercolour | 2026-09-28, scratchpad only — two rounds; the engine's native paper-and-grain look desaturates everything, and food without saturation has no appetite. Least appetising of the drawn versions |

Number 6 is the one that settles it. It had everything the earlier ones
lacked — a real cast shadow, hard cel crescents, warm light, craggy crust,
broken-open cross-sections, correct scale — and put beside the paid render
it was visibly in the same category. It was still rejected. **The remaining
gap is rendering craft, and six tries say that gap does not close by hand.**
A better algorithm, a different engine or a fourth round is not the answer;
the category is out. The dish art is generated or it is not made.

Number 7 closed it from the other side. A different engine with a different
aesthetic — muted watercolour instead of saturated cel — was a fair test of
whether the *look* was the problem rather than the method. It was not: the
watercolour read as less appetising still, and pushing its saturation up
would only have converged on the cel result already rejected. Two engines,
opposite registers, same verdict. There is no third register to try.

Two user-scope skills from that day are still installed and will trigger on
"draw it yourself" phrasing: `~/.claude/skills/claude-drawing` and
`~/.claude/skills/claude-animation`. If one fires for Molokheya dish art,
this section is the answer.

FLUX photographs are a separate matter: never rejected on style, they
reached 58 of 95 and stopped because the Hugging Face account ran out of
inference credit. They are photographs, so they do not belong in this set,
but they are not evidence against anything.

The SVG set is the instructive one. It was correct, complete, brand-accurate
and cost nothing, and it still lost — because next to food photography it had
no appetite to it at all. **For a food app, appetite is the requirement.**
Accuracy and consistency are necessary and nowhere near sufficient.

`cea2b83` recorded the argument that killed the first three: only a handful
of the catalogue could ever have bespoke art, so the rest fall back to
something generic and the set reads inconsistent. Generation answers that —
one style across all 95, at a per-image cost.

## The staging is the branding

This carries over unchanged from the photographs, so a photo and an
illustration of the same dish sit on the same table. Do not redesign it.

- Top-down flat-lay
- Plain white ceramic plate, **thin rim**: brand green for savoury, gold for dessert
- Warm cream linen tablecloth
- Soft light from the upper left, gentle shadow to the lower right
- No text, no logos, no hands, no people, no brand packaging

Colours come from `app/lib/core/theme/app_theme.dart`, never from a brand
doc. `tools/dish_anime/generate.py` parses them. The `molokheya-food-art`
skill lists `primaryGreen` as `#1E4D2B`; the app says `#1E8449` and **the app
is the source**. Four of its five other tones do match.

**One green for every category.** Savoury/dessert is a two-way split, not a
per-category ramp. `app_theme.dart` resolves `categoryBreakfast` through
`categoryDessert` all to `primaryGreen`, with a comment explaining that a
five-tone scale was tried and dropped because it read as five different
greens on a phone. A ramp has already been reintroduced here once by mistake
and reverted in `03b3b55`. The `molokheya-food-art` skill asks for one —
decline it.

Never name an artist, studio or brand in a prompt, and never write "in the
style of". Describe the look instead. It is both the originality rule and
more controllable.

## Writing a dish brief

An ingredient list cannot express **form**, and form is what makes a dish
recognisable. Molokheya's ingredients are jute leaves, garlic, coriander and
chicken; nothing in that list says "smooth dark green soup with the chicken
served separately". Hawawshi's ingredients are indistinguishable from
kofta's; the difference is that it is baked inside bread.

So a brief names, in roughly this order:

1. **Form first** — what shape the dish takes. "A thick dip, not a soup." "A stuffed bread, not meat on a plate." "Many small tight rolls."
2. **The signature** — the one component the dish is recognised by, said emphatically. Koshari's heaped crispy fried onion. Ta'meya's bright green interior.
3. **Negative clauses** — what it must NOT be. These are load-bearing, and every one below was written in response to an actual wrong image, not guessed at.
4. **Props** — one or two, real accompaniments only. Never invent a garnish the dish doesn't have.

### Failure modes observed, not imagined

| Dish | Came out as | Brief now says |
|---|---|---|
| ta'meya | Levantine chickpea falafel, beige inside | fava bean, NOT chickpea; inside must be bright green, never beige — said twice |
| ful | topped with koshari's crispy fried onions | NO fried onions, that belongs on koshari |
| ful | white cannellini beans in a soup | split dried fava, brown-skinned and oval; a thick dip, NO broth, nothing to ladle |
| koshari | rice with no fried onion at all | the onion is the signature, heaped, crisp, never stirred in |
| koshari | green peas instead of brown lentils | brown lentils, **not** green peas |
| koshari | a mound on a flat plate, sauce pooled beside | a deep bowl, sauce ladled OVER, strata readable at the bowl wall |
| molokheya | chicken and vegetable stew, no molokheya | smooth uniform green puree, no visible chunks; chicken on its own plate |
| hawawshi | meat served beside the bread | baked INSIDE the loaf, cut into separated wedges showing the cross-section |
| om ali | flat pale disc, no texture | torn puff pastry risen into peaks with shadow between; the brief had asked only for colour |
| koshari | a **transparent** bowl, layers showing through the side | the bowl is solid opaque ceramic; the layers are seen from above, in the ring of food around the sauce |

That om ali line is the general lesson: **a brief that constrains only colour
gets colour and nothing else.** Ask for the relief, the separation, the
cross-section — whatever the eye actually uses to read the dish.

The koshari line is its mirror image, and the subtler trap. Asking to see
something the geometry does not allow makes the model break the geometry
rather than refuse. "The strata must stay readable against the inside wall of
the bowl" got a glass bowl, because that is the only way a bowl shows its
own contents through its side. **When you want an interior visible, say where
the eye is and what it is looking past** — from above, at the edge of the
sauce — and say plainly that the vessel is opaque. The same applies to any
cross-section: name the cut that exposes it, or the model will invent
transparency to obey you.

### Props are culinary reality, not the seed

"Never invent a garnish" means never invent one the *dish* does not have, not
one the seed's ingredient list omits. The seed records what you cook with,
not what reaches the table, so briefs legitimately add baladi bread, a lemon
wedge, tahini, pickles. The test is whether an Egyptian cook would put it
there: cinnamon on rice pudding, yes; rose petals, no.

### Adding a brief

Put the dish id and its text in `HAND` in `tools/dish_anime/generate.py`. If
it should render before the long tail, add it to `PRIORITY` too — that list
is the spending order, and a dish missing from it still runs, just last.
Never list a dish in `PRIORITY` twice: the rank lookup keeps the **last**
index, so a duplicate moves a dish to the back of the queue rather than the
front. The run fails on duplicates now, because that had already happened.

Dishes with no hand brief fall back to assembly from the seed's real
ingredient list, which is honest but visibly weaker — treat assembled output
as a draft to look at, and promote a dish to a hand brief when it matters.

## Running it

`references/operations.md` has the CLI mechanics, costs and recovery rules.
Read it before spending anything. The essentials:

```bash
python tools/dish_anime/generate.py --list                    # what a run would do, free
python tools/dish_anime/generate.py --limit 9                 # spend on the next nine
python tools/dish_anime/generate.py --all --redo om_ali       # everything, forcing one redo
```

The generator skips dishes that already have a file, spends in priority order
so a partial run is still a usable set, checks the quoted price before
confirming, and collects results at the end. **Generation costs real money**
— relay the model, the count and the credits and get explicit confirmation
before a run that spends. A quote is free; confirming is not.

## Checking the result

Look at every image before calling it done, and look at it **at the size it
will actually be used**. The whole first SVG set was judged on a 300px
contact sheet and turned out to fail completely at the 72px list row and
112px grid thumbnail the recipe pages use — the staging ate the dish and four
dishes collapsed into the same beige circle. Build a sheet at 72, 112 and
300px:

```bash
python tools/dish_anime/sheet.py                    # 72, 112 and 300px
python tools/dish_anime/sheet.py --sizes 72,112     # just the deciding ones
python tools/dish_anime/sheet.py --dir social/out/dishes/generated --ext png
```

It renders through headless Chrome and prints the PNG path. **Judge the 72px
row first.** A dish that reads there reads everywhere, and the small rows are
the ones the SVG set would have failed, had anyone looked.

Ask of each one: is the dish identifiable in two seconds, is the signature
component visible, is the staging consistent with its neighbours, and would
someone want to eat it. The last question is the one that has decided every
version of this so far.

## Related

`egyptian-dish-imagery` researches what a dish looks like when there is no
reference — use it to write a new hand brief. `molokheya-growth` carries the
copy and brand house rules. `molokheya-food-art` predates this and has
accurate dish notes but a stale palette and the category ramp; take its
notes, not its colours.
