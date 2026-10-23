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

## The healthy pass

All 40 dishes were measured per serving, then the outliers were trimmed. The
dishes, kitchens and prices are unchanged, and the set got slightly cheaper.

| Per dish, average | Before | After |
|---|---|---|
| Sodium | 813 mg | **618 mg** |
| Calories | 453 | 429 |
| Saturated fat | 3.4 g | 2.9 g |
| Sugars | 8.0 g | 7.3 g |
| Fibre | 5.5 g | 5.6 g |
| Protein | 16.4 g | 15.8 g |

- **Sodium.** The worst dish went from 1,551 mg (Bean and Cheese Burrito) to
  861 mg, and none is above 900 mg. One teaspoon of salt in a dish for
  four is 581 mg per serving, so salt was cut to a half or a quarter teaspoon
  in the tortilla dishes and to one teaspoon in the soups, rice and stews.
  Soy sauce is halved in the teriyaki bowl and cut by a third in the
  stir-fries. The cook can always salt at the table.
- **Fat.** Cheese trimmed in the burrito, quesadilla, pizza, frittata and corn
  cup; oil trimmed in the salads, potatoes, mujaddara, fatteh and the Mexican
  mains. Every dish keeps its ingredients; the one thing removed outright is
  the sugar in the banana fritter batter.
- **Sugar.** No sugar in the banana fritter batter (honey on top), half the
  sugar in the apple cake, a third less in sfouf and the sweet and sour sauce,
  and two fifths less in the churros coating.
- **Vegetables and pulses.** More carrot and peas in the egg fried rice, more
  carrot in the congee, sweet and sour and beef stir-fry, carrot added to the
  teriyaki bowl, peas in the Lebanese chicken and rice, a second pepper in
  the quesadilla, and half a can of kidney beans in the tacos in place of a fifth of the mince.
- **Less red meat.** Beef tacos and the beef stir-fry use 200 g instead of 250 g.
- **Protein and cost.** Protein is down about 0.6 g on average (fajitas 30 to 25 g, beef
  stir-fry 26 to 22 g) because meat and cheese were cut. The set also got
  cheaper: the median went from 19.1 to 17.6 EGP.

Not changed on purpose: spaghetti aglio e olio and the egg drop soup stay low
in fibre because that is what the dish is, and the fried desserts and spring
rolls keep their frying oil (see decision 3).

## Targets

| Target | Result |
|---|---|
| Median under 35 EGP per serving | **17.6** (Italian 12.9, Mexican 27.7, Asian 20.7, Lebanese 15.8) |
| None above 60 EGP | **None**, highest is 44.2 (Spaghetti with Tuna) |
| No pork or alcohol | None, checked by the gate in the ingredients, tags and all text |
| Every price present | All 21 new ingredients are priced and all 40 dishes cost out completely |

Nothing is over target, so no quantity change is needed. Two dishes sit above
35 EGP. Beef Tacos (36.9) is within 2 EGP of the line, so I propose no change to it.
Spaghetti with Tuna is the one worth a look if you want the set cheaper:

| Dish | EGP | Where the money is | Optional change |
|---|---|---|---|
| Spaghetti with Tuna | 44.2 | 2 tins of tuna, 21.5 per serving | 1 tin instead of 2: 29.2 EGP, but protein falls from 35 g to about 25 g |

## The 40 dishes

| Kitchen | Dish | Arabic | Type | Serves | EGP per serving | kcal | Protein g | Sodium mg | Sugars g | Fibre g |
|---|---|---|---|---|---|---|---|---|---|---|
| Italian | Spaghetti Aglio e Olio | سباجتي بالثوم وزيت الزيتون | mainDish | 4 | 14.6 | 500 | 13 | 591 | 3 | 4 |
| Italian | Pasta Pomodoro with Basil | مكرونة بصلصة الطماطم والريحان | mainDish | 4 | 11.4 | 518 | 15 | 601 | 10 | 6 |
| Italian | Pasta Arrabbiata | مكرونة أرابياتا الحارة | mainDish | 4 | 10.2 | 513 | 15 | 605 | 9 | 6 |
| Italian | Spaghetti with Tuna | سباجتي بالتونة والطماطم | mainDish | 4 | 44.2 | 610 | 35 | 630 | 6 | 5 |
| Italian | Pasta e Fagioli | شوربة المكرونة والفاصوليا | soupStew | 4 | 11.8 | 477 | 19 | 611 | 7 | 11 |
| Italian | Minestrone | شوربة المينستروني | soupStew | 4 | 14.0 | 394 | 13 | 625 | 9 | 11 |
| Italian | Margherita Pizza from Home Dough | بيتزا مارجريتا بعجينة البيت | mainDish | 4 | 17.4 | 615 | 23 | 760 | 5 | 4 |
| Italian | Potato and Onion Frittata | فريتاتا البطاطس والبصل | breakfast | 4 | 15.5 | 326 | 16 | 502 | 3 | 3 |
| Italian | Tomato Bruschetta | بروشيتا الطماطم | side | 4 | 11.3 | 353 | 10 | 702 | 5 | 7 |
| Italian | Apple Cake | كيكة التفاح بالقرفة | dessert | 8 | 10.3 | 316 | 6 | 140 | 17 | 3 |
| Mexican | Bean and Cheese Burrito | بوريتو الفاصوليا والجبنة | mainDish | 4 | 26.3 | 570 | 19 | 861 | 6 | 8 |
| Mexican | Chicken Quesadilla | كيساديلا الفراخ | mainDish | 4 | 31.2 | 457 | 27 | 782 | 5 | 4 |
| Mexican | Huevos Rancheros | بيض رانتشيروس | breakfast | 4 | 21.2 | 390 | 18 | 730 | 7 | 4 |
| Mexican | Mexican Red Rice | رز مكسيكي أحمر | side | 4 | 9.2 | 495 | 10 | 608 | 6 | 5 |
| Mexican | Beef Tacos | تاكو اللحمة المفرومة | mainDish | 4 | 36.9 | 464 | 19 | 855 | 8 | 7 |
| Mexican | Chicken Fajitas | فاهيتا الفراخ | mainDish | 4 | 33.4 | 434 | 25 | 778 | 9 | 5 |
| Mexican | Rice and Bean Bowl | طبق الرز والفاصوليا والذرة | mainDish | 4 | 28.9 | 477 | 13 | 726 | 8 | 9 |
| Mexican | Chicken Tortilla Soup | شوربة الفراخ بالتورتيلا | soupStew | 4 | 28.1 | 278 | 19 | 682 | 7 | 4 |
| Mexican | Mexican Corn Cup | كوب الذرة المكسيكي | side | 4 | 27.3 | 189 | 7 | 694 | 7 | 4 |
| Mexican | Churros | تشوروس بالقرفة | dessert | 4 | 13.2 | 388 | 8 | 183 | 10 | 2 |
| Asian | Egg Fried Rice | رز مقلي بالبيض | mainDish | 4 | 17.9 | 573 | 16 | 594 | 5 | 5 |
| Asian | Chicken Chow Mein | تشاو مين بالفراخ | mainDish | 4 | 26.8 | 505 | 26 | 807 | 6 | 5 |
| Asian | Vegetable Stir-fry with Rice | خضار مشوّح بالرز | mainDish | 4 | 14.8 | 522 | 10 | 539 | 8 | 6 |
| Asian | Chicken Teriyaki Rice Bowl | طبق التيرياكي بالفراخ | mainDish | 4 | 28.1 | 561 | 23 | 542 | 11 | 3 |
| Asian | Egg Drop Soup | شوربة البيض الصينية | soupStew | 4 | 15.3 | 126 | 11 | 851 | 1 | 1 |
| Asian | Chicken Congee | جونجي الفراخ (شوربة الرز) | soupStew | 4 | 17.9 | 266 | 16 | 730 | 3 | 2 |
| Asian | Sweet and Sour Chicken | فراخ بالصوص الحلو والحامض | mainDish | 4 | 34.0 | 540 | 25 | 334 | 12 | 4 |
| Asian | Beef and Pepper Stir-fry | لحمة بالفلفل الملون مشوّحة | mainDish | 4 | 31.2 | 625 | 22 | 556 | 6 | 5 |
| Asian | Vegetable Spring Rolls | سبرينج رولز بالخضار | side | 4 | 19.0 | 312 | 7 | 829 | 5 | 4 |
| Asian | Banana Fritters | فطائر الموز المقلية | dessert | 4 | 22.3 | 361 | 7 | 138 | 21 | 4 |
| Lebanese | Tabbouleh | تبولة | side | 4 | 16.7 | 195 | 6 | 616 | 6 | 9 |
| Lebanese | Fattoush | فتوش | side | 4 | 16.8 | 263 | 8 | 802 | 9 | 9 |
| Lebanese | Mujaddara | مجدّرة | mainDish | 4 | 7.8 | 476 | 16 | 592 | 6 | 8 |
| Lebanese | Batata Harra | بطاطس حرّة | side | 4 | 8.8 | 305 | 6 | 602 | 3 | 7 |
| Lebanese | Chickpea Fatteh | فتّة الحمص | mainDish | 4 | 21.0 | 429 | 18 | 834 | 11 | 12 |
| Lebanese | Lahm bi Ajeen | لحم بعجين | mainDish | 4 | 24.8 | 607 | 21 | 631 | 5 | 5 |
| Lebanese | Manakish Zaatar | مناقيش الزعتر | breakfast | 4 | 15.0 | 524 | 12 | 614 | 4 | 6 |
| Lebanese | Lebanese Chicken and Rice | رز بالفراخ على الطريقة اللبنانية | mainDish | 4 | 25.4 | 572 | 27 | 623 | 3 | 4 |
| Lebanese | Lemon Lentil and Chard Soup | شوربة العدس والسلق بالليمون | soupStew | 4 | 9.7 | 347 | 15 | 701 | 5 | 9 |
| Lebanese | Sfouf Turmeric Cake | صفوف بالكركم | dessert | 8 | 4.2 | 305 | 6 | 121 | 14 | 2 |

## Decisions for Menna

1. **Still above the limits the gate watches.** Apple Cake (17 g sugars)
   and Banana Fritters (21 g) are mostly fruit sugar, and the fritters
   have honey on top. Churros is 37% fat because butter is in the dough
   and the oil is absorbed. Frittata (49%) and Huevos Rancheros (48%) are egg
   dishes. All are eaten fat or sugar, so I left them. Say if you want any
   cut further.
2. **Tortilla weight: decided, 40 g a piece.** The price research found Deli Sun
   at 8 pieces for 320 g, which is 40 g, so the data now says 40 g. The six
   tortilla dishes are 2 to 5% lighter and about 1 EGP cheaper: Bean and Cheese
   Burrito 570 to 547 kcal, Chicken Quesadilla 457 to 433, Beef Tacos 464 to 440,
   Chicken Fajitas 434 to 411, Huevos Rancheros 390 to 375, Chicken Tortilla Soup
   278 to 270.
3. **Frying oil: decided, the two low fractions are raised.** Each frying recipe
   counts a share of the oil bath as eaten. Measured as the oil absorbed against
   the weight of the food fried, the Egyptian precedents are Balah el Sham 9%,
   Ta'meya 11% and Zalabya 15%. Spring Rolls were at 4% and Banana Fritters at 5%,
   both low, so a figure that flatters the dish was replaced with a defensible one:

   | Dish | Fraction | Calories per serving |
   |---|---|---|
   | Churros | 0.10, kept | unchanged |
   | Sweet and Sour Chicken | 0.10, kept | unchanged |
   | Vegetable Spring Rolls | 0.10 to 0.20 | 312 to 385 |
   | Banana Fritters | 0.12 to 0.25 | 361 to 455 |

   Both dishes now sit above the 35% fat line the gate watches (38% and 40%).
   That is honest: they are fried. It is still an estimate. One real batch,
   weighing the oil before and after, would settle it.
4. **Estimated prices.** Fresh mint and zaatar are guesses (about 14 and 45
   EGP per 100 g) and are labelled as estimates in the data. Each moves a
   dish by under 1 EGP.
5. **Arabic wording.** Descriptions are meant to be Egyptian dialect and steps
   plain imperative. A few descriptions drift to formal Arabic (for example
   Chicken Congee). Please read the Arabic text of every dish, including the
   steps I changed in the healthy pass: tacos, teriyaki bowl, beef stir-fry,
   banana fritters and Lebanese chicken and rice.
   **Pass done 2026-10-23:** I read all 40 descriptions and fixed the four that
   drifted to formal Arabic (لفائف, مناسبة, أصيل, حادّة became لفّات, تنفع,
   على أصوله, منعشة). The rest were already dialect. The steps are left as plain
   imperative on purpose. A native reader should still check them.
