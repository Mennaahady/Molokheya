# International Kitchens: Italian, Mexican, Asian and Lebanese, kept apart from the Egyptian catalogue

Proposed 2026-10-21 from Menna's brief: "international kitchens and a dropdown
that has the flags: Italian, Mexican, Asian, Lebanese. Make it all easy, almost
everyone in Egypt makes them anyway. Ten recipes for each cuisine, and it can
be an option in their plan if they pick a country." Ships in version 1.1,
after 1.0 is live on both stores. **Decisions below were confirmed by Menna on
2026-10-21. The dish list is waiting for her review.**

## Goal

Let people cook familiar foreign dishes with the app's own machinery (cost per
serving in EGP, what can I cook from my cupboard, Surprise me, calories, the
weekly plan) without diluting what the app is: real Egyptian home cooking.

## The finding that shapes everything

Every screen reads one `meals` collection through `mealsProvider`, and nothing
filters by cuisine. Foreign recipes added there would appear at once in the
live 1.0 apps, including the build under App Review, and would break the store
description. So the foreign recipes live in **their own collections** that 1.0
never reads.

## Decisions

| Question | Decision |
|---|---|
| Name | International Kitchens, المطابخ العالمية |
| Kitchens | Italian, Mexican, Asian, Lebanese. American was dropped. |
| Size | 10 dishes per kitchen, 40 in all, each hand-checked |
| Picker | A dropdown with flags, Egypt first |
| Flags | Egypt, Italy, Mexico and Lebanon have flags. Asian has none, so it uses a globe |
| Free or Plus | Browsing and cooking are free. Calories and the personal plan follow today's Plus rules |
| Weekly plan | Two ways in: pick a kitchen when adding a dish by hand, and for Plus choose kitchens for the generated plan |
| Recipes | Written and checked by a person. Never AI-generated |
| Pork and alcohol | None in any recipe, so every dish is halal-safe |
| Release | Version 1.1, built in a separate worktree, nothing pushed until approved |

## The dropdown and where it appears

1. **International Kitchens screen**, reached from a card on Home under the
   budget finder. The dropdown picks one kitchen or "All". Under it: Surprise
   me for that kitchen, a cupboard search and a budget search, all over the
   chosen pool.
2. **Add-a-meal sheet in the planner.** A kitchen dropdown, Egypt by default.
   Picking Italy lists the Italian dishes to add to that day. Works for Free
   and Plus, and the calories show wherever they show today.
3. **Plan settings, Plus.** "Kitchens in my weekly plan": tick any of the four.
   Egypt is always on and cannot be switched off.

## How a chosen kitchen reaches the generated plan

The generator already takes a list of meals and a map of weights, so it needs
no change. The app passes it the Egyptian catalogue plus the chosen kitchens'
dishes, and multiplies the weight of the chosen kitchens' dishes so they make
up roughly a third of the week's picks. Egyptian dishes stay the majority.
The choice is stored on the phone, in preferences. Changing it offers to
regenerate the week, because a plan built before the change does not include
the new dishes.

## Data

- `world_meals`: the same shape as `meals`, plus `cuisine` (`italian`,
  `mexican`, `asian`, `lebanese`). Ids are permanent.
- `world_ingredients`: only what the Egyptian catalogue lacks, about 25 items,
  listed below. Staples such as rice, onion, garlic, chicken, tomato, flour
  and eggs keep their existing ids.
- Every record carries nutrition per 100 g, allergen tags, a price in EGP per
  100 g, and a source and review date, as the existing ones do. Nutrition
  comes from a reference table and prices from current Egyptian shop prices,
  both dated, and nothing is invented.
- `Meal.fromJson` reads `cuisine` and treats a missing one as `egyptian`.
- `firestore.rules`: public read for the two new collections, no writes. The
  nutrition profile rule needs no change, since the chosen kitchens are kept
  on the phone. Deploying the rules and running the seed are production steps
  and are Menna's explicit go.

## App

- `mealsProvider` keeps meaning the Egyptian catalogue, so the 17 places that
  browse, filter, generate and pick are unchanged.
- New `worldMealsProvider`, and `allMealsProvider` joining the two. The places
  that look a meal up by id switch to the joined one: the planner and its
  totals, the shopping list, meal detail, favorites, history and progress.
  Without that, a dish added to the plan would vanish from it.
- Ingredients are merged the same way, so cost, nutrition and the shopping list
  work for both catalogues.
- The cupboard search and the budget finder take a meal pool, with the
  Egyptian catalogue as the default, so there is no second copy of either.
- Meal detail shows the kitchen and its flag as a small label.
- The card on Home hides itself if the new collections cannot be read.

## New ingredients, about 25

olive_oil, pasta_spaghetti, tuna_canned, mozzarella, oregano_dried,
basil_dried, apple, banana, tortilla_wrap, kidney_beans_canned,
sweet_corn_canned, paprika, cinnamon_ground, soy_sauce, ginger_fresh,
egg_noodles, sesame_oil, spring_onion, mint_fresh, sumac, zaatar, turmeric,
seven_spice, and a spring-roll wrapper if phyllo is too different.

## The 40 dishes

Egyptian dishes that already exist are not repeated: hummus, baba ghanoush,
kofta, shawarma, shish tawook, lentil soup and milk pudding are skipped.

**Italian.** Spaghetti aglio e olio; pasta pomodoro with basil; penne
arrabbiata; spaghetti with tuna; pasta e fagioli; minestrone; margherita
pizza from home dough; potato and onion frittata; tomato bruschetta; apple
cake.

**Mexican.** Bean and cheese burrito; chicken quesadilla; huevos rancheros;
Mexican red rice; beef tacos; chicken fajitas; rice and bean bowl; chicken
tortilla soup; corn cup; churros.

**Asian.** Egg fried rice; chicken chow mein; vegetable stir-fry with rice;
chicken teriyaki rice bowl; egg drop soup; chicken congee; sweet and sour
chicken; beef and pepper stir-fry; vegetable spring rolls; banana fritters.

**Lebanese.** Tabbouleh; fattoush; mujaddara; batata harra; chickpea fatteh;
lahm bi ajeen; manakish zaatar; chicken and rice; lemon lentil and chard
soup; sfouf turmeric cake.

## Content rules

- Cheap and cupboard-friendly: a median under 35 EGP per serving and none
  above 60, computed by the same cost engine as the Egyptian dishes.
- Made from things sold in ordinary Egyptian shops. A dish that needs a
  specialist ingredient is dropped, not stocked.
- Bilingual names and steps, in the house dialect rules, no em dashes.
- Nutrition computed from ingredients, with the existing plausibility gate on
  frying fat. Churros, spring rolls and banana fritters need a consumed
  fraction for the frying oil, as ta'meya has.

## Failure modes

- Collections empty or unreachable: the card and the dropdown options hide
  themselves, and nothing else is affected.
- A saved plan that references a dish this device cannot load shows an
  unavailable dish, not a crash.
- A dish with a missing ingredient price shows a partial cost, as today.

## Testing

- Unit: the join of the catalogues, lookup by id across both, the cuisine
  default, that the Egyptian pool never contains a foreign dish, and that
  chosen kitchens raise the share of foreign dishes in a generated week.
- Data: a script that checks every recipe for pork, alcohol, missing prices
  and missing allergen tags before it can be seeded.
- Device: the 1.0 app, pointed at the real project after seeding, must show no
  change. That test protects the live app.

## Not in this change

AI-generated recipes, user-made recipes, other cuisines, and any change to the
store listing. The listing stays Egyptian first, and one line about
International Kitchens can follow once it is live.
