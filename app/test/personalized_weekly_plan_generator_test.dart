import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/meal_randomizer.dart';
import 'package:molokheya/core/nutrition/nutrition_constants.dart';
import 'package:molokheya/core/nutrition/personalized_weekly_plan_generator.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';
import 'package:molokheya/data/models/weekly_plan.dart';

const _neutralNutrition = RecipeNutritionPerServing(
  calories: 500,
  proteinGrams: 20,
  carbsGrams: 60,
  fatGrams: 15,
  satFatGrams: 5,
  fiberGrams: 5,
  sugarGrams: 5,
  sodiumMg: 400,
  servingSizeGrams: 300,
);

Meal _meal(
  String id,
  MealCategory category, {
  IngredientTags tags = const IngredientTags(),
  List<MealIngredientRef> ingredients = const [],
  RecipeCostPerServing? costPerServing,
}) =>
    Meal(
      id: id,
      nameAr: id,
      nameEn: id,
      category: category,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 2,
      steps: const [],
      ingredients: ingredients,
      tags: tags,
      nutritionPerServing: _neutralNutrition,
      costPerServing: costPerServing,
    );

NutritionProfile _profile({
  Map<String, bool> allergies = const {},
  List<String> excludedIngredientIds = const [],
  double? budgetAmountEgp,
  BudgetPeriod? budgetPeriod,
}) =>
    NutritionProfile(
      age: 30,
      heightCm: 175,
      currentWeightKg: 75,
      sex: BiologicalSex.male,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: NutritionGoal.maintain,
      targetsAreManual: true,
      targets: NutritionTargets(
        calories: 2000,
        proteinGrams: 100,
        carbsGrams: 250,
        fatGrams: 65,
        fiberGrams: 30,
        budgetAmountEgp: budgetAmountEgp,
        budgetPeriod: budgetPeriod,
      ),
      dietaryPreferences: DietaryPreferences(
        allergiesAndIntolerances: allergies,
        dietaryPreferenceKinds: const {},
        religiousPreferences: const {},
        excludedIngredientIds: excludedIngredientIds,
        dislikedIngredientIds: const [],
      ),
      mealSlotShare: const {},
      lastUpdated: DateTime(2026, 1, 1),
    );

/// A full catalog with several meals in every category, so the generator has
/// real choices to make (variety, ranking, exclusion) rather than just one
/// forced option per slot.
List<Meal> _fullCatalog() => [
      _meal('breakfast_1', MealCategory.breakfast),
      _meal('breakfast_2', MealCategory.breakfast),
      _meal('main_1', MealCategory.mainDish),
      _meal('main_2', MealCategory.mainDish),
      _meal('main_3', MealCategory.mainDish),
      _meal('soup_1', MealCategory.soupStew),
      _meal('side_1', MealCategory.side),
      _meal('side_2', MealCategory.side),
      _meal('dessert_1', MealCategory.dessert),
    ];

void main() {
  group('generatePersonalizedWeeklyPlan', () {
    test('always includes the required breakfast and main dish when the catalog has candidates', () {
      final plan = generatePersonalizedWeeklyPlan(meals: _fullCatalog(), profile: _profile());

      for (final day in weekDayOrder) {
        final ids = plan.days[day]!;
        expect(ids.any((id) => id.startsWith('breakfast_')), isTrue, reason: '$day should have a breakfast');
        expect(ids.any((id) => id.startsWith('main_')), isTrue, reason: '$day should have a main dish');
      }
    });

    test('optional categories (side, soup, dessert) are not forced onto every single day', () {
      final plan = generatePersonalizedWeeklyPlan(meals: _fullCatalog(), profile: _profile());

      final daysWithSide = weekDayOrder.where((d) => plan.days[d]!.any((id) => id.startsWith('side_'))).length;
      final daysWithSoup = weekDayOrder.where((d) => plan.days[d]!.any((id) => id.startsWith('soup_'))).length;
      final daysWithDessert =
          weekDayOrder.where((d) => plan.days[d]!.any((id) => id.startsWith('dessert_'))).length;

      expect(daysWithSide, lessThan(7));
      expect(daysWithSoup, inInclusiveRange(1, 6));
      expect(daysWithDessert, inInclusiveRange(1, 6));
    });

    test('a seeded randomizer makes generation deterministic for the same catalog and profile', () {
      final catalog = _fullCatalog();
      final profile = _profile();

      final first = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile, randomizer: MealRandomizer.seeded(7));
      final second = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile, randomizer: MealRandomizer.seeded(7));

      expect(first.days, second.days);
      expect(first.servings, second.servings);
    });

    test('different seeds can produce different eligible plans', () {
      final catalog = _fullCatalog();
      final profile = _profile();

      final plans = [
        for (var seed = 0; seed < 8; seed++)
          generatePersonalizedWeeklyPlan(meals: catalog, profile: profile, randomizer: MealRandomizer.seeded(seed)),
      ];

      final distinctMainDishChoices = plans.map((p) => p.days['mon']!.firstWhere((id) => id.startsWith('main_'))).toSet();
      expect(distinctMainDishChoices.length, greaterThan(1), reason: 'different seeds should not all pick the same main dish');
    });

    test('stores a recommended servings value for every placed meal', () {
      final plan = generatePersonalizedWeeklyPlan(meals: _fullCatalog(), profile: _profile());

      for (final day in weekDayOrder) {
        for (final mealId in plan.days[day]!) {
          expect(plan.servingsFor(day: day, mealId: mealId), isNotNull, reason: '$day/$mealId should have a servings value');
        }
      }
    });

    test('never places a meal that violates a strict allergy', () {
      final catalog = [
        ..._fullCatalog(),
        _meal('main_milk', MealCategory.mainDish, tags: const IngredientTags(containsMilk: true)),
      ];
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});

      final plan = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile);

      expect(plan.plannedMealIds, isNot(contains('main_milk')));
    });

    test('never places an excluded ingredient', () {
      final catalog = [
        ..._fullCatalog(),
        _meal(
          'main_shrimp',
          MealCategory.mainDish,
          ingredients: const [MealIngredientRef(ingredientId: 'shrimp', quantity: 1, unit: 'piece')],
        ),
      ];
      final profile = _profile(excludedIngredientIds: ['shrimp']);

      final plan = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile);

      expect(plan.plannedMealIds, isNot(contains('main_shrimp')));
    });

    test('skips a category for the day instead of violating a restriction to fill it', () {
      final catalog = [
        _meal('main_milk', MealCategory.mainDish, tags: const IngredientTags(containsMilk: true)),
      ];
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});

      final plan = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile);

      expect(plan.plannedMealIds, isEmpty);
    });

    test('prefers spreading distinct meals across the week over repeating the same one', () {
      final catalog = [
        _meal('main_1', MealCategory.mainDish),
        _meal('main_2', MealCategory.mainDish),
        _meal('main_3', MealCategory.mainDish),
      ];
      final profile = _profile();

      final plan = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile);

      final mainDishIds = weekDayOrder.map((day) => plan.days[day]!.single).toList();
      expect(mainDishIds.toSet().length, greaterThan(1), reason: 'should not always pick the same main dish');
    });

    test('an empty catalog produces an empty plan for every day', () {
      final plan = generatePersonalizedWeeklyPlan(meals: const [], profile: _profile());

      for (final day in weekDayOrder) {
        expect(plan.days[day], isEmpty);
      }
    });

    test('a day with only the two required meals still reaches the full daily calorie target', () {
      // Catalog has no side/soup/dessert candidates, so every day only ever
      // gets breakfast + main dish (2 meals) — under the old fixed-%-share
      // approach that would leave a day well short of the daily target;
      // day-level reconciliation should scale those two meals to cover it.
      final catalog = [
        _meal('breakfast_1', MealCategory.breakfast),
        _meal('main_1', MealCategory.mainDish),
      ];
      final profile = _profile(); // targets.calories: 2000

      final plan = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile);

      for (final day in weekDayOrder) {
        final dayCalories = plan.days[day]!.fold<double>(
          0,
          (sum, mealId) => sum + 500 * (plan.servingsFor(day: day, mealId: mealId) ?? 0),
        );
        expect(dayCalories, 2000, reason: '$day should reach the full daily target from just its two meals');
      }
    });
  });

  group('regenerateFromToday', () {
    test('leaves days before today exactly as they were', () {
      final catalog = _fullCatalog();
      final profile = _profile();
      final original = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile, randomizer: MealRandomizer.seeded(1));

      // 2026-01-15 is a Thursday -> weekDayOrder index 4 ('thu').
      final today = DateTime(2026, 1, 15);
      final regenerated = regenerateFromToday(
        currentPlan: original,
        meals: catalog,
        profile: profile,
        randomizer: MealRandomizer.seeded(99),
        now: today,
      );

      for (final day in ['sun', 'mon', 'tue', 'wed']) {
        expect(regenerated.days[day], original.days[day], reason: '$day is in the past and must be untouched');
      }
    });

    test('regenerates today and every day after it', () {
      final catalog = _fullCatalog();
      final profile = _profile();
      final original = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile, randomizer: MealRandomizer.seeded(1));

      final today = DateTime(2026, 1, 15); // Thursday
      final regenerated = regenerateFromToday(
        currentPlan: original,
        meals: catalog,
        profile: profile,
        randomizer: MealRandomizer.seeded(1), // same seed as `original` used for its own full-week generation
        now: today,
      );

      for (final day in ['thu', 'fri', 'sat']) {
        expect(regenerated.days[day]!.any((id) => id.startsWith('breakfast_')), isTrue);
        expect(regenerated.days[day]!.any((id) => id.startsWith('main_')), isTrue);
      }
    });
  });

  group('optimizeDayServings', () {
    test('scales every meal by the same factor toward the day calorie target', () {
      final meals = [_meal('breakfast_1', MealCategory.breakfast), _meal('main_1', MealCategory.mainDish)];
      // Both meals are 500 kcal baseline (1000 total); a 1500 kcal target
      // needs a uniform x1.5 -> 750 kcal each -> 1500 total.
      final servings = optimizeDayServings(dayMeals: meals, calorieTarget: 1500);

      expect(servings['breakfast_1'], 1.5);
      expect(servings['main_1'], 1.5);
    });

    test('a day with only two required meals still reaches the full daily target between them', () {
      // This is the bug the day-level reconciliation fixes: two 500 kcal
      // meals covering a 2000 kcal day (no optional categories that day)
      // must scale well past 1x each to cover the whole day, not just
      // whatever a fixed per-meal share would have assigned.
      final meals = [_meal('breakfast_1', MealCategory.breakfast), _meal('main_1', MealCategory.mainDish)];
      final servings = optimizeDayServings(dayMeals: meals, calorieTarget: 2000);

      expect(servings['breakfast_1'], 2.0); // clamped at the maximum
      expect(servings['main_1'], 2.0);
    });

    test('never returns a serving below the minimum, even for a very low target', () {
      final meals = [_meal('breakfast_1', MealCategory.breakfast), _meal('main_1', MealCategory.mainDish)];
      final servings = optimizeDayServings(dayMeals: meals, calorieTarget: 50);

      expect(servings['breakfast_1'], 0.5);
      expect(servings['main_1'], 0.5);
    });

    test('falls back to the baseline serving for a meal with no nutrition data, without affecting the other meal', () {
      const noData = Meal(
        id: 'no_data',
        nameAr: 'no_data',
        nameEn: 'no_data',
        category: MealCategory.side,
        prepTimeMin: 10,
        cookTimeMin: 10,
        servingsDefault: 2,
        steps: [],
        ingredients: [],
      );
      final meals = [_meal('main_1', MealCategory.mainDish), noData];
      final servings = optimizeDayServings(dayMeals: meals, calorieTarget: 1000);

      expect(servings['no_data'], 1.0);
      expect(servings['main_1'], 2.0); // all 1000 kcal of target attributed to the one meal with data
    });

    test('returns an empty map for an empty day', () {
      expect(optimizeDayServings(dayMeals: [], calorieTarget: 2000), isEmpty);
    });
  });

  group('rerollMeal', () {
    test('replaces the meal with a different one of the same category', () {
      final catalog = _fullCatalog();
      final profile = _profile();
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_1', mealServings: 1.0);

      final rerolled = rerollMeal(
        currentPlan: plan,
        day: 'mon',
        currentMealId: 'main_1',
        meals: catalog,
        profile: profile,
        randomizer: MealRandomizer.seeded(1),
      );

      expect(rerolled.days['mon'], isNot(contains('main_1')));
      expect(rerolled.days['mon']!.single, startsWith('main_'));
    });

    // Until 2026-09-23 the replacement was appended to the day, so the
    // card the user tapped showed the next meal down and the new one
    // turned up at the bottom. Rerolling breakfast looked like it had
    // become lunch.
    test('keeps the rerolled meal in its own slot rather than moving it to the end', () {
      final catalog = [
        _meal('b1', MealCategory.breakfast),
        _meal('b2', MealCategory.breakfast),
        _meal('m1', MealCategory.mainDish),
        _meal('m2', MealCategory.mainDish),
        _meal('d1', MealCategory.dessert),
      ];
      final plan = WeeklyPlan.empty()
          .addMeal(day: 'mon', mealId: 'b1', mealServings: 1.0)
          .addMeal(day: 'mon', mealId: 'm1', mealServings: 1.0)
          .addMeal(day: 'mon', mealId: 'd1', mealServings: 1.0);

      final rerolled = rerollMeal(
        currentPlan: plan,
        day: 'mon',
        currentMealId: 'b1',
        meals: catalog,
        profile: _profile(),
        randomizer: MealRandomizer.seeded(1),
      );

      expect(rerolled.days['mon'], ['b2', 'm1', 'd1']);
      expect(rerolled.servingsFor(day: 'mon', mealId: 'b1'), isNull);
      expect(rerolled.servingsFor(day: 'mon', mealId: 'b2'), isNotNull);
    });


    test('excludes the given meal ids when an alternative remains after excluding them', () {
      final catalog = _fullCatalog(); // main_1, main_2, main_3
      final profile = _profile();
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_1', mealServings: 1.0);

      final rerolled = rerollMeal(
        currentPlan: plan,
        day: 'mon',
        currentMealId: 'main_1',
        meals: catalog,
        profile: profile,
        excludedMealIds: const {'main_2'},
        randomizer: MealRandomizer.seeded(1),
      );

      expect(rerolled.days['mon']!.single, 'main_3');
    });

    test('never picks a meal that violates a strict allergy', () {
      final catalog = [
        ..._fullCatalog(),
        _meal('main_milk', MealCategory.mainDish, tags: const IngredientTags(containsMilk: true)),
      ];
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_1', mealServings: 1.0);

      for (var seed = 0; seed < 10; seed++) {
        final rerolled = rerollMeal(
          currentPlan: plan,
          day: 'mon',
          currentMealId: 'main_1',
          meals: catalog,
          profile: profile,
          randomizer: MealRandomizer.seeded(seed),
        );
        expect(rerolled.days['mon'], isNot(contains('main_milk')));
      }
    });

    test('leaves the plan unchanged when there is no eligible alternative', () {
      final catalog = [_meal('main_1', MealCategory.mainDish)];
      final profile = _profile();
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_1', mealServings: 1.0);

      final rerolled = rerollMeal(
        currentPlan: plan,
        day: 'mon',
        currentMealId: 'main_1',
        meals: catalog,
        profile: profile,
      );

      expect(identical(rerolled, plan), isTrue);
    });

    test('leaves the plan unchanged when the current meal id is not in the catalog', () {
      final catalog = _fullCatalog();
      final profile = _profile();
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'ghost_meal', mealServings: 1.0);

      final rerolled = rerollMeal(
        currentPlan: plan,
        day: 'mon',
        currentMealId: 'ghost_meal',
        meals: catalog,
        profile: profile,
      );

      expect(identical(rerolled, plan), isTrue);
    });

    test('stores a servings value for the newly picked meal', () {
      final catalog = _fullCatalog();
      final profile = _profile();
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_1', mealServings: 1.0);

      final rerolled = rerollMeal(
        currentPlan: plan,
        day: 'mon',
        currentMealId: 'main_1',
        meals: catalog,
        profile: profile,
        randomizer: MealRandomizer.seeded(1),
      );

      final newMealId = rerolled.days['mon']!.single;
      expect(rerolled.servingsFor(day: 'mon', mealId: newMealId), isNotNull);
    });

    test('re-reconciles servings across the whole day, not just the rerolled meal', () {
      // Day starts under-target (both meals left at a stale 1.0 serving,
      // as if generated before this reconciliation existed) — a reroll
      // should bring the *whole* day back on target, including the
      // sibling meal that wasn't the one rerolled.
      final catalog = _fullCatalog();
      final profile = _profile(); // targets.calories: 2000
      final plan = WeeklyPlan.empty()
          .addMeal(day: 'mon', mealId: 'breakfast_1', mealServings: 1.0)
          .addMeal(day: 'mon', mealId: 'main_1', mealServings: 1.0);

      final rerolled = rerollMeal(
        currentPlan: plan,
        day: 'mon',
        currentMealId: 'main_1',
        meals: catalog,
        profile: profile,
        randomizer: MealRandomizer.seeded(1),
      );

      expect(rerolled.servingsFor(day: 'mon', mealId: 'breakfast_1'), 2.0);
      final newMainId = rerolled.days['mon']!.firstWhere((id) => id.startsWith('main_'));
      expect(rerolled.servingsFor(day: 'mon', mealId: newMainId), 2.0);
    });

    test('leaves every other day and every other meal in the same day untouched', () {
      final catalog = _fullCatalog();
      final profile = _profile();
      final plan = WeeklyPlan.empty()
          .addMeal(day: 'mon', mealId: 'breakfast_1', mealServings: 1.0)
          .addMeal(day: 'mon', mealId: 'main_1', mealServings: 1.0)
          .addMeal(day: 'tue', mealId: 'main_2', mealServings: 1.0);

      final rerolled = rerollMeal(
        currentPlan: plan,
        day: 'mon',
        currentMealId: 'main_1',
        meals: catalog,
        profile: profile,
        randomizer: MealRandomizer.seeded(1),
      );

      expect(rerolled.days['mon'], contains('breakfast_1'));
      expect(rerolled.days['tue'], plan.days['tue']);
    });
  });

  group('currentWeekStartId', () {
    test('returns the most recent Sunday for a mid-week date', () {
      // 2026-01-15 is a Thursday; the Sunday before it is 2026-01-11.
      expect(currentWeekStartId(DateTime(2026, 1, 15)), '2026-01-11');
    });

    test('returns today itself when today is already Sunday', () {
      expect(currentWeekStartId(DateTime(2026, 1, 11)), '2026-01-11');
    });

    test('two dates in the same calendar week produce the same id', () {
      expect(currentWeekStartId(DateTime(2026, 1, 11)), currentWeekStartId(DateTime(2026, 1, 17)));
    });

    test('a date in the following week produces a different id', () {
      expect(currentWeekStartId(DateTime(2026, 1, 17)), isNot(currentWeekStartId(DateTime(2026, 1, 18))));
    });
  });

  group('optimizePlanServing', () {
    // Test H — every selected recipe starts at exactly 1 serving before
    // any target-driven adjustment; with no nutrition data (or no budget)
    // to optimize against, there's nothing to adjust away from, so the
    // baseline itself is what's returned.
    test('falls back to the 1.0 baseline when the recipe has no nutrition data', () {
      const meal = Meal(
        id: 'no_data',
        nameAr: 'no_data',
        nameEn: 'no_data',
        category: MealCategory.mainDish,
        prepTimeMin: 10,
        cookTimeMin: 10,
        servingsDefault: 2,
        steps: [],
        ingredients: [],
      );
      expect(optimizePlanServing(meal: meal, mealShareBudgetCalories: 700), 1.0);
    });

    test('falls back to the 1.0 baseline when there is no calorie budget to optimize against', () {
      final meal = _meal('main_1', MealCategory.mainDish);
      expect(optimizePlanServing(meal: meal, mealShareBudgetCalories: 0), 1.0);
    });

    test('scales toward the budget from the baseline, not from the recipe default serving', () {
      // _neutralNutrition is 500 kcal/serving; a 750 kcal budget is 1.5x.
      final meal = _meal('main_1', MealCategory.mainDish);
      expect(optimizePlanServing(meal: meal, mealShareBudgetCalories: 750), 1.5);
    });

    test('rounds to the nearest 0.25 step', () {
      final meal = _meal('main_1', MealCategory.mainDish);
      // 640 / 500 = 1.28 -> nearest 0.25 step is 1.25.
      expect(optimizePlanServing(meal: meal, mealShareBudgetCalories: 640), 1.25);
    });

    test('never returns below the minimum planned serving', () {
      final meal = _meal('main_1', MealCategory.mainDish);
      expect(optimizePlanServing(meal: meal, mealShareBudgetCalories: 50), 0.5);
    });

    test('never returns above the maximum planned serving', () {
      final meal = _meal('main_1', MealCategory.mainDish);
      expect(optimizePlanServing(meal: meal, mealShareBudgetCalories: 5000), 2.0);
    });

    // Test I — portions must respond when the target changes, not stay
    // pinned to whatever they were the first time.
    test('a lower budget produces a smaller portion than a higher budget for the same recipe', () {
      final meal = _meal('main_1', MealCategory.mainDish);
      final atHighBudget = optimizePlanServing(meal: meal, mealShareBudgetCalories: 770); // 2200 kcal * 0.35 share
      final atLowBudget = optimizePlanServing(meal: meal, mealShareBudgetCalories: 525); // 1500 kcal * 0.35 share
      expect(atLowBudget, lessThan(atHighBudget));
    });
  });

  group('weekly plan responsiveness to profile changes', () {
    test('a meal containing a newly-excluded ingredient never appears once the exclusion is added', () {
      final catalog = [
        ..._fullCatalog(),
        _meal(
          'main_shrimp_pasta',
          MealCategory.mainDish,
          ingredients: const [MealIngredientRef(ingredientId: 'shrimp', quantity: 1, unit: 'piece')],
        ),
      ];
      final withoutExclusion = _profile();
      final withExclusion = _profile(excludedIngredientIds: ['shrimp']);

      // Force selection to include the shrimp dish when it's still allowed,
      // by giving it a very high pick probability isn't available directly —
      // instead assert over many seeds that it's *possible* to be selected
      // before the exclusion, and *never* selected after.
      final everAppearsBefore = List.generate(10, (seed) {
        final plan = generatePersonalizedWeeklyPlan(
          meals: catalog,
          profile: withoutExclusion,
          randomizer: MealRandomizer.seeded(seed),
        );
        return plan.plannedMealIds.contains('main_shrimp_pasta');
      }).any((appeared) => appeared);
      expect(everAppearsBefore, isTrue, reason: 'the shrimp dish should be selectable before it is excluded');

      for (var seed = 0; seed < 10; seed++) {
        final plan = generatePersonalizedWeeklyPlan(
          meals: catalog,
          profile: withExclusion,
          randomizer: MealRandomizer.seeded(seed),
        );
        expect(plan.plannedMealIds, isNot(contains('main_shrimp_pasta')));
      }
    });

    test('lowering the calorie target lowers the servings assigned to the same catalog', () {
      final catalog = _fullCatalog();
      final highCalorieProfile = _profile();
      final lowCalorieProfile = NutritionProfile(
        age: 30,
        heightCm: 175,
        currentWeightKg: 75,
        sex: BiologicalSex.male,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.maintain,
        targetsAreManual: true,
        targets: const NutritionTargets(calories: 1200, proteinGrams: 70, carbsGrams: 130, fatGrams: 40, fiberGrams: 20),
        mealSlotShare: const {},
        lastUpdated: DateTime(2026, 1, 1),
      );

      final highPlan = generatePersonalizedWeeklyPlan(meals: catalog, profile: highCalorieProfile, randomizer: MealRandomizer.seeded(1));
      final lowPlan = generatePersonalizedWeeklyPlan(meals: catalog, profile: lowCalorieProfile, randomizer: MealRandomizer.seeded(1));

      // Same seed -> same meal selections (identical eligible pool), so any
      // servings difference is purely the portion-optimization responding
      // to the lower target.
      final mainMealId = highPlan.days['mon']!.firstWhere((id) => id.startsWith('main_'));
      expect(lowPlan.days['mon'], contains(mainMealId));
      final highServings = highPlan.servingsFor(day: 'mon', mealId: mainMealId)!;
      final lowServings = lowPlan.servingsFor(day: 'mon', mealId: mainMealId)!;
      expect(lowServings, lessThan(highServings));
    });
  });

  group('budget constraint', () {
    test('a plan with no budget set can include an expensive meal (regression guard)', () {
      final catalog = [
        _meal('breakfast_1', MealCategory.breakfast, costPerServing: const RecipeCostPerServing(egp: 5)),
        _meal('main_1', MealCategory.mainDish, costPerServing: const RecipeCostPerServing(egp: 500)),
      ];
      final profile = _profile(); // no budgetAmountEgp/budgetPeriod

      final plan = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile);

      expect(plan.plannedMealIds, contains('main_1'), reason: 'no budget means no price filtering at all');
    });

    test('a per-meal budget excludes a meal priced above it, every day', () {
      final catalog = [
        _meal('breakfast_1', MealCategory.breakfast, costPerServing: const RecipeCostPerServing(egp: 5)),
        _meal('main_cheap', MealCategory.mainDish, costPerServing: const RecipeCostPerServing(egp: 20)),
        _meal('main_expensive', MealCategory.mainDish, costPerServing: const RecipeCostPerServing(egp: 200)),
      ];
      final profile = _profile(budgetAmountEgp: 50, budgetPeriod: BudgetPeriod.perMeal);

      for (var seed = 0; seed < 10; seed++) {
        final plan = generatePersonalizedWeeklyPlan(
          meals: catalog,
          profile: profile,
          randomizer: MealRandomizer.seeded(seed),
        );
        expect(plan.plannedMealIds, isNot(contains('main_expensive')));
      }
    });

    test('a tight per-day budget can leave a required category empty for the day, rather than exceeding it', () {
      final catalog = [
        _meal('breakfast_1', MealCategory.breakfast, costPerServing: const RecipeCostPerServing(egp: 10)),
        _meal('main_1', MealCategory.mainDish, costPerServing: const RecipeCostPerServing(egp: 500)),
      ];
      // Only enough for breakfast; main dish never fits the remaining budget.
      final profile = _profile(budgetAmountEgp: 15, budgetPeriod: BudgetPeriod.perDay);

      final plan = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile);

      for (final day in weekDayOrder) {
        expect(plan.days[day], contains('breakfast_1'));
        expect(plan.days[day], isNot(contains('main_1')));
      }
    });

    test('a meal with no cost data is never disqualified by a budget', () {
      final catalog = [
        _meal('breakfast_1', MealCategory.breakfast, costPerServing: const RecipeCostPerServing(egp: 5)),
        _meal('main_no_cost', MealCategory.mainDish), // costPerServing left null
      ];
      final profile = _profile(budgetAmountEgp: 1, budgetPeriod: BudgetPeriod.perMeal);

      final plan = generatePersonalizedWeeklyPlan(meals: catalog, profile: profile);

      expect(plan.plannedMealIds, contains('main_no_cost'));
    });

    test('rerollMeal respects a per-meal budget ceiling', () {
      final catalog = [
        _meal('main_cheap', MealCategory.mainDish, costPerServing: const RecipeCostPerServing(egp: 20)),
        _meal('main_expensive', MealCategory.mainDish, costPerServing: const RecipeCostPerServing(egp: 200)),
      ];
      final profile = _profile(budgetAmountEgp: 50, budgetPeriod: BudgetPeriod.perMeal);
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_expensive', mealServings: 1.0);

      for (var seed = 0; seed < 10; seed++) {
        final rerolled = rerollMeal(
          currentPlan: plan,
          day: 'mon',
          currentMealId: 'main_expensive',
          meals: catalog,
          profile: profile,
          randomizer: MealRandomizer.seeded(seed),
        );
        expect(rerolled.days['mon'], contains('main_cheap'));
      }
    });
  });

  group('rating boost', () {
    test('a highly-rated meal is picked more often than a same-category alternative, '
        'but the alternative can still turn up (a soft nudge, never a hard exclude)', () {
      final catalog = [
        _meal('main_current', MealCategory.mainDish),
        _meal('main_favorite', MealCategory.mainDish),
        _meal('main_other', MealCategory.mainDish),
      ];
      final profile = _profile();
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_current', mealServings: 1.0);
      final weights = {'main_favorite': NutritionConstants.maxRatingWeight};

      var favoriteCount = 0;
      var otherCount = 0;
      for (var seed = 0; seed < 200; seed++) {
        final rerolled = rerollMeal(
          currentPlan: plan,
          day: 'mon',
          currentMealId: 'main_current',
          meals: catalog,
          profile: profile,
          randomizer: MealRandomizer.seeded(seed),
          mealRatingWeights: weights,
        );
        if (rerolled.days['mon']!.contains('main_favorite')) favoriteCount++;
        if (rerolled.days['mon']!.contains('main_other')) otherCount++;
      }

      expect(favoriteCount, greaterThan(otherCount));
      expect(otherCount, greaterThan(0), reason: 'the lower-weighted meal must still be reachable sometimes');
    });

    test('a low-rated meal is picked less often, but never excluded outright', () {
      final catalog = [
        _meal('main_current', MealCategory.mainDish),
        _meal('main_disliked', MealCategory.mainDish),
        _meal('main_neutral', MealCategory.mainDish),
      ];
      final profile = _profile();
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_current', mealServings: 1.0);
      final weights = {'main_disliked': NutritionConstants.minRatingWeight};

      var dislikedCount = 0;
      var neutralCount = 0;
      for (var seed = 0; seed < 200; seed++) {
        final rerolled = rerollMeal(
          currentPlan: plan,
          day: 'mon',
          currentMealId: 'main_current',
          meals: catalog,
          profile: profile,
          randomizer: MealRandomizer.seeded(seed),
          mealRatingWeights: weights,
        );
        if (rerolled.days['mon']!.contains('main_disliked')) dislikedCount++;
        if (rerolled.days['mon']!.contains('main_neutral')) neutralCount++;
      }

      expect(neutralCount, greaterThan(dislikedCount));
      expect(dislikedCount, greaterThan(0), reason: 'a badly-rated meal must still be reachable sometimes');
    });

    test('an empty ratings map (the default) behaves like today\'s plain uniform pick — regression guard', () {
      final catalog = [
        _meal('main_current', MealCategory.mainDish),
        _meal('main_a', MealCategory.mainDish),
        _meal('main_b', MealCategory.mainDish),
      ];
      final profile = _profile();
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'main_current', mealServings: 1.0);

      var aCount = 0;
      var bCount = 0;
      for (var seed = 0; seed < 200; seed++) {
        final rerolled = rerollMeal(
          currentPlan: plan,
          day: 'mon',
          currentMealId: 'main_current',
          meals: catalog,
          profile: profile,
          randomizer: MealRandomizer.seeded(seed),
        );
        if (rerolled.days['mon']!.contains('main_a')) aCount++;
        if (rerolled.days['mon']!.contains('main_b')) bCount++;
      }

      // Roughly balanced (no skew introduced by an absent/empty weights map).
      expect(aCount, greaterThan(60));
      expect(bCount, greaterThan(60));
    });
  });
}
