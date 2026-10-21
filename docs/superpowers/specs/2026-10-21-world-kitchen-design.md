# World Kitchen: cheap non-Egyptian meals, kept apart from the Egyptian catalogue

Proposed 2026-10-21, after Menna asked for "a section where they can cook
meals that are not Egyptian: like Surprise me, for Asian, Italian, Mexican
and American, with the same everything: cheap, from the cupboard, calorie
calculated and addable to the personal plan". Ships in version 1.1, after
1.0 is live on both stores. **Not approved yet.**

## Goal

Let people cook familiar foreign dishes with the app's own machinery (cost
per serving in EGP, what can I cook from my cupboard, Surprise me, calories,
the weekly plan) without diluting what the app is: real Egyptian home cooking.

## The one finding that shapes everything

Every screen reads the same `meals` collection through `mealsProvider`, and
nothing filters by cuisine. Two consequences:

1. **Adding foreign meals to `meals` would put them in the live 1.0 apps**,
   including the build Apple is reviewing, on every screen, immediately. It
   would break the store description ("not a global recipe app") for people
   already using the app.
2. In the new app it would mix cuisines into Home, the budget finder, the
   roulette and the generated weekly plan.

So the foreign recipes live in **their own collections** that 1.0 never reads.

## Decisions (defaults, for Menna to change)

| Question | Default |
|---|---|
| Name | World Kitchen / مطابخ العالم |
| Kitchens | Italian, Asian, Mexican, American |
| First batch | 6 dishes per kitchen, 24 in all, each hand-checked |
| Entry point | A card on Home under the budget finder, opening its own screen |
| What it reuses | Surprise me, the budget finder, "what can I cook" from the cupboard |
| Free or Plus | Everything free to browse and cook; calories and the personal plan keep today's Plus rules |
| Generated weekly plan | Stays Egyptian only; a person adds a World dish to a day by hand |
| Recipes | Written and checked by a person. Never AI-generated |
| Pork and alcohol | None, ever. Every World recipe is halal-safe |
| Release | Version 1.1, built on a branch, nothing pushed until approved |

## Data

- `world_meals`: same document shape as `meals`, plus `cuisine`
  (`italian`, `asian`, `mexican`, `american`). Ids are permanent, as for meals.
- `world_ingredients`: only the ingredients the Egyptian catalogue lacks
  (about 25 to 30: soy sauce, ginger, noodles, tortillas' flour is already
  there, oregano, canned corn and so on). Staples such as rice, onion, garlic,
  chicken and tomato keep their existing ids and are shared.
- Both carry the existing fields: nutrition per 100 g, allergen tags, price
  in EGP per 100 g, source and review date. Nothing about prices or nutrition
  is invented: nutrition from a reference table, prices from current Egyptian
  shop prices, both dated, as the existing ingredients are.
- `firestore.rules`: public read for the two new collections, no writes. This
  is a production deploy of the rules, and is Menna's explicit step.
- `seed_firestore.js` seeds both from new files under `seed/seed_data/`.
  Running it against production is also Menna's explicit step.
- `Meal.fromJson` reads `cuisine` and treats a missing one as `egyptian`, so
  old and new documents both parse.

## App

- `mealsProvider` keeps meaning "the Egyptian catalogue", so the 17 places
  that browse, filter, generate and pick keep working unchanged.
- New `worldMealsProvider` reads `world_meals`.
- New `allMealsProvider` joins the two, and the places that **look a meal up
  by id** switch to it: the planner and its totals, the shopping list, the
  meal detail screen, favorites, history and progress. Without that, a World
  dish added to the plan would vanish from it.
- Ingredients are merged the same way, so cost, nutrition and the shopping
  list work for both.
- New screen `/world`: kitchen chips, Surprise me for the chosen kitchen with
  the same price cap and category filters, a cupboard search and a budget
  search over the World pool. These reuse the existing screens by giving
  them a meal pool, with Egyptian as the default, so there is no second copy
  of any of them.
- Meal detail shows the kitchen as a small label. Nothing else changes there.

## Content rules for the first 24

- Cheap and cupboard-friendly: target a median under 35 EGP per serving and
  none above 60, computed by the same cost engine as the Egyptian dishes.
- Made from things sold in ordinary Egyptian shops. A dish that needs a
  specialist ingredient is dropped, not stocked.
- Bilingual names and steps, in the house dialect rules, no em dashes.
- Nutrition computed from ingredients, with the existing plausibility gate on
  frying fat, so a figure that cannot be right does not ship.

## Failure modes

- Collections empty or unreachable: the World card hides itself, nothing else
  is affected.
- An old plan references a World dish on a device that lacks the collection:
  the day shows an unavailable dish, not a crash.
- A dish with a missing ingredient price: shown as partial cost, as today.

## Testing

- Unit: the join of the two catalogues, the lookup by id across both, the
  cuisine default, and that the Egyptian pool never contains a World dish.
- Data: a script that checks every World recipe for pork, alcohol, missing
  prices and missing allergen tags before it can be seeded.
- Device: the 1.0 app, pointed at the real project after seeding, must show
  no change. That is the test that protects the live app.

## Not in this change

AI-generated recipes, user-made recipes, other cuisines, mixing World dishes
into the generated plan, and any change to the store listing. The listing
stays Egyptian first; one line mentioning World Kitchen can follow once it is
live.

## Open for Menna

The name, the four kitchens, the size of the first batch, and whether a World
dish may ever appear in the generated weekly plan.
