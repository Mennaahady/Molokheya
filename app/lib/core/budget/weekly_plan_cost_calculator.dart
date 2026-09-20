import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';

/// What a week of planned cooking is estimated to cost. [isComplete] is
/// false whenever at least one planned meal has no cost on file or has
/// incomplete cost data — [totalEgp] is still a partial sum from whatever
/// *did* resolve, so the UI always has a number to show, but must present
/// it as partial rather than final. Same "show the partial sum, say it's
/// partial" posture as [ShoppingListCostResult] and [RecipeCostResult].
///
/// [plannedMealCount] counts every planned slot, [pricedMealCount] only
/// the ones that contributed to [totalEgp] — the difference is what the
/// "X of Y meals priced" copy is built from.
class WeeklyPlanCostResult {
  final double totalEgp;
  final bool isComplete;
  final int plannedMealCount;
  final int pricedMealCount;

  const WeeklyPlanCostResult({
    required this.totalEgp,
    required this.isComplete,
    required this.plannedMealCount,
    required this.pricedMealCount,
  });

  /// Nothing planned at all — distinct from "planned but nothing priced",
  /// which is a real zero the UI should still label. Callers hide the
  /// whole cost line on this rather than printing "0 EGP".
  bool get isEmpty => plannedMealCount == 0;
}

/// Sums what [plan]'s meals cost to cook this week: each planned slot
/// priced at its *full dish* cost (cost per serving x the recipe's default
/// servings), not per serving.
///
/// Whole dishes, deliberately — this is the one cost figure in the app
/// that isn't per-serving, because a week's plan is a shopping trip and
/// you buy the whole pot. A sum of per-serving costs would be a number the
/// user never pays. It matches the per-meal cost the planner's own rows
/// already show.
///
/// Two deliberate divergences, both of which keep this honest rather than
/// merely consistent:
///
/// * [WeeklyPlan.servingsFor] is ignored. That override is a *personal
///   portion* (e.g. 1.5 servings) set only by the premium plan generator,
///   which is the right scale for nutrition — you eat one portion — but
///   the wrong one for money, since you still cook and buy the whole
///   dish. Honouring it would price a premium user's koshari at 1.5
///   servings and a free user's at 4, and the two totals would not mean
///   the same thing. This is why cost does not simply copy
///   [plannedNutritionForDay]'s `?? 1` fallback.
/// * A meal planned on two days is counted twice, because it is cooked
///   twice. Note this makes the total run *higher* than the generated
///   shopping list, which dedupes by meal id
///   (see [aggregateShoppingList]) and so buys one batch for both days.
///   Counting the cooking is the honest answer for "what does this week
///   cost"; the list's dedupe is a separate question and not this
///   function's to second-guess.
///
/// Always the whole week, never a subset. The planner's day checkboxes
/// scope the *shopping list*, not the plan, and a headline total that
/// moved when you unticked Thursday would be answering a different
/// question from the one it asks. Home and the planner both call this so
/// the two screens can never disagree about what the week costs.
WeeklyPlanCostResult calculateWeeklyPlanCost({
  required WeeklyPlan plan,
  required Map<String, Meal> mealsById,
}) {
  double total = 0;
  var planned = 0;
  var priced = 0;

  for (final day in weekDayOrder) {
    for (final mealId in plan.days[day] ?? const <String>[]) {
      planned++;
      final meal = mealsById[mealId];
      final cost = meal?.costPerServing;
      // Mirrors RecipeCostSection's gate exactly: a partial per-recipe
      // sum is not shown as that recipe's cost, so it must not silently
      // become part of a week's total either.
      if (meal == null || cost == null || !meal.costDataComplete) continue;
      total += cost.scaledBy(meal.servingsDefault).egp;
      priced++;
    }
  }

  return WeeklyPlanCostResult(
    totalEgp: total,
    isComplete: planned == priced,
    plannedMealCount: planned,
    pricedMealCount: priced,
  );
}
