// Fills cost, nutrition and allergen tags into
// seed/world_seed_data/world_meals.json with the same calculators the app
// uses at runtime (RecipeCostCalculator, RecipeNutritionCalculator,
// deriveRecipeTags). The ingredient pool is the Egyptian catalogue plus
// world_ingredients.json, which is exactly what the app will merge.
//
// Not a real test: no `_test.dart` suffix, so a plain `flutter test` skips
// it. Run explicitly from `app/` after tools/world_kitchen/build.py:
//   flutter test test/tool_compute_world.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/budget/recipe_cost_calculator.dart';
import 'package:molokheya/core/nutrition/allergen_derivation_service.dart';
import 'package:molokheya/core/nutrition/recipe_nutrition_calculator.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';

const _egyptIngredientsPath = '../seed/seed_data/ingredients.json';
const _worldIngredientsPath = '../seed/world_seed_data/world_ingredients.json';
const _worldMealsPath = '../seed/world_seed_data/world_meals.json';

Future<Map<String, Ingredient>> _load(String path) async {
  final raw = jsonDecode(await File(path).readAsString()) as List<dynamic>;
  return {
    for (final r in raw)
      (r as Map<String, dynamic>)['id'] as String: Ingredient.fromJson(r['id'] as String, r),
  };
}

void main() {
  test('compute cost, nutrition and tags for world meals', () async {
    final ingredientsById = {
      ...await _load(_egyptIngredientsPath),
      ...await _load(_worldIngredientsPath),
    };

    final mealsRaw = jsonDecode(await File(_worldMealsPath).readAsString()) as List<dynamic>;
    final updated = <Map<String, dynamic>>[];
    final incomplete = <String>[];
    final today = DateTime.now().toIso8601String().split('T').first;

    for (final raw in mealsRaw) {
      final json = Map<String, dynamic>.from(raw as Map);
      final id = json['id'] as String;
      final meal = Meal.fromJson(id, json);

      final cost = calculateRecipeCost(meal: meal, ingredientsById: ingredientsById);
      final nutrition = calculateRecipeNutrition(meal: meal, ingredientsById: ingredientsById);
      final tags = deriveRecipeTags([
        for (final ref in meal.ingredients)
          if (ingredientsById[ref.ingredientId] != null) ingredientsById[ref.ingredientId]!,
      ]);

      json['nutrition_per_serving'] = nutrition.perServing?.toJson();
      json['tags'] = tags.toJson();
      json['nutrition_source'] = 'computed_from_ingredients';
      json['nutrition_status'] = 'calculated';
      json['nutrition_reviewed_date'] = today;
      json['nutrition_data_complete'] = nutrition.isComplete;
      json['nutrition_missing_ingredient_ids'] = nutrition.missingIngredientIds;
      json['cost_per_serving'] = cost.perServing?.toJson();
      json['cost_source'] = 'computed_from_ingredients';
      json['cost_status'] = 'calculated';
      json['cost_data_complete'] = cost.isComplete;
      json['cost_missing_ingredient_ids'] = cost.missingIngredientIds;

      if (!cost.isComplete || !nutrition.isComplete) incomplete.add(id);
      updated.add(json);
    }

    const encoder = JsonEncoder.withIndent('  ');
    await File(_worldMealsPath).writeAsString('${encoder.convert(updated)}\n');

    // ignore: avoid_print
    print('Computed ${updated.length} world meals, ${incomplete.length} incomplete.');
    if (incomplete.isNotEmpty) {
      // ignore: avoid_print
      print('Incomplete: ${incomplete.join(', ')}');
    }
    expect(updated.length, mealsRaw.length);
  });
}
