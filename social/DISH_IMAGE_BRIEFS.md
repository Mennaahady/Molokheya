# Dish image briefs

Visual briefs and generation prompts for Molokheya's dishes, written with the
`egyptian-dish-imagery` skill.

**Each brief describes the dish as this app's own recipe makes it**, not as
the internet's version of it. That distinction is the whole value here: the
seed's ta'meya has no sesame and no leek, so a prompt copied off a recipe
blog would produce a dish that does not match the steps a user is reading two
inches below the photo.

Ingredients and categories are read from `seed/seed_data/meals.json` at HEAD.
Styling conventions come from the skill's `dish-styling.md`; ingredient colour
and texture from its `ingredient-visuals.md`.

**No image tool is available in the session that wrote these**, so the prompts
are the deliverable. They are written in the portable structure that
Midjourney-, DALL-E- and Stable-Diffusion-style models all accept.

## Confidence

| Dish | Confidence | Why |
|---|---|---|
| Ful medames | **High** | Extensively documented; the oil-sheen signature is in the skill's reference directly |
| Ta'meya | **High, after a search** | Not in the reference files. Searched, and the green interior is confirmed across several sources. See the note below, which matters |
| Bamia bil zeit | **High** | Okra's cooked colour and gloss are in the reference |
| Shorbet loubia bayda | **Medium-high** | White beans' cooked appearance is in the reference; the exact broth colour for this specific recipe is reasoned from its tomato-to-water ratio rather than confirmed against photos |

---

## 1. فول مدمس — Ful Medames (breakfast)

`fava_beans_dried, garlic, lemon, vegetable_oil, cumin, salt, tomato, parsley`

**Visual description.** A small round bowl of slow-cooked dried fava beans,
part-mashed so some beans stay whole and recognisable while the rest has
collapsed into a dense, matte olive-brown mash. A visible pool and sheen of
oil sits on the surface, which is the single most recognisable signature of
this dish. Scattered over it are finely chopped fresh parsley and small
pieces of raw red tomato, with a lemon wedge on the rim. Torn baladi bread
sits beside the bowl, because this is eaten by scooping rather than with a
fork and a shot without bread reads as incomplete.

**Prompt.**

> Photorealistic food photography of Egyptian ful medames: a small round
> ceramic bowl of slow-cooked dried fava beans, partly mashed so some beans
> remain whole against a dense matte olive-brown mash, with a glossy pool of
> vegetable oil sitting on the surface. Scattered with finely chopped bright
> green parsley and small pieces of fresh red tomato, a lemon wedge resting
> on the rim. Torn rounds of pale golden baladi bread beside the bowl on a
> worn wooden kitchen table, early morning light from a window, shot at a
> 45-degree angle. A few crumbs of bread and one stray drip of oil on the
> table, the parsley scattered unevenly rather than arranged.

---

## 2. طعمية — Ta'meya (breakfast)

`fava_beans_dried, onion, garlic, parsley, dill, coriander_fresh, cumin,
coriander_ground, salt, vegetable_oil`

**Read this before generating.** Ta'meya is not Levantine falafel and an
image model will default to Levantine falafel unless told otherwise. It is
made from **split fava beans, never chickpeas**, which is why the inside is
**vibrant green** rather than beige. The prompt says so explicitly, twice,
for that reason.

**And it is not the internet's ta'meya either.** Most published recipes use
korrat (leek) and finish with a sesame crust. **This recipe has neither.** The
green here comes from parsley, dill and fresh coriander, and the surface is
plain fried crust. A sesame-coated photo would contradict the ingredient list
a user is reading directly beneath it.

**Visual description.** Several deep golden-brown fried patties, flatter and
wider than a falafel ball, with a craggy irregular crust. One is broken open
in the foreground to show the interior: airy, soft, and a striking bright
herb-green, flecked with darker pieces of parsley, dill and coriander. No
sesame on the outside. Served on a plate with baladi bread, a wedge of lemon
and a little salad of tomato.

**Prompt.**

> Photorealistic food photography of Egyptian ta'meya, the fava bean falafel:
> several flat round patties, deep golden-brown with a craggy, uneven fried
> crust and no sesame coating, piled on a simple plate. One patty broken open
> in the foreground revealing a soft, airy, vivid bright green interior
> flecked with chopped parsley, dill and fresh coriander. Not chickpea
> falafel: the inside must be green, not beige. Torn baladi bread, a lemon
> wedge and a few slices of fresh tomato alongside, on a worn kitchen table
> in warm natural light, 45-degree angle. Slightly uneven patty sizes and a
> scatter of fried crumbs on the plate.

---

## 3. بامية بالزيت — Okra in Olive Oil, meatless (main dish)

`okra, tomato, onion, garlic, tomato_paste, vegetable_oil, coriander_ground,
salt, chili_flakes`

**Visual description.** Whole small okra pods, stems trimmed but pods left
closed, sitting in a thick brick-red tomato sauce in a shallow bowl. The pods
have gone from matte medium-green to a darker olive-green and look glossy and
slightly wrinkled from stewing, and they hold their shape rather than
collapsing. The sauce is dense and matte rather than watery, deepened with
tomato paste to a rust-red, pooling around the pods. A small separate mound
of plain white rice sits beside it rather than mixed in, which is how stewed
dishes are served here.

**Prompt.**

> Photorealistic food photography of Egyptian bamia bil zeit: whole small
> okra pods with trimmed stems, stewed until darker olive-green, glossy and
> slightly wrinkled but still holding their shape, sitting in a thick matte
> brick-red tomato and garlic sauce that pools around them in a shallow
> ceramic bowl. A small separate mound of plain white rice beside it on the
> same plate, not mixed in. A scattering of chili flakes visible on the
> surface of the sauce. Worn wooden table, warm natural light, overhead
> angle. The sauce ladled slightly unevenly, one pod resting against the rim
> of the bowl.

---

## 4. شوربة الفاصوليا البيضاء — White Bean Soup (soup/stew)

`white_beans_dried, onion, garlic, tomato, tomato_paste, vegetable_oil,
cumin, salt, lemon`

**Visual description.** A deep bowl of soup in which pale cream-white beans
sit whole and intact, holding their shape rather than dissolving, suspended
in a broth tinted a warm terracotta orange-red by tomato and a single
tablespoon of paste — lighter and more translucent than a tomato stew, since
this is a soup. Soft pieces of onion and tomato are visible through it.
Steam rising, a lemon wedge on the side, and bread nearby, because these are
eaten scooped with bread as much as spooned.

**Prompt.**

> Photorealistic food photography of Egyptian white bean soup: a deep bowl
> where whole pale cream-white beans hold their shape, suspended in a warm
> terracotta orange-red tomato broth that is light and slightly translucent
> rather than thick, with soft pieces of cooked onion and tomato visible
> through it. Gentle steam rising, a lemon wedge on the saucer and torn
> baladi bread beside the bowl, the cooking pot just visible behind. Worn
> kitchen table, warm natural light, 45-degree angle. A few drops spilled on
> the rim of the bowl and the spoon resting unevenly.

---

## Producing the images

No image-generation tool was available in the session that wrote these. Two
plugins in the official marketplace take prompts of this shape:

```
/plugin install runway-api
/plugin install togetherai-skills
```

**Check each result against its plain-language description above before it
goes near the app.** The description exists so a mismatch is caught for
free, and the failure that matters is not an ugly image but a plausible one
that shows a different dish from the recipe underneath it. Ta'meya coming
out beige inside is the specific thing to watch for.

## One thing to change if these ship

`landing/index.html` says "No AI-generated recipes and no shortcuts." That
line is about recipes, not photographs, so generated imagery does not
literally contradict it. It sits close enough to the claim to be worth a
deliberate decision rather than an accident.
