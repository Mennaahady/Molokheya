import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/budget/weekly_plan_budget_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';

void main() {
  group('fitsRemainingBudget', () {
    const meal20 = Meal(
      id: 'm',
      nameAr: 'm',
      nameEn: 'm',
      category: MealCategory.mainDish,
      prepTimeMin: 1,
      cookTimeMin: 1,
      servingsDefault: 1,
      steps: [],
      ingredients: [],
      costPerServing: RecipeCostPerServing(egp: 20),
    );
    const mealNoCost = Meal(
      id: 'm2',
      nameAr: 'm2',
      nameEn: 'm2',
      category: MealCategory.mainDish,
      prepTimeMin: 1,
      cookTimeMin: 1,
      servingsDefault: 1,
      steps: [],
      ingredients: [],
    );

    test('true when cost is at or under the remaining budget', () {
      expect(fitsRemainingBudget(meal: meal20, remainingBudgetEgp: 20), isTrue);
      expect(fitsRemainingBudget(meal: meal20, remainingBudgetEgp: 25), isTrue);
    });

    test('false when cost exceeds the remaining budget', () {
      expect(fitsRemainingBudget(meal: meal20, remainingBudgetEgp: 19.99), isFalse);
    });

    test('never disqualifies a meal with no cost data, regardless of budget', () {
      expect(fitsRemainingBudget(meal: mealNoCost, remainingBudgetEgp: 0), isTrue);
    });
  });

  group('perDayBudgetCeilingEgp', () {
    test('null when no budget is set', () {
      expect(perDayBudgetCeilingEgp(budgetAmountEgp: null, budgetPeriod: null), isNull);
      expect(perDayBudgetCeilingEgp(budgetAmountEgp: 100, budgetPeriod: null), isNull);
    });

    test('null under perMeal — that period uses a flat per-meal ceiling instead', () {
      expect(perDayBudgetCeilingEgp(budgetAmountEgp: 100, budgetPeriod: BudgetPeriod.perMeal), isNull);
    });

    test('perDay passes the amount through unchanged', () {
      expect(perDayBudgetCeilingEgp(budgetAmountEgp: 150, budgetPeriod: BudgetPeriod.perDay), 150);
    });

    test('perWeek divides by 7', () {
      expect(perDayBudgetCeilingEgp(budgetAmountEgp: 700, budgetPeriod: BudgetPeriod.perWeek), 100);
    });

    test('perMonth divides by 28 (four weeks, not a calendar month)', () {
      expect(perDayBudgetCeilingEgp(budgetAmountEgp: 2800, budgetPeriod: BudgetPeriod.perMonth), 100);
    });
  });

  group('perMealBudgetCeilingEgp', () {
    test('the flat amount under perMeal', () {
      expect(perMealBudgetCeilingEgp(budgetAmountEgp: 50, budgetPeriod: BudgetPeriod.perMeal), 50);
    });

    test('null under every other period', () {
      expect(perMealBudgetCeilingEgp(budgetAmountEgp: 50, budgetPeriod: BudgetPeriod.perDay), isNull);
      expect(perMealBudgetCeilingEgp(budgetAmountEgp: 50, budgetPeriod: BudgetPeriod.perWeek), isNull);
      expect(perMealBudgetCeilingEgp(budgetAmountEgp: 50, budgetPeriod: BudgetPeriod.perMonth), isNull);
    });

    test('null when no budget is set', () {
      expect(perMealBudgetCeilingEgp(budgetAmountEgp: null, budgetPeriod: null), isNull);
    });
  });
}
