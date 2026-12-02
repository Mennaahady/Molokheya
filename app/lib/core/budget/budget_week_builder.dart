import 'dart:math';

import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';

/// A week built to fit a budget: one main meal a day, each priced as the whole
/// dish (the same measure the planner's weekly total uses, so the number the
/// person is promised is the number the planner then shows).
class BudgetWeek {
  final WeeklyPlan plan;
  final double totalEgp;
  const BudgetWeek({required this.plan, required this.totalEgp});
}

/// The whole-dish cost of [meal], or null when it has no complete price. A
/// dish without a price is never chosen: promising a budget needs real numbers.
double? wholeDishCostEgp(Meal meal) {
  final cost = meal.costPerServing;
  if (cost == null || !meal.costDataComplete) return null;
  return cost.scaledBy(meal.servingsDefault).egp;
}

const _mainCategories = {MealCategory.mainDish, MealCategory.soupStew};

/// One meal a day: dinner.
const dinnerSlots = <Set<MealCategory>>[_mainCategories];

/// Ramadan: iftar (a main dish or a soup) and suhoor (a breakfast dish), two
/// meals each day. The plan keeps them in that order.
const ramadanSlots = <Set<MealCategory>>[
  _mainCategories,
  {MealCategory.breakfast},
];

/// Builds one main meal for each of [days] that together cost at most
/// [budgetEgp], or returns null when the budget cannot cover a week.
///
/// Only Egyptian main dishes and soups with a complete price are used, no dish
/// repeats until the pool is used up, and [random] makes the pick repeatable
/// (tests) or fresh (the Shuffle button). Each day keeps enough budget back for
/// the days still to fill, so the week never runs out of money on Friday.
BudgetWeek? buildBudgetWeek({
  required List<Meal> meals,
  required double budgetEgp,
  List<String> days = weekDayOrder,
  List<Set<MealCategory>> slots = dinnerSlots,
  required Random random,
}) {
  if (!budgetEgp.isFinite || budgetEgp <= 0 || days.isEmpty || slots.isEmpty) {
    return null;
  }
  // One priced pool for each slot of the day.
  final pools = <Map<Meal, double>>[];
  for (final categories in slots) {
    final pool = <Meal, double>{};
    for (final meal in meals) {
      if (meal.cuisine != Cuisine.egyptian ||
          !categories.contains(meal.category)) {
        continue;
      }
      final cost = wholeDishCostEgp(meal);
      if (cost != null && cost > 0) pool[meal] = cost;
    }
    if (pool.isEmpty) return null;
    pools.add(pool);
  }
  final cheapestPerSlot = [for (final pool in pools) pool.values.reduce(min)];
  final cheapestDay = cheapestPerSlot.fold<double>(0, (a, b) => a + b);
  if (cheapestDay * days.length > budgetEgp) return null;

  final chosen = <String, List<String>>{};
  final used = <Set<String>>[for (final _ in pools) <String>{}];
  var remaining = budgetEgp;
  var total = 0.0;
  for (var i = 0; i < days.length; i++) {
    final daysAfter = days.length - i - 1;
    final dayMeals = <String>[];
    for (var slot = 0; slot < pools.length; slot++) {
      // Keep back the cheapest cost of every slot still to fill today and of
      // every later day, so the week never runs out of money on Friday.
      final slotsAfterToday =
          cheapestPerSlot.skip(slot + 1).fold<double>(0, (a, b) => a + b);
      final ceiling = remaining - slotsAfterToday - cheapestDay * daysAfter;
      var options = [
        for (final e in pools[slot].entries)
          if (e.value <= ceiling && !used[slot].contains(e.key.id)) e.key,
      ];
      // Every dish used once: start again, the week is longer than the pool.
      if (options.isEmpty) {
        used[slot].clear();
        options = [
          for (final e in pools[slot].entries)
            if (e.value <= ceiling) e.key,
        ];
      }
      if (options.isEmpty) return null;
      final pick = options[random.nextInt(options.length)];
      final cost = pools[slot][pick]!;
      dayMeals.add(pick.id);
      used[slot].add(pick.id);
      remaining -= cost;
      total += cost;
    }
    chosen[days[i]] = dayMeals;
  }
  return BudgetWeek(
    plan: WeeklyPlan(
        days: {for (final d in weekDayOrder) d: chosen[d] ?? const <String>[]}),
    totalEgp: total,
  );
}

/// The one-tap week for a new account: an everyday week, not a cheapest week
/// and not a feast. It is the budget builder given a budget of seven times the
/// median whole-dish price of the Egyptian main dishes and soups, so the picks
/// spread across the ordinary middle of the catalogue and the total lands
/// where a real household week does. Free for everyone, like the budget week:
/// before 1.0.2 a new free account met an empty week and had to fill seven
/// days by hand, and most never added a single meal.
BudgetWeek? buildStarterWeek({
  required List<Meal> meals,
  required Random random,
}) {
  final costs = [
    for (final meal in meals)
      if (meal.cuisine == Cuisine.egyptian &&
          _mainCategories.contains(meal.category))
        wholeDishCostEgp(meal),
  ].whereType<double>().where((c) => c > 0).toList()
    ..sort();
  if (costs.isEmpty) return null;
  final median = costs[costs.length ~/ 2];
  return buildBudgetWeek(
    meals: meals,
    budgetEgp: median * weekDayOrder.length,
    random: random,
  );
}
