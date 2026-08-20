import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../nutrition/nutrition_constants.dart';

/// True when [meal]'s baseline (1-serving) cost fits within
/// [remainingBudgetEgp]. Missing cost data never disqualifies a meal — same
/// "don't punish incomplete data" posture the rest of the app takes toward
/// missing nutrition data.
bool fitsRemainingBudget({required Meal meal, required double remainingBudgetEgp}) {
  final cost = meal.costPerServing;
  if (cost == null) return true;
  return cost.egp <= remainingBudgetEgp;
}

/// Converts a profile's budget amount + period into a per-day EGP ceiling,
/// tracked and decremented as meals are chosen across a day (see
/// generatePersonalizedWeeklyPlan/rerollMeal). Null under [BudgetPeriod.perMeal]
/// (each slot is checked against [perMealBudgetCeilingEgp] instead, with no
/// day-level tracking) or when no budget is set at all.
double? perDayBudgetCeilingEgp({required double? budgetAmountEgp, required BudgetPeriod? budgetPeriod}) {
  if (budgetAmountEgp == null || budgetPeriod == null) return null;
  switch (budgetPeriod) {
    case BudgetPeriod.perMeal:
      return null;
    case BudgetPeriod.perDay:
      return budgetAmountEgp;
    case BudgetPeriod.perWeek:
      return budgetAmountEgp / 7;
    case BudgetPeriod.perMonth:
      return budgetAmountEgp / NutritionConstants.planBudgetMonthDays;
  }
}

/// The flat per-meal EGP ceiling every candidate is checked against under
/// [BudgetPeriod.perMeal] — null for every other period (those use
/// [perDayBudgetCeilingEgp] with day-level tracking instead) or when no
/// budget is set.
double? perMealBudgetCeilingEgp({required double? budgetAmountEgp, required BudgetPeriod? budgetPeriod}) {
  if (budgetAmountEgp == null || budgetPeriod != BudgetPeriod.perMeal) return null;
  return budgetAmountEgp;
}
