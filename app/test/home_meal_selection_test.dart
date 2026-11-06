import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/services/home_meal_selection.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';
import 'package:molokheya/data/models/weekly_plan.dart';

Meal meal(String id,
        {MealCategory category = MealCategory.mainDish,
        Cuisine cuisine = Cuisine.egyptian,
        List<MealIngredientRef> ingredients = const []}) =>
    Meal(
        id: id,
        nameEn: id,
        nameAr: id,
        category: category,
        cuisine: cuisine,
        prepTimeMin: 10,
        cookTimeMin: 20,
        servingsDefault: 4,
        steps: const [],
        ingredients: ingredients,
        tags: const IngredientTags());

void main() {
  final now = DateTime(2026, 11, 6, 12); // Friday
  final egyptian = meal('koshari');
  test('a planned world-kitchen dish takes priority over a fallback suggestion',
      () {
    final pasta = meal('pasta', cuisine: Cuisine.italian);
    final choice = chooseHomeMeal(
        plan: WeeklyPlan.empty().addMeal(day: 'fri', mealId: 'pasta'),
        meals: [egyptian, pasta],
        suggestions: [egyptian],
        now: now)!;
    expect(choice.meal.id, 'pasta');
    expect(choice.planned, isTrue);
  });
  test('today main dish takes priority over an earlier breakfast entry', () {
    final breakfast = meal('ful', category: MealCategory.breakfast);
    final choice = chooseHomeMeal(
        plan: const WeeklyPlan(days: {
          'fri': ['ful', 'koshari']
        }),
        meals: [breakfast, egyptian],
        suggestions: [egyptian],
        now: now)!;
    expect(choice.meal.id, 'koshari');
    expect(choice.planned, isTrue);
  });
  test('future plans and unknown recipe ids are not labelled as today meals',
      () {
    final choice = chooseHomeMeal(
        plan: const WeeklyPlan(days: {
          'fri': ['deleted'],
          'sat': ['koshari']
        }),
        meals: [egyptian],
        suggestions: [egyptian],
        now: now)!;
    expect(choice.planned, isFalse);
  });
  test('an unavailable catalogue has no invented meal', () {
    expect(
        chooseHomeMeal(
            plan: WeeklyPlan.empty(), meals: [], suggestions: [], now: now),
        isNull);
  });
  test('strict ingredient exclusions also apply to planned and fallback picks',
      () {
    final blocked = meal('milk_dish', ingredients: const [
      MealIngredientRef(ingredientId: 'milk', quantity: 1, unit: 'cup')
    ]);
    final profile = NutritionProfile(
        age: 30,
        heightCm: 175,
        currentWeightKg: 75,
        sex: BiologicalSex.male,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.maintain,
        targetsAreManual: true,
        targets: const NutritionTargets(
            calories: 2000,
            proteinGrams: 100,
            carbsGrams: 250,
            fatGrams: 65,
            fiberGrams: 30),
        dietaryPreferences:
            const DietaryPreferences(excludedIngredientIds: ['milk']),
        mealSlotShare: const {},
        lastUpdated: now);
    final plan = WeeklyPlan.empty().addMeal(day: 'fri', mealId: 'milk_dish');
    final choice = chooseHomeMeal(
        plan: plan,
        meals: [blocked, egyptian],
        suggestions: [blocked, egyptian],
        now: now,
        profile: profile)!;
    expect(choice.meal.id, 'koshari');
    expect(choice.planned, isFalse);
    expect(
        chooseHomeMeal(
            plan: plan,
            meals: [blocked],
            suggestions: [blocked],
            now: now,
            profile: profile),
        isNull);
  });
}
