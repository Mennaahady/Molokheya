# International Kitchens: price research for the new ingredients

Researched 2026-10-21 for the 40-dish design in
`2026-10-21-world-kitchen-design.md`. Prices are Egyptian supermarket listings
(a large retailer first, an online grocery second), read from search snapshots that carry
no date. Every row ends up `price_status: draft`, like the 88 existing
ingredients, and needs one live check against a retailer app before it is seeded.

## How the numbers were chosen

- **Unit.** EGP per 100 g, as the existing records use. Liquids are converted
  with a density (oil 0.92, soy sauce 1.2).
- **Which pack.** The cheapest listed pack of an ordinary brand. Promotional
  prices are not used, so a "was 47.50, now 32.99" line is read as 47.50 or the
  next ordinary price.
- **Drained and peeled.** Nutrition and recipe weights are for the part that
  is eaten, so a price is per 100 g of that part, not of the pack. A canned
  good is priced per 100 g drained (the liquid is not food): kidney beans 17
  (can 240 g), sweet corn 17 (can 250 g), tuna 43 (tin 140 g). Banana is 9.5
  per 100 g peeled, from 6 per 100 g with the peel.
- **Sourced or estimated.** `sourced` means a listing was found. `estimate`
  means none was, and the number is an analogy to a record that already exists.
  The app must not present an estimate as a shop price.
- **Spices.** The existing spices are priced like a spice seller (cumin is 28
  per 100 g). Supermarket jars cost more per 100 g, so spices below are the
  cheapest listed pack, and a spice seller will usually beat them.

## Prices

| Id | Pack found | EGP per 100 g | Basis | Unit for recipes |
|---|---|---|---|---|
| pasta_spaghetti | 400 g at 14.99 (Lametna), 14.50 (El-Maleka) | 3.75 | sourced | grams |
| tuna_canned | 185 g tin at 55.00 (Blue Mare) to 64.99 (Dolphin), about 60 | 43 | sourced, per 100 g drained | tin 140 g drained |
| mozzarella | 250 g at 39.99 (large retailer), 500 g at 85.00 (online grocery) | 17 | sourced | grams |
| olive_oil | 500 ml extra virgin at 326.99 (Zitouna), 329.50 (Sinai) | 72 | sourced | tbsp 13.5 g |
| apple | local apple 500 g at 37.50 | 8 | sourced | piece 180 g |
| banana | balady 500 g at 30.00 with the peel (6 per 100 g) | 9.5 | sourced, per 100 g peeled | piece 120 g peeled |
| tortilla_wrap | Breadway 450 g at 54.95, Deli Sun 8 pieces 320 g at 102.95 | 12.5 | sourced | piece 40 g |
| kidney_beans_canned | 400 g can at 37.99 (A.M.R), 42.99 (Hafsa), about 240 g drained | 17 | sourced, per 100 g drained | can 240 g drained |
| sweet_corn_canned | 400 g can at 42.50 (Amr), 46.50 (Tolido), about 250 g drained | 17 | sourced, per 100 g drained | can 250 g drained |
| paprika | Haj Arafa 100 g at 26.50, 250 g at 66.25 | 26.5 | sourced | tsp 2.5 g |
| cinnamon_ground | Haj Arafa 250 g at 82.50 | 33 | sourced | tsp 2.6 g |
| soy_sauce | Zumra dark 150 ml at 67.50 | 38 | sourced | tbsp 18 g |
| ginger_fresh | 500 g at 85.00 | 17 | sourced | tsp grated 2 g |
| sesame_oil | Presto 250 ml at 149.50 | 65 | sourced | tsp 4.5 g |
| sumac | Haj Arafa 250 g at 95.00, Abu Auf 75 g at 52.99 | 38 | sourced, large pack | tsp 2 g |
| seven_spice | Haj Arafa 100 g at 35.00, 250 g at 87.50 | 35 | sourced | tsp 2 g |
| turmeric | Rehana 70 g at 53.99 | 77 | sourced, only pack found | tsp 3 g |
| oregano_dried | Bab Elsham 20 g at 48.99 | 245 | sourced, only pack found | tsp 1 g |
| basil_dried | Bab Elsham 15 g at 45.50 or 19.50 (the two pages disagree) | 130 | sourced, conflicting, low end used | tsp 0.7 g |
| mint_fresh | no retail listing; wholesale mint is 7.50 per kg | 14 | estimate, same as parsley | bunch 40 g |
| zaatar | no listing for the mixed spice; the 14.99 per 100 g found is fresh thyme | 45 | estimate | tbsp 6 g |

21 rows: 19 sourced, 2 estimates (mint_fresh, zaatar). Both estimates are for
items used in small amounts, so they move a dish by under 1 EGP.

## Changes to the design that the research forced

1. **Egg noodles dropped.** The only listing is 454 g at 155.99, about 34 per
   100 g, ten times the price of spaghetti. Chow mein uses spaghetti, as most
   Egyptian kitchens do. No instant noodles ingredient is added either.
2. **Spring onion dropped.** No retail price exists, and the existing `onion`
   does the same job in egg fried rice, soup and stir-fry.
3. **Spring roll wrapper dropped.** The existing `phyllo_dough` is used.
4. **Ingredients go from about 25 to 21**, and 19 of them have a real shop
   price.
5. **Olive oil is the expensive line.** At 72 per 100 g, one tablespoon costs
   about 9.7 EGP. Recipes should use `vegetable_oil` for frying and sauteing
   and `olive_oil` only where the dish is about it: aglio e olio, bruschetta,
   tabbouleh, fattoush. A cheaper oil (pomace) has no Egyptian listing, so it is
   not assumed.
6. **Spices cost real money per jar but little per dish**: oregano is 245 per
   100 g and a teaspoon is about 2.5 EGP, so a recipe uses it by the pinch.

## Still to check live before seeding

- The 3 prices whose pack is the only one found (turmeric, oregano) or whose
  pages disagree (basil).
- Tuna and mozzarella move with promotions, so confirm both on the app.
- `mint_fresh` and `zaatar` need a real price from a greengrocer and a spice
  seller. Until then they stay estimates and are labelled so in the data.

## Sources

Category and product pages of a large Egyptian retailer for spices, canned
goods, pasta, fruit and oil, and online grocery listings for mozzarella,
tortillas and soy sauce, all read on 2026-10-21 through search snapshots.
