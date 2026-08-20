import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';
import 'nutrition_constants.dart';

/// Sum of a day's planned meals' nutrition, each scaled to its recommended
/// serving (see [WeeklyPlan.servingsFor]) when the plan has one — falls
/// back to a single serving for manually-added meals, which is how the
/// Free planner's meals have always been counted.
class PlannedNutritionTotals {
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double fiberGrams;

  /// True when at least one planned meal was skipped from these totals
  /// because it has no complete nutrition data yet — so the UI can say
  /// the total is partial rather than presenting it as final.
  final bool hasIncompleteData;

  const PlannedNutritionTotals({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.fiberGrams,
    required this.hasIncompleteData,
  });

  static const zero = PlannedNutritionTotals(
    calories: 0,
    proteinGrams: 0,
    carbsGrams: 0,
    fatGrams: 0,
    fiberGrams: 0,
    hasIncompleteData: false,
  );
}

PlannedNutritionTotals plannedNutritionForDay({
  required WeeklyPlan plan,
  required String day,
  required Map<String, Meal> mealsById,
}) {
  double calories = 0, protein = 0, carbs = 0, fat = 0, fiber = 0;
  var incomplete = false;

  for (final mealId in plan.days[day] ?? const <String>[]) {
    final meal = mealsById[mealId];
    final nutrition = meal?.nutritionPerServing;
    if (meal == null || nutrition == null || !meal.nutritionDataComplete) {
      incomplete = true;
      continue;
    }
    final servings = plan.servingsFor(day: day, mealId: mealId) ?? 1;
    final scaled = nutrition.scaledBy(servings);
    calories += scaled.calories;
    protein += scaled.proteinGrams;
    carbs += scaled.carbsGrams;
    fat += scaled.fatGrams;
    fiber += scaled.fiberGrams;
  }

  return PlannedNutritionTotals(
    calories: calories,
    proteinGrams: protein,
    carbsGrams: carbs,
    fatGrams: fat,
    fiberGrams: fiber,
    hasIncompleteData: incomplete,
  );
}

/// Neutral planned-vs-target framing — deliberately not "good"/"bad": just
/// where the planned total sits relative to the target, within
/// [NutritionConstants.nearTargetTolerance].
enum NutritionTargetStatus { below, near, above }

NutritionTargetStatus statusForTarget({required double planned, required double target}) {
  if (target <= 0) return NutritionTargetStatus.near;
  final ratio = planned / target;
  const tolerance = NutritionConstants.nearTargetTolerance;
  if (ratio < 1 - tolerance) return NutritionTargetStatus.below;
  if (ratio > 1 + tolerance) return NutritionTargetStatus.above;
  return NutritionTargetStatus.near;
}

/// One ingredient line already scaled to a planned meal's recommended
/// portion — e.g. a recipe's "2 cups rice" (at its default 4 servings)
/// becomes "0.75 cups rice" for a planned 1.5-serving portion.
class AdjustedIngredientLine {
  final String ingredientId;
  final num quantity;
  final String unit;

  const AdjustedIngredientLine({required this.ingredientId, required this.quantity, required this.unit});
}

/// A single planned meal, fully resolved to the exact portion this user's
/// plan recommends — everything the "today's meals" / weekly-plan cards
/// need to show, computed once here rather than duplicated per widget.
class PlannedMealDetail {
  final Meal meal;
  final double servings;
  final List<AdjustedIngredientLine> adjustedIngredients;

  /// Null when the recipe has no nutrition data at all (never computed) —
  /// scaled macros in that case can't be shown, not just incomplete.
  final RecipeNutritionPerServing? adjustedNutrition;

  /// Null when the recipe has no cost data at all (never computed) —
  /// scaled cost in that case can't be shown, not just incomplete.
  final RecipeCostPerServing? adjustedCost;

  const PlannedMealDetail({
    required this.meal,
    required this.servings,
    required this.adjustedIngredients,
    required this.adjustedNutrition,
    required this.adjustedCost,
  });
}

/// Scales [meal]'s ingredients and macros from its own default serving
/// count to [servings] — the same "multiply by servings / servingsDefault"
/// math the shopping list already uses for its per-meal portion stepper,
/// applied here instead to a single planned meal's display.
PlannedMealDetail plannedMealDetail({required Meal meal, required double servings}) {
  final ratio = meal.servingsDefault > 0 ? servings / meal.servingsDefault : 1.0;
  final adjustedIngredients = [
    for (final ref in meal.ingredients)
      AdjustedIngredientLine(ingredientId: ref.ingredientId, quantity: ref.quantity * ratio, unit: ref.unit),
  ];
  return PlannedMealDetail(
    meal: meal,
    servings: servings,
    adjustedIngredients: adjustedIngredients,
    adjustedNutrition: meal.nutritionPerServing?.scaledBy(servings),
    adjustedCost: meal.costPerServing?.scaledBy(servings),
  );
}
