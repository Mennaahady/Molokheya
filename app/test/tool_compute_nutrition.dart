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
