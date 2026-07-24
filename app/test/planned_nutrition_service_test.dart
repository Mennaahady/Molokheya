import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/planned_nutrition_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/weekly_plan.dart';

Meal _mealWithCalories(String id, double calories) => Meal(
      id: id,
      nameAr: id,
      nameEn: id,
      category: MealCategory.mainDish,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 1,
      steps: const [],
      ingredients: const [],
      nutritionPerServing: RecipeNutritionPerServing(
        calories: calories,
        proteinGrams: 10,
        carbsGrams: 20,
        fatGrams: 5,
        satFatGrams: 1,
        fiberGrams: 2,
        sugarGrams: 2,
        sodiumMg: 100,
        servingSizeGrams: 200,
      ),
      nutritionDataComplete: true,
    );

void main() {
  group('statusForTarget', () {
    test('within tolerance reads as near', () {
      expect(statusForTarget(planned: 1900, target: 2000), NutritionTargetStatus.near);
      expect(statusForTarget(planned: 2100, target: 2000), NutritionTargetStatus.near);
    });

    test('below the tolerance band reads as below', () {
      expect(statusForTarget(planned: 1500, target: 2000), NutritionTargetStatus.below);
    });

    test('above the tolerance band reads as above', () {
      expect(statusForTarget(planned: 2500, target: 2000), NutritionTargetStatus.above);
    });

    test('a zero or negative target is treated as near (nothing to compare against)', () {
      expect(statusForTarget(planned: 500, target: 0), NutritionTargetStatus.near);
    });
  });

  group('plannedNutritionForDay', () {
    test('sums calories across all meals planned for that day', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'sun', mealId: 'a').addMeal(day: 'sun', mealId: 'b');
      final mealsById = {'a': _mealWithCalories('a', 300), 'b': _mealWithCalories('b', 450)};

      final totals = plannedNutritionForDay(plan: plan, day: 'sun', mealsById: mealsById);

      expect(totals.calories, 750);
      expect(totals.hasIncompleteData, isFalse);
    });

    test('an unplanned day sums to zero', () {
      final plan = WeeklyPlan.empty();
      final totals = plannedNutritionForDay(plan: plan, day: 'mon', mealsById: const {});
      expect(totals.calories, 0);
    });

    test('a planned meal missing from the catalog flags the total as incomplete', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'tue', mealId: 'missing');
      final totals = plannedNutritionForDay(plan: plan, day: 'tue', mealsById: const {});
      expect(totals.hasIncompleteData, isTrue);
      expect(totals.calories, 0);
    });

    test('scales a planned meal by its recommended servings, not always 1', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'wed', mealId: 'a', mealServings: 1.5);
      final mealsById = {'a': _mealWithCalories('a', 300)};

      final totals = plannedNutritionForDay(plan: plan, day: 'wed', mealsById: mealsById);

      expect(totals.calories, 450); // 300 * 1.5
    });

    test('a manually-added meal with no servings override still counts as one serving', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'thu', mealId: 'a');
      final mealsById = {'a': _mealWithCalories('a', 300)};

      final totals = plannedNutritionForDay(plan: plan, day: 'thu', mealsById: mealsById);

      expect(totals.calories, 300);
    });
  });

  group('plannedMealDetail', () {
    test('scales ingredient quantities and macros from the recipe default to the recommended portion', () {
      const meal = Meal(
        id: 'koshari',
        nameAr: 'koshari',
        nameEn: 'koshari',
        category: MealCategory.mainDish,
        prepTimeMin: 10,
        cookTimeMin: 10,
        servingsDefault: 4,
        steps: [],
        ingredients: [
          MealIngredientRef(ingredientId: 'rice', quantity: 2, unit: 'cup'),
          MealIngredientRef(ingredientId: 'lentils', quantity: 1, unit: 'cup'),
        ],
        nutritionPerServing: RecipeNutritionPerServing(
          calories: 500,
          proteinGrams: 20,
          carbsGrams: 60,
          fatGrams: 15,
          satFatGrams: 3,
          fiberGrams: 8,
          sugarGrams: 4,
          sodiumMg: 400,
          servingSizeGrams: 300,
        ),
      );

      final detail = plannedMealDetail(meal: meal, servings: 1.5);

      // 4 default servings -> 1.5 recommended is a 0.375x ratio on ingredients.
      expect(detail.adjustedIngredients[0].quantity, closeTo(0.75, 0.001)); // 2 cups * 0.375
      expect(detail.adjustedIngredients[1].quantity, closeTo(0.375, 0.001)); // 1 cup * 0.375
      // nutritionPerServing is already per-1-serving, so it scales directly by servings.
      expect(detail.adjustedNutrition!.calories, 750); // 500 * 1.5
      expect(detail.adjustedNutrition!.proteinGrams, 30); // 20 * 1.5
    });

    test('a recipe with no nutrition data yields no adjusted nutrition, not a crash', () {
      const meal = Meal(
        id: 'no_data',
        nameAr: 'no_data',
        nameEn: 'no_data',
        category: MealCategory.side,
        prepTimeMin: 5,
        cookTimeMin: 5,
        servingsDefault: 2,
        steps: [],
        ingredients: [],
      );

      final detail = plannedMealDetail(meal: meal, servings: 1);

      expect(detail.adjustedNutrition, isNull);
    });
  });
}
