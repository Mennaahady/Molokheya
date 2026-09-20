// Dev-only data-quality report for the nutrition seed data — reads
// ingredients.json and meals.json as they currently stand (run
// tool_compute_nutrition.dart first if meals.json hasn't been computed
// yet) and prints every issue it finds. Never silently drops a problem:
// each check below always prints its count, even when it's zero, so an
// empty section reads as "checked, found nothing" rather than "not run."
//
// Not a real test — deliberately named without the `_test.dart` suffix so a
// plain `flutter test` run doesn't pick it up. Run explicitly from `app/`:
//   flutter test test/tool_nutrition_data_quality.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/unit_conversion_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';

const _ingredientsPath = '../seed/seed_data/ingredients.json';
const _mealsPath = '../seed/seed_data/meals.json';

/// A recipe's per-serving calories above this is implausible for a single
/// home-cooked serving and almost certainly a data-entry error (wrong
/// unit, wrong quantity) rather than a genuinely huge dish.
const double _implausibleServingCalories = 1500;

/// Same idea per 100g of a raw/prepared ingredient — pure fat/oil tops out
/// around 900 kcal/100g, so anything above this is suspect.
const double _implausibleIngredientCalories = 900;

/// An ingredient with at least this share of its own calories from fat is a
/// near-pure fat — oil, ghee, butter — as opposed to a food that merely
/// contains fat. Derived from the nutrition data rather than a hand-kept
/// list of ingredient ids, so a new oil is covered the day it is added.
const double _pureFatCalorieShare = 0.85;

/// When near-pure fats together supply more than this share of a recipe's
/// calories, the recipe is worth a human look. Not automatically wrong —
/// Kahk really is mostly ghee and an oil-dressed salad really is mostly
/// oil, because that fat is eaten — but it is the signature of a *cooking
/// medium* being counted as eaten, the bug that had Ta'meya at 74% oil and
/// 1304 kcal/serving. Anything listed here needs either a
/// `consumed_fraction` on the frying oil or a deliberate decision that the
/// fat really does end up on the plate.
///
/// Deliberately narrow: an earlier version of this check flagged *any*
/// dominant ingredient and matched 46 of 95 recipes (chicken dominating a
/// chicken dish), which is noise nobody reads. Fat is the only thing in
/// this catalogue that gets used as a medium and then poured away.
const double _suspiciousFatCalorieShare = 0.35;

void main() {
  test('nutrition data quality report', () async {
    final ingredientsRaw = jsonDecode(await File(_ingredientsPath).readAsString()) as List<dynamic>;
    final ingredients = [
      for (final raw in ingredientsRaw)
        Ingredient.fromJson((raw as Map<String, dynamic>)['id'] as String, raw),
    ];
    final ingredientsById = {for (final i in ingredients) i.id: i};

    final mealsRaw = jsonDecode(await File(_mealsPath).readAsString()) as List<dynamic>;
    final meals = [
      for (final raw in mealsRaw) Meal.fromJson((raw as Map<String, dynamic>)['id'] as String, raw),
    ];

    final issues = <String, List<String>>{
      'Ingredients with negative nutrition values': [],
      'Ingredients with implausible calories (>$_implausibleIngredientCalories kcal/100g)': [],
      'Ingredients with inconsistent vegan/vegetarian tags (vegan but not vegetarian)': [],
      'Ingredients not yet reviewed (draft/calculated status)': [],
      'Meals with zero or missing servings': [],
      'Meals with a duplicated ingredient': [],
      'Meals with a missing unit conversion': [],
      'Meals with missing ingredient nutrition data': [],
      'Meals referencing an unknown ingredient id': [],
      'Meals with negative nutrition values': [],
      'Meals with implausible per-serving calories (>$_implausibleServingCalories kcal)': [],
      'Meals where added fats exceed '
          '${(_suspiciousFatCalorieShare * 100).round()}% of calories - check the fat is eaten, not a frying medium': [],
      'Meals not yet reviewed (draft/calculated status)': [],
    };

    for (final ingredient in ingredients) {
      final n = ingredient.nutritionPer100g;
      if (n != null) {
        final values = [n.calories, n.proteinGrams, n.carbsGrams, n.fatGrams, n.satFatGrams, n.fiberGrams, n.sugarGrams, n.sodiumMg];
        if (values.any((v) => v < 0)) {
          issues['Ingredients with negative nutrition values']!.add(ingredient.id);
        }
        if (n.calories > _implausibleIngredientCalories) {
          issues['Ingredients with implausible calories (>$_implausibleIngredientCalories kcal/100g)']!.add(ingredient.id);
        }
      }
      if (ingredient.tags.isVegan && !ingredient.tags.isVegetarian) {
        issues['Ingredients with inconsistent vegan/vegetarian tags (vegan but not vegetarian)']!.add(ingredient.id);
      }
      if (ingredient.nutritionStatus == NutritionReviewStatus.draft ||
          ingredient.nutritionStatus == NutritionReviewStatus.calculated) {
        issues['Ingredients not yet reviewed (draft/calculated status)']!.add(ingredient.id);
      }
    }

    for (final meal in meals) {
      if (meal.servingsDefault <= 0) {
        issues['Meals with zero or missing servings']!.add(meal.id);
      }

      // Calorie contributions on the same eaten basis the nutrition
      // calculator uses, split into near-pure fats and everything else, so
      // a correctly-tagged frying bath no longer looks dominant.
      var totalCalories = 0.0;
      var fatCalories = 0.0;
      final fatIngredientIds = <String>[];

      final seenIngredientIds = <String>{};
      for (final ref in meal.ingredients) {
        if (!seenIngredientIds.add(ref.ingredientId)) {
          issues['Meals with a duplicated ingredient']!.add('${meal.id} (${ref.ingredientId})');
        }

        final ingredient = ingredientsById[ref.ingredientId];
        if (ingredient == null) {
          issues['Meals referencing an unknown ingredient id']!.add('${meal.id} (${ref.ingredientId})');
          continue;
        }
        if (ingredient.nutritionPer100g == null) {
          issues['Meals with missing ingredient nutrition data']!.add('${meal.id} (${ref.ingredientId})');
          continue;
        }
        final grams = convertToGrams(ingredient: ingredient, quantity: ref.quantity, unit: ref.unit);
        if (grams == null) {
          issues['Meals with a missing unit conversion']!.add('${meal.id} (${ref.ingredientId} / ${ref.unit})');
          continue;
        }

        final n = ingredient.nutritionPer100g!;
        final eatenCalories = n.calories * (grams * ref.consumedFraction) / 100;
        totalCalories += eatenCalories;
        if (n.calories > 0 && (n.fatGrams * 9) / n.calories >= _pureFatCalorieShare) {
          fatCalories += eatenCalories;
          fatIngredientIds.add(ref.ingredientId);
        }
      }

      if (totalCalories > 0 && fatCalories / totalCalories > _suspiciousFatCalorieShare) {
        issues['Meals where added fats exceed '
                '${(_suspiciousFatCalorieShare * 100).round()}% of calories - check the fat is eaten, not a frying medium']!
            .add('${meal.id} (${fatIngredientIds.join(" + ")} '
                '${(fatCalories / totalCalories * 100).round()}%)');
      }

      final n = meal.nutritionPerServing;
      if (n != null) {
        final values = [n.calories, n.proteinGrams, n.carbsGrams, n.fatGrams, n.satFatGrams, n.fiberGrams, n.sugarGrams, n.sodiumMg];
        if (values.any((v) => v < 0)) {
          issues['Meals with negative nutrition values']!.add(meal.id);
        }
        if (n.calories > _implausibleServingCalories) {
          issues['Meals with implausible per-serving calories (>$_implausibleServingCalories kcal)']!.add(meal.id);
        }
      }

      if (meal.nutritionStatus == NutritionReviewStatus.draft || meal.nutritionStatus == NutritionReviewStatus.calculated) {
        issues['Meals not yet reviewed (draft/calculated status)']!.add(meal.id);
      }
    }

    final totalIssues = issues.values.fold<int>(0, (sum, list) => sum + list.length);

    // ignore: avoid_print
    print('=== Nutrition data-quality report ===');
    // ignore: avoid_print
    print('${ingredients.length} ingredients, ${meals.length} meals checked.\n');
    for (final entry in issues.entries) {
      // ignore: avoid_print
      print('${entry.key}: ${entry.value.length}');
      if (entry.value.isNotEmpty) {
        // ignore: avoid_print
        print('  ${entry.value.join(', ')}');
      }
    }
    // ignore: avoid_print
    print('\nTotal issues found: $totalIssues');

    expect(ingredients, isNotEmpty);
    expect(meals, isNotEmpty);
  });
}
