import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/budget/weekly_plan_cost_calculator.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/weekly_plan.dart';

Meal _meal(
  String id, {
  double? costPerServingEgp,
  int servingsDefault = 4,
  bool costDataComplete = true,
}) =>
    Meal(
      id: id,
      nameAr: id,
      nameEn: id,
      category: MealCategory.mainDish,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: servingsDefault,
      steps: const [],
      ingredients: const [],
      costPerServing:
          costPerServingEgp == null ? null : RecipeCostPerServing(egp: costPerServingEgp),
      costDataComplete: costDataComplete,
    );

void main() {
  group('calculateWeeklyPlanCost', () {
    test('prices each planned meal as a whole dish, not a single serving', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'sun', mealId: 'koshari');
      final mealsById = {'koshari': _meal('koshari', costPerServingEgp: 16, servingsDefault: 4)};

      final result = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);

      // 16 EGP a serving x 4 servings, because you cook and buy the pot.
      expect(result.totalEgp, 64);
      expect(result.isComplete, isTrue);
      expect(result.plannedMealCount, 1);
      expect(result.pricedMealCount, 1);
    });

    test('sums across every day of the week', () {
      final plan = WeeklyPlan.empty()
          .addMeal(day: 'sun', mealId: 'a')
          .addMeal(day: 'wed', mealId: 'b')
          .addMeal(day: 'sat', mealId: 'c');
      final mealsById = {
        'a': _meal('a', costPerServingEgp: 10, servingsDefault: 2),
        'b': _meal('b', costPerServingEgp: 5, servingsDefault: 4),
        'c': _meal('c', costPerServingEgp: 20, servingsDefault: 1),
      };

      final result = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);

      expect(result.totalEgp, 20 + 20 + 20);
      expect(result.plannedMealCount, 3);
    });

    test('counts a meal planned on two days twice, because it is cooked twice', () {
      final plan = WeeklyPlan.empty()
          .addMeal(day: 'mon', mealId: 'koshari')
          .addMeal(day: 'thu', mealId: 'koshari');
      final mealsById = {'koshari': _meal('koshari', costPerServingEgp: 16, servingsDefault: 4)};

      final result = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);

      expect(result.totalEgp, 128);
      expect(result.plannedMealCount, 2);
      expect(result.pricedMealCount, 2);
    });

    test('ignores the plan serving override, which is a portion not a purchase', () {
      // The premium generator recommends 1.5 servings of this dish for this
      // person. They still cook all 4. Honouring the override here would
      // make a premium user's week look cheaper than a free user's for an
      // identical plan.
      final plan =
          WeeklyPlan.empty().addMeal(day: 'sun', mealId: 'koshari', mealServings: 1.5);
      final mealsById = {'koshari': _meal('koshari', costPerServingEgp: 16, servingsDefault: 4)};

      final result = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);

      expect(result.totalEgp, 64);
    });

    test('skips meals with no cost and reports the total as partial', () {
      final plan =
          WeeklyPlan.empty().addMeal(day: 'sun', mealId: 'a').addMeal(day: 'mon', mealId: 'b');
      final mealsById = {
        'a': _meal('a', costPerServingEgp: 10, servingsDefault: 2),
        'b': _meal('b', costPerServingEgp: null),
      };

      final result = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);

      expect(result.totalEgp, 20);
      expect(result.isComplete, isFalse);
      expect(result.plannedMealCount, 2);
      expect(result.pricedMealCount, 1);
    });

    test('skips meals whose cost data is incomplete, matching RecipeCostSection', () {
      // A partial per-recipe sum is not shown as that recipe's cost, so it
      // must not quietly become part of a week's total either.
      final plan = WeeklyPlan.empty().addMeal(day: 'sun', mealId: 'a');
      final mealsById = {
        'a': _meal('a', costPerServingEgp: 10, servingsDefault: 2, costDataComplete: false),
      };

      final result = calculateWeeklyPlanCost(plan: plan, mealsById: mealsById);

      expect(result.totalEgp, 0);
      expect(result.isComplete, isFalse);
      expect(result.pricedMealCount, 0);
      expect(result.isEmpty, isFalse, reason: 'a meal is planned, it just has no price');
    });

    test('a meal id missing from the catalog is counted as planned but unpriced', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'sun', mealId: 'vanished');

      final result = calculateWeeklyPlanCost(plan: plan, mealsById: const {});

      expect(result.totalEgp, 0);
      expect(result.plannedMealCount, 1);
      expect(result.pricedMealCount, 0);
      expect(result.isComplete, isFalse);
    });

    test('an empty plan is empty, which callers hide rather than print as zero', () {
      final result = calculateWeeklyPlanCost(plan: WeeklyPlan.empty(), mealsById: const {});

      expect(result.isEmpty, isTrue);
      expect(result.totalEgp, 0);
      // Nothing planned is not an incomplete estimate, it is no estimate.
      expect(result.isComplete, isTrue);
    });
  });
}
