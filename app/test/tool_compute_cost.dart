// Bakes real per-serving cost and review metadata into
// seed/seed_data/meals.json — computed by the exact same
// RecipeCostCalculator the app uses at runtime, so the seed data and the
// live recalculation path can never silently drift apart.
//
// Not a real test — deliberately named without the `_test.dart` suffix so a
// plain `flutter test` run doesn't pick it up. Run explicitly from `app/`:
//   flutter test test/tool_compute_cost.dart
//
// Requires `flutter test` (not `dart run`) for consistency with the other
// tool_*.dart scripts in this folder, even though this one doesn't touch
// dart:ui.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/budget/recipe_cost_calculator.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';

const _ingredientsPath = '../seed/seed_data/ingredients.json';
const _mealsPath = '../seed/seed_data/meals.json';

void main() {
  test('compute cost for seed meals', () async {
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

      final costResult = calculateRecipeCost(meal: meal, ingredientsById: ingredientsById);

      json['cost_per_serving'] = costResult.perServing?.toJson();
      json['cost_source'] = 'computed_from_ingredients';
      json['cost_status'] = 'calculated';
      json['cost_data_complete'] = costResult.isComplete;
      json['cost_missing_ingredient_ids'] = costResult.missingIngredientIds;

      if (costResult.isComplete) {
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
    print('Computed cost for ${updatedMeals.length} meals: '
        '$completeCount complete, $incompleteCount incomplete.');
    if (incompleteMealIds.isNotEmpty) {
      // ignore: avoid_print
      print('Incomplete (missing ingredient price/conversion): ${incompleteMealIds.join(', ')}');
    }

    expect(updatedMeals.length, mealsRaw.length);
  });
}
