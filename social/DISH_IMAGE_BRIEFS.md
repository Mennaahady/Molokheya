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
| Ful medames | **High, photos checked** | Reference plus a pass over real photographs on 2026-09-26, which corrected the colour |
| Ta'meya | **High, photos checked** | Not in the reference files. Searched, then looked at photographs, which corrected the shape and crust colour |
| Bamia bil zeit | **High, photos checked** | Photographs corrected this one the most: the sauce is far looser and the pods far greener than the reference alone implied |
| Shorbet loubia bayda | **Medium** | The only one NOT checked against photographs. Broth colour is still reasoned from the tomato-to-water ratio, so treat its result with more suspicion than the other three |


## Checked against photographs, 2026-09-26

The first cut of these briefs was written from the skill's reference files and
one text search. Looking at real photographs afterwards corrected three of the
four, which is worth recording because every correction was a plausible-sounding
detail that was simply wrong:

| Dish | Was | Actually |
|---|---|---|
| Ful medames | "matte olive-brown mash" | Warm reddish-brown, and the beans stay **largely whole** in a thick liquor far more often than mashed smooth |
| Ta'meya | "flat round patties", "deep golden-brown" | **Thick and domed**, closer to a puck than a disc, and the crust is **darker**, brown to nearly mahogany at the ridges |
| Bamia bil zeit | "thick matte brick-red sauce", pods "darker olive-green" | The sauce is **loose and brothy**, orange-red rather than brick, and the pods stay **distinctly green** against it. That green-against-red contrast is the dish's whole look, and a thick dark sauce loses it |

Also observed and worth keeping: Egyptian okra pods are **small**, and the
whole trimmed pod reads almost like a little green torpedo. Ful is very often
served in a dark or black bowl, with a lemon slice laid on top rather than a
wedge at the side.

**Sesame stays off the ta'meya**, against what the photographs show. Most real
ta'meya is sesame-crusted and the search said so too, but this app's recipe has
no sesame in it, and the photo sits directly above that ingredient list.

---

## 1. فول مدمس — Ful Medames (breakfast)

`fava_beans_dried, garlic, lemon, vegetable_oil, cumin, salt, tomato, parsley`

**Visual description.** A dark round bowl of slow-cooked dried fava beans in a
warm reddish-brown liquor. Most of the beans are still whole and holding their
shape, with only some broken down — this is not a smooth mash, which is the
detail photographs corrected. A pool and sheen of oil sits on the surface,
the single most recognisable signature of the dish. Scattered over it are
finely chopped fresh parsley and small pieces of raw red tomato, with a thin
slice of lemon laid on top. Torn baladi bread sits beside the bowl, because
this is eaten by scooping rather than with a fork and a shot without bread
reads as incomplete.

**Prompt.**

> Photorealistic food photography of Egyptian ful medames: a dark ceramic bowl
> of slow-cooked dried fava beans in a thick warm reddish-brown liquor, most
> of the beans still whole and holding their shape rather than mashed smooth,
> with a glossy pool of vegetable oil on the surface. Scattered with finely
> chopped bright green parsley and small pieces of fresh red tomato, a thin
> slice of lemon laid on top. Torn rounds of pale golden baladi bread beside
> the bowl on a worn wooden kitchen table, early morning light from a window,
> shot at a 45-degree angle. A few crumbs of bread and one stray drip of oil
> on the table, the parsley scattered unevenly rather than arranged.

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

**Visual description.** Several thick, domed fried rounds, closer to a puck
than a flat disc, with a craggy irregular crust that is dark brown and nearly
mahogany where the ridges caught the oil. One is broken open in the foreground
to show the interior: airy, soft, and a striking bright herb-green, flecked
with darker pieces of parsley, dill and coriander. No sesame on the outside.
Served on a plate with baladi bread, a wedge of lemon and a little salad of
tomato.

**Prompt.**

> Photorealistic food photography of Egyptian ta'meya, the fava bean falafel:
> several thick domed rounds, closer to a puck than a flat disc, with a craggy
> uneven fried crust that is deep brown to nearly mahogany at the ridges, and
> no sesame coating anywhere, piled on a simple plate. One broken open in the
> foreground revealing a soft, airy, vivid bright green interior flecked with
> chopped parsley, dill and fresh coriander. Not chickpea falafel: the inside
> must be green, not beige. Torn baladi bread, a lemon wedge and a few slices
> of fresh tomato alongside, on a worn kitchen table in warm natural light,
> 45-degree angle. Slightly uneven sizes and a scatter of fried crumbs on the
> plate.

---

## 3. بامية بالزيت — Okra in Olive Oil, meatless (main dish)

`okra, tomato, onion, garlic, tomato_paste, vegetable_oil, coriander_ground,
salt, chili_flakes`

**Visual description.** Many small whole okra pods, stem ends trimmed to a
neat cone and the pods left closed, sitting half-submerged in a loose, brothy
orange-red tomato sauce in a wide shallow pot. The pods stay distinctly green
and glossy against the red, which is the contrast the whole dish reads on, and
they hold their shape rather than collapsing. Chopped coriander over the top.

**Prompt.**

> Photorealistic food photography of Egyptian bamia bil zeit: many small whole
> okra pods with their stem ends trimmed to a neat cone, each one like a
> little green torpedo, staying distinctly green and glossy while sitting
> half-submerged in a loose, brothy orange-red tomato and garlic sauce, served
> in a wide shallow cooking pot. The green pods against the red sauce is the
> contrast the dish reads on. Chopped fresh coriander and a scattering of
> chili flakes over the surface. Worn wooden table, warm natural light,
> overhead angle. The sauce ladled slightly unevenly, one pod resting against
> the rim of the pot.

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
