// Bakes real per-serving nutrition, derived allergen/dietary tags, and
// review metadata into seed/seed_data/meals.json — computed by the exact
// same RecipeNutritionCalculator + AllergenDerivationService the app uses
// at runtime, so the seed data and the live recalculation path can never
// silently drift apart.
//
// Not a real test — deliberately named without the `_test.dart` suffix so a
// plain `flutter test` run doesn't pick it up. Run explicitly from `app/`:
//   flutter test test/tool_compute_nutrition.dart
//
// Requires `flutter test` (not `dart run`) for consistency with the other
// tool_*.dart scripts in this folder, even though this one doesn't touch
// dart:ui.
//
// ---------------------------------------------------------------------------
// Deep-frying oil: why four recipes carry a `consumed_fraction`
//
// A recipe that deep-fries needs a whole bath of oil in the pot, but the food
// absorbs only a slice of it and the rest is poured away. Summing the full
// bath put Ta'meya at 1304 kcal/serving with 74% of it from oil nobody eats.
// So the frying oil in those recipes carries a `consumed_fraction` — the
// share of the listed quantity that actually ends up on the plate (see
// MealIngredientRef.consumedFraction; cost deliberately ignores it, because
// the whole bottle is still bought).
//
// Each factor below is set from how much oil the *fried item* takes up —
// roughly 10-16% of its own weight for deep-fried food, higher for small or
// porous shapes — converted into a share of that recipe's bath:
//
//   taameya        0.15  436 g bath, ~595 g of patty mix: ~65 g absorbed,
//                        about 11% of the mix. Lands at 485 kcal/serving.
//   zalabya        0.18  436 g bath, small porous batter balls — the most
//                        absorbent shape here, ~78 g absorbed.
//   balah_el_sham  0.15  436 g bath, piped choux fingers: less surface area
//                        per gram than zalabya's balls.
//   koshari        0.12  218 g bath, and only the 220 g of onions (plus the
//                        garlic) are fried in it, not the rice/pasta/lentils
//                        — ~26 g absorbed by the crisp onion topping.
//
// Whole chicken: bones are not eaten either
//
// `chicken_whole` is bought by the 1,300 g bird, but its 215 kcal per 100 g is
// for meat and skin. Counting the whole bird put Molokhia with Chicken at
// 1155 kcal a serving, so seven recipes now count only what is eaten:
//
//   ferakh_mashwiya, ferakh_bel_furn   chicken_whole x 0.68 (bones are about a
//                       third of the bird; skin is eaten when grilled or roasted)
//   the five boiled dishes (molokhia_chicken, freekeh_bel_ferakh,
//   shorbet_lisan_asfour, shorbet_freekeh_bel_ferakh, shorbet_ferakh)
//                       chicken_whole x 0.5 with nutrition_variant 'skinless'.
//                       The skin comes off the boiled bird (the steps now say
//                       so) and the broth fat is left behind, so the recipe
//                       counts raw skinless meat (119 kcal per 100 g, the
//                       ingredient's `nutrition_variants.skinless`) for about
//                       half the bird's weight. It is still the same
//                       ingredient id, so pantry matching, exclusions and the
//                       shopping list are unchanged.
//
// Both shares are estimates (2026-10-24), not weighed values. Cost still
// uses the whole bird. ferakh_shish_tawook lists 600 g of cut meat,
// not a bird, so it is untouched.
//
// Roast duck (batt_bel_forn)
//
// The duck's own figures are right (404 kcal and 39.3 g fat per 100 g is USDA's
// raw duck, meat and skin), but the recipe simmers the bird for an hour and
// then roasts it, and most of that fat runs out. So the line counts 62% of the
// 1.5 kg bird as edible (about 38% meat plus 25% skin with its fat; the rest
// is bone) with nutrition_variant 'roasted': USDA's roasted meat-and-skin entry
// (337 kcal, 19.0 g protein, 28.4 g fat per 100 g cooked) scaled to the raw
// weight by the protein it keeps (11.5 / 19.0 = 0.605 of the weight is left),
// which gives 204 kcal and 17.2 g fat per 100 g raw. The recipe also said to
// serve it with rice cooked in the broth but listed no rice; 3 cups
// (0.5 cup a serving, as in molokhia_chicken) is now in the ingredients.
//
// Whole fish, pigeon and rabbit
//
// Same bone problem as the chicken. These are bought whole, and their per-100g
// figures are for the flesh, so the recipe lines carry the edible share:
//
//   white_fish    0.45  a gutted fish with its head on gives about 40-50% edible
//                       flesh (FAO fillet yields run 36-41%): sayadeya,
//                       samak_meshwi, samak_bil_forn_khodar
//   pigeon        0.55  hamam_mahshi, shorbet_hamam
//   rabbit_meat   0.65  arnab_bel_tomatem
//
// All three shares are estimates (2026-10-24), not weighed values; the fish is
// the best supported. Cost still uses the whole animal.
//
// Recipes where a fat is genuinely eaten are deliberately NOT tagged: the
// ghee in Kahk and Ghorayebah is in the dough, and an oil-dressed salad's
// oil goes in your mouth. tool_nutrition_data_quality.dart reports every
// recipe whose calories are >35% added fat, so new ones get this judgement
// call made explicitly rather than by accident.
// ---------------------------------------------------------------------------

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/allergen_derivation_service.dart';
import 'package:molokheya/core/nutrition/recipe_nutrition_calculator.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';

const _ingredientsPath = '../seed/seed_data/ingredients.json';
const _mealsPath = '../seed/seed_data/meals.json';

void main() {
  test('compute nutrition for seed meals', () async {
    final ingredientsRaw = jsonDecode(await File(_ingredientsPath).readAsString()) as List<dynamic>;
    final ingredientsById = <String, Ingredient>{
      for (final raw in ingredientsRaw)
        (raw as Map<String, dynamic>)['id'] as String: Ingredient.fromJson(raw['id'] as String, raw),
    };

    final mealsRaw = jsonDecode(await File(_mealsPath).readAsString()) as List<dynamic>;
    final updatedMeals = <Map<String, dynamic>>[];
    var completeCount = 0;
    var incompleteCount = 0;
    final incompleteMealIds = <String>[];

    for (final rawMeal in mealsRaw) {
      final json = Map<String, dynamic>.from(rawMeal as Map);
      final id = json['id'] as String;
      final meal = Meal.fromJson(id, json);

      final nutritionResult = calculateRecipeNutrition(meal: meal, ingredientsById: ingredientsById);
      final tags = deriveRecipeTags([
        for (final ref in meal.ingredients)
          if (ingredientsById[ref.ingredientId] != null) ingredientsById[ref.ingredientId]!,
      ]);

      json['nutrition_per_serving'] = nutritionResult.perServing?.toJson();
      json['tags'] = tags.toJson();
      json['nutrition_source'] = 'computed_from_ingredients';
      json['nutrition_status'] = 'calculated';
      json['nutrition_reviewed_date'] = DateTime.now().toIso8601String().split('T').first;
      json['nutrition_data_complete'] = nutritionResult.isComplete;
      json['nutrition_missing_ingredient_ids'] = nutritionResult.missingIngredientIds;

      if (nutritionResult.isComplete) {
        completeCount++;
      } else {
        incompleteCount++;
        incompleteMealIds.add(id);
      }
      updatedMeals.add(json);
    }

    const encoder = JsonEncoder.withIndent('  ');
    await File(_mealsPath).writeAsString('${encoder.convert(updatedMeals)}\n');

    // ignore: avoid_print
    print('Computed nutrition for ${updatedMeals.length} meals: '
        '$completeCount complete, $incompleteCount incomplete.');
    if (incompleteMealIds.isNotEmpty) {
      // ignore: avoid_print
      print('Incomplete (missing ingredient nutrition/conversion): ${incompleteMealIds.join(', ')}');
    }

    expect(updatedMeals.length, mealsRaw.length);
  });
}
