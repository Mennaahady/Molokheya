import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/budget/budget_week_builder.dart';
import 'package:molokheya/core/budget/weekly_plan_cost_calculator.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/weekly_plan.dart';

List<Meal> _meals() {
  final raw =
      jsonDecode(File('../seed/seed_data/meals.json').readAsStringSync())
          as List<dynamic>;
  return [
    for (final r in raw)
      Meal.fromJson((r as Map<String, dynamic>)['id'] as String, r)
  ];
}

void main() {
  final meals = _meals();
  final byId = {for (final m in meals) m.id: m};

  test(
      'a week built for a budget never costs more than the budget, for many budgets and shuffles',
      () {
    for (final budget in [400.0, 600.0, 900.0, 1500.0, 3000.0]) {
      for (var seed = 0; seed < 25; seed++) {
        final week = buildBudgetWeek(
            meals: meals, budgetEgp: budget, random: Random(seed));
        if (week == null) continue; // too small a budget is allowed to say so
        expect(week.totalEgp, lessThanOrEqualTo(budget),
            reason: 'budget $budget seed $seed');
        // The promise matches what the planner will show for the same plan.
        final shown = calculateWeeklyPlanCost(plan: week.plan, mealsById: byId);
        expect(shown.totalEgp, closeTo(week.totalEgp, 0.001));
        expect(shown.isComplete, isTrue);
      }
    }
  });

  test(
      'every day gets one Egyptian main dish or soup, and no dish repeats within the week',
      () {
    final week =
        buildBudgetWeek(meals: meals, budgetEgp: 5000, random: Random(1))!;
    final ids = [for (final d in weekDayOrder) ...week.plan.days[d]!];
    expect(ids.length, 7);
    expect(ids.toSet().length, 7);
    for (final id in ids) {
      expect(byId[id]!.cuisine, Cuisine.egyptian);
      expect(const {MealCategory.mainDish, MealCategory.soupStew},
          contains(byId[id]!.category));
    }
  });

  test(
      'the same seed gives the same week and a different seed usually a different one',
      () {
    final a =
        buildBudgetWeek(meals: meals, budgetEgp: 1500, random: Random(7))!;
    final b =
        buildBudgetWeek(meals: meals, budgetEgp: 1500, random: Random(7))!;
    final c =
        buildBudgetWeek(meals: meals, budgetEgp: 1500, random: Random(8))!;
    expect(a.plan.days, b.plan.days);
    expect(a.plan.days, isNot(c.plan.days));
  });

  test(
      'a budget that cannot cover seven cheapest dishes is refused, not stretched',
      () {
    expect(buildBudgetWeek(meals: meals, budgetEgp: 10, random: Random(1)),
        isNull);
    expect(
        buildBudgetWeek(meals: meals, budgetEgp: 0, random: Random(1)), isNull);
    expect(
        buildBudgetWeek(meals: meals, budgetEgp: double.nan, random: Random(1)),
        isNull);
  });

  test('a shorter list of days fills only those days', () {
    final week = buildBudgetWeek(
        meals: meals,
        budgetEgp: 2000,
        days: const ['sat', 'sun', 'mon'],
        random: Random(3))!;
    expect(week.plan.days['sat']!.length, 1);
    expect(week.plan.days['thu'], isEmpty);
  });

  test('Ramadan weeks have iftar and suhoor every day, within the budget', () {
    for (var seed = 0; seed < 25; seed++) {
      final week = buildBudgetWeek(
        meals: meals,
        budgetEgp: 2500,
        slots: ramadanSlots,
        random: Random(seed),
      )!;
      expect(week.totalEgp, lessThanOrEqualTo(2500));
      for (final day in weekDayOrder) {
        final ids = week.plan.days[day]!;
        expect(ids.length, 2, reason: day);
        expect(const {MealCategory.mainDish, MealCategory.soupStew},
            contains(byId[ids[0]]!.category));
        expect(byId[ids[1]]!.category, MealCategory.breakfast);
      }
      final shown = calculateWeeklyPlanCost(plan: week.plan, mealsById: byId);
      expect(shown.totalEgp, closeTo(week.totalEgp, 0.001));
    }
  });

  test('a Ramadan budget too small for two meals a day is refused', () {
    expect(
      buildBudgetWeek(
          meals: meals, budgetEgp: 150, slots: ramadanSlots, random: Random(1)),
      isNull,
    );
  });
}
