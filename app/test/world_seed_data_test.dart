import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/budget/recipe_cost_calculator.dart';
import 'package:molokheya/core/nutrition/recipe_nutrition_calculator.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';

// The data gate (tools/world_kitchen/check_world_data.py) is the full check.
// This is the part of it that belongs in the normal test run: if someone
// edits a recipe or an ingredient and forgets to recompute, or breaks a
// reference, `flutter test` says so before the seed script is ever near.
const _egyptIngredients = '../seed/seed_data/ingredients.json';
const _egyptMeals = '../seed/seed_data/meals.json';
const _worldIngredients = '../seed/world_seed_data/world_ingredients.json';
const _worldMeals = '../seed/world_seed_data/world_meals.json';

List<Map<String, dynamic>> _read(String path) =>
    (jsonDecode(File(path).readAsStringSync()) as List<dynamic>).cast<Map<String, dynamic>>();

void main() {
  final egyptIngredients = {
    for (final r in _read(_egyptIngredients)) r['id'] as String: Ingredient.fromJson(r['id'] as String, r),
  };
  final worldIngredients = {
    for (final r in _read(_worldIngredients)) r['id'] as String: Ingredient.fromJson(r['id'] as String, r),
  };
  final pool = {...egyptIngredients, ...worldIngredients};
  final rawMeals = _read(_worldMeals);
  final meals = [for (final r in rawMeals) Meal.fromJson(r['id'] as String, r)];
  final egyptMealIds = {for (final r in _read(_egyptMeals)) r['id'] as String};

  test('ten dishes for each of the four kitchens, and no Egyptian ones', () {
    for (final cuisine in [Cuisine.italian, Cuisine.mexican, Cuisine.asian, Cuisine.lebanese]) {
      expect(meals.where((m) => m.cuisine == cuisine).length, 10, reason: cuisine.name);
    }
    expect(meals.where((m) => m.cuisine == Cuisine.egyptian), isEmpty);
    expect(meals, hasLength(40));
  });

  test('ids are unique and never reuse an Egyptian dish or ingredient id', () {
    final ids = meals.map((m) => m.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.where(egyptMealIds.contains), isEmpty);
    expect(worldIngredients.keys.where(egyptIngredients.containsKey), isEmpty);
  });

  test('every dish resolves every ingredient and unit, and prices and nutrition come out complete', () {
    for (final meal in meals) {
      expect(meal.ingredients.map((r) => r.ingredientId).toSet().length, meal.ingredients.length,
          reason: '${meal.id} repeats an ingredient');
      final cost = calculateRecipeCost(meal: meal, ingredientsById: pool);
      final nutrition = calculateRecipeNutrition(meal: meal, ingredientsById: pool);
      expect(cost.missingIngredientIds, isEmpty, reason: '${meal.id} cost');
      expect(nutrition.missingIngredientIds, isEmpty, reason: '${meal.id} nutrition');
    }
  });

  test('the stored cost and nutrition are what the calculators give now', () {
    // A recipe edited without re-running tool_compute_world.dart would
    // otherwise ship with the numbers of the old recipe.
    for (final meal in meals) {
      final cost = calculateRecipeCost(meal: meal, ingredientsById: pool).perServing!.egp;
      final calories = calculateRecipeNutrition(meal: meal, ingredientsById: pool).perServing!.calories;
      expect(meal.costDataComplete, isTrue, reason: meal.id);
      expect(meal.costPerServing!.egp, closeTo(cost, 1e-6), reason: '${meal.id} stored cost is stale');
      expect(meal.nutritionPerServing!.calories, closeTo(calories, 1e-6), reason: '${meal.id} stored calories are stale');
    }
  });

  test('no pork and no alcohol in any dish or ingredient', () {
    for (final ingredient in worldIngredients.values) {
      expect(ingredient.tags.containsPork, isFalse, reason: ingredient.id);
      expect(ingredient.tags.containsAlcohol, isFalse, reason: ingredient.id);
    }
    for (final meal in meals) {
      expect(meal.tags.containsPork, isFalse, reason: meal.id);
      expect(meal.tags.containsAlcohol, isFalse, reason: meal.id);
      expect(meal.tags.isHalal, isTrue, reason: meal.id);
    }
  });

  test('median cost is under 35 EGP and no dish is over 60', () {
    final costs = [for (final m in meals) m.costPerServing!.egp]..sort();
    final median = (costs[19] + costs[20]) / 2;
    expect(median, lessThan(35));
    expect(costs.last, lessThan(60));
  });

  test('deep-fried dishes count only the oil that is eaten', () {
    for (final id in ['churros', 'sweet_sour_chicken', 'vegetable_spring_rolls', 'banana_fritters']) {
      final meal = meals.firstWhere((m) => m.id == id);
      final oil = meal.ingredients.firstWhere((r) => r.ingredientId == 'vegetable_oil');
      expect(oil.consumedFraction, lessThan(1), reason: id);
    }
  });

  test('prices that are guesses say so', () {
    for (final id in ['mint_fresh', 'zaatar']) {
      expect(worldIngredients[id]!.priceSource, 'estimated_2026_egypt_retail', reason: id);
    }
  });
}
