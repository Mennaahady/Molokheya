# International Kitchens: the 40 dishes for review

Drafted 2026-10-21 for Menna to check, dish by dish, before anything is
seeded. The recipes were drafted by Claude sessions and are checked by a
person before they ship; nothing here is in Firestore and the app does not
generate recipes. Design: `2026-10-21-world-kitchen-design.md`. Prices:
`2026-10-21-world-kitchen-prices.md`.

## How these numbers were made

Cost and nutrition come from the same formulas the app uses
(`calculateRecipeCost`, `calculateRecipeNutrition`), applied to the 88
Egyptian ingredients plus the 21 new ones. This table was produced by a Python
copy of those formulas, because Flutter is not installed where it was
built. The copy gives identical cost and calories to the Dart code on all 117
existing Egyptian meals (0 differences), but the official run is still
`flutter test test/tool_compute_world.dart` from `app/` in PowerShell, which
rewrites `world_meals.json`. Prices are draft until checked on the live
Carrefour app.

## Targets

| Target | Result |
|---|---|
| Median under 35 EGP per serving | **19.1** (Italian 12.9, Mexican 29.4, Asian 20.8, Lebanese 17.1) |
| None above 60 EGP | **None**, highest is 45.1 (Spaghetti with Tuna) |
| No pork or alcohol | None, checked by the gate in the ingredients, tags and all text |
| Every price present | All 21 new ingredients are priced and all 40 dishes cost out completely |

Nothing is over target, so no quantity change is needed. Four dishes sit above
35 EGP and are the only ones worth a look if you want the set cheaper:

| Dish | EGP | Where the money is | Optional change |
|---|---|---|---|
| Spaghetti with Tuna | 45.1 | 2 tins of tuna, 21.5 per serving | 1 tin instead of 2: 30.1 EGP, but protein falls from 35 g to about 25 g |
| Chicken Fajitas | 39.4 | 350 g chicken, 21 per serving | 300 g chicken: 36.4 EGP |
| Beef Tacos | 38.9 | 250 g mince plus 8 tortillas | 200 g mince and 6 tortillas: 31.8 EGP |
| Beef and Pepper Stir-fry | 37.0 | 250 g beef at 37 per 100 g | 200 g beef: 32.3 EGP |

## The 40 dishes

| Kitchen | Dish | Arabic | Type | Serves | EGP per serving | kcal | Protein g |
|---|---|---|---|---|---|---|---|
| Italian | Spaghetti Aglio e Olio | سباجتي بالثوم وزيت الزيتون | mainDish | 4 | 14.6 | 500 | 13 |
| Italian | Pasta Pomodoro with Basil | مكرونة بصلصة الطماطم والريحان | mainDish | 4 | 11.4 | 518 | 15 |
| Italian | Pasta Arrabbiata | مكرونة أرابياتا الحارة | mainDish | 4 | 10.2 | 513 | 15 |
| Italian | Spaghetti with Tuna | سباجتي بالتونة والطماطم | mainDish | 4 | 45.1 | 616 | 35 |
| Italian | Pasta e Fagioli | شوربة المكرونة والفاصوليا | soupStew | 4 | 11.8 | 477 | 19 |
| Italian | Minestrone | شوربة المينستروني | soupStew | 4 | 14.0 | 394 | 13 |
| Italian | Margherita Pizza from Home Dough | بيتزا مارجريتا بعجينة البيت | mainDish | 4 | 19.5 | 652 | 25 |
| Italian | Potato and Onion Frittata | فريتاتا البطاطس والبصل | breakfast | 4 | 16.6 | 371 | 17 |
| Italian | Tomato Bruschetta | بروشيتا الطماطم | side | 4 | 11.3 | 353 | 10 |
| Italian | Apple Cake | كيكة التفاح بالقرفة | dessert | 8 | 10.8 | 380 | 6 |
| Mexican | Bean and Cheese Burrito | بوريتو الفاصوليا والجبنة | mainDish | 4 | 32.3 | 724 | 25 |
| Mexican | Chicken Quesadilla | كيساديلا الفراخ | mainDish | 4 | 32.3 | 512 | 29 |
| Mexican | Huevos Rancheros | بيض رانتشيروس | breakfast | 4 | 21.5 | 421 | 18 |
| Mexican | Mexican Red Rice | رز مكسيكي أحمر | side | 4 | 9.2 | 495 | 10 |
| Mexican | Beef Tacos | تاكو اللحمة المفرومة | mainDish | 4 | 38.9 | 530 | 21 |
| Mexican | Chicken Fajitas | فاهيتا الفراخ | mainDish | 4 | 39.4 | 550 | 30 |
| Mexican | Rice and Bean Bowl | طبق الرز والفاصوليا والذرة | mainDish | 4 | 28.9 | 477 | 13 |
| Mexican | Chicken Tortilla Soup | شوربة الفراخ بالتورتيلا | soupStew | 4 | 29.6 | 313 | 20 |
| Mexican | Mexican Corn Cup | كوب الذرة المكسيكي | side | 4 | 29.2 | 230 | 7 |
| Mexican | Churros | تشوروس بالقرفة | dessert | 4 | 13.4 | 412 | 8 |
| Asian | Egg Fried Rice | رز مقلي بالبيض | mainDish | 4 | 16.8 | 557 | 16 |
| Asian | Chicken Chow Mein | تشاو مين بالفراخ | mainDish | 4 | 26.8 | 505 | 26 |
| Asian | Vegetable Stir-fry with Rice | خضار مشوّح بالرز | mainDish | 4 | 16.5 | 525 | 11 |
| Asian | Chicken Teriyaki Rice Bowl | طبق التيرياكي بالفراخ | mainDish | 4 | 29.9 | 560 | 23 |
| Asian | Egg Drop Soup | شوربة البيض الصينية | soupStew | 4 | 15.3 | 126 | 11 |
| Asian | Chicken Congee | جونجي الفراخ (شوربة الرز) | soupStew | 4 | 17.6 | 260 | 15 |
| Asian | Sweet and Sour Chicken | فراخ بالصوص الحلو والحامض | mainDish | 4 | 33.8 | 546 | 25 |
| Asian | Beef and Pepper Stir-fry | لحمة بالفلفل الملون مشوّحة | mainDish | 4 | 37.0 | 646 | 26 |
| Asian | Vegetable Spring Rolls | سبرينج رولز بالخضار | side | 4 | 19.0 | 312 | 7 |
| Asian | Banana Fritters | فطائر الموز المقلية | dessert | 4 | 22.5 | 385 | 7 |
| Lebanese | Tabbouleh | تبولة | side | 4 | 19.1 | 225 | 6 |
| Lebanese | Fattoush | فتوش | side | 4 | 19.2 | 292 | 8 |
| Lebanese | Mujaddara | مجدّرة | mainDish | 4 | 8.1 | 507 | 16 |
| Lebanese | Batata Harra | بطاطس حرّة | side | 4 | 9.0 | 336 | 6 |
| Lebanese | Chickpea Fatteh | فتّة الحمص | mainDish | 4 | 21.6 | 519 | 20 |
| Lebanese | Lahm bi Ajeen | لحم بعجين | mainDish | 4 | 24.9 | 607 | 21 |
| Lebanese | Manakish Zaatar | مناقيش الزعتر | breakfast | 4 | 15.0 | 524 | 12 |
| Lebanese | Lebanese Chicken and Rice | رز بالفراخ على الطريقة اللبنانية | mainDish | 4 | 24.2 | 583 | 25 |
| Lebanese | Lemon Lentil and Chard Soup | شوربة العدس والسلق بالليمون | soupStew | 4 | 9.7 | 347 | 15 |
| Lebanese | Sfouf Turmeric Cake | صفوف بالكركم | dessert | 8 | 4.4 | 329 | 6 |

## Decisions for Menna

1. **Fat above 35% of calories (the gate reports it, you decide).**
   Tabbouleh is 40% olive oil and Batata Harra is 37% vegetable oil. In both
   the oil is eaten (a dressed salad, and potatoes fried in 4 spoons of oil),
   so no `consumed_fraction` is set. Say if you want Batata Harra at 0.8
   because some oil stays in the pan.
2. **Tortilla weight.** The data says 45 g a piece. The price research found
   Deli Sun at 8 pieces for 320 g, which is 40 g. At 40 g, the six tortilla
   dishes get 2 to 4% cheaper and lighter. The gate lists this until one is chosen.
3. **Frying oil: two of the four fractions look low.** Each frying recipe
   counts a share of the oil bath as eaten. Measured as the oil absorbed
   against the weight of the food fried, the Egyptian precedents are
   Balah el Sham 9%, Ta'meya 11% and Zalabya 15%. The four here are:

   | Dish | Fraction now | Absorbed | Check | If raised |
   |---|---|---|---|---|
   | Churros | 0.10 | 8% | in line with Balah el Sham, also choux | keep |
   | Sweet and Sour Chicken | 0.10 | 9% | batter-coated chicken, plausible | keep |
   | Vegetable Spring Rolls | 0.10 | 4% | low for a fried pastry | 0.20 gives 385 kcal, up from 312 |
   | Banana Fritters | 0.12 | 5% | low for a batter fritter | 0.25 gives 479 kcal, up from 385 |

   I have not changed any of them. Your call, ideally after one real batch.
4. **Estimated prices.** Fresh mint and zaatar are guesses (about 14 and 45
   EGP per 100 g) and are labelled as estimates in the data. Each moves a
   dish by under 1 EGP.
5. **Arabic wording.** Descriptions are meant to be Egyptian dialect and steps
   plain imperative. A few descriptions drift to formal Arabic (for example
   Chicken Congee). Please read the Arabic text of every dish.
