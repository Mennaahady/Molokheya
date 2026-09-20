import '../../data/models/ingredient.dart';
import '../../data/models/meal.dart';
import '../nutrition/unit_conversion_service.dart';

/// The result of summing a recipe's ingredient costs. [isComplete] is false
/// whenever at least one ingredient couldn't be converted to grams or had
/// no price on file — [perServing] in that case is still returned (a
/// partial sum, from whatever ingredients *did* resolve) so the UI has
/// something to show, but must present it as incomplete rather than final,
/// and [missingIngredientIds] is what data-quality tooling flags for
/// review.
class RecipeCostResult {
  final RecipeCostPerServing? perServing;
  final bool isComplete;
  final List<String> missingIngredientIds;

  const RecipeCostResult({
    required this.perServing,
    required this.isComplete,
    required this.missingIngredientIds,
  });
}

/// Sums [meal]'s ingredients (quantity -> grams -> per-100g price) and
/// divides by its serving count. This is the *only* place recipe cost is
/// computed — the seed pipeline (test/tool_compute_cost.dart) and any
/// future runtime recalculation (e.g. after a substitution) both call this
/// same function, so there's one source of truth for the math. Mirrors
/// calculateRecipeNutrition's shape exactly.
///
/// One deliberate difference: this uses each ingredient's full quantity and
/// ignores [MealIngredientRef.consumedFraction]. You buy and pour two whole
/// cups of frying oil even though the food only absorbs a fraction of it,
/// so the full amount is the honest cost — while only the absorbed part is
/// honest nutrition. Do not "fix" this to match the nutrition calculator.
RecipeCostResult calculateRecipeCost({
  required Meal meal,
  required Map<String, Ingredient> ingredientsById,
}) {
  final missing = <String>[];
  double egp = 0;

  for (final ref in meal.ingredients) {
    final ingredient = ingredientsById[ref.ingredientId];
    if (ingredient == null || ingredient.priceEgpPer100g == null) {
      missing.add(ref.ingredientId);
      continue;
    }
    final grams = convertToGrams(ingredient: ingredient, quantity: ref.quantity, unit: ref.unit);
    if (grams == null) {
      missing.add(ref.ingredientId);
      continue;
    }

    // Full quantity on purpose — consumedFraction is nutrition-only.
    egp += ingredient.priceEgpPer100g! * (grams / 100);
  }

  if (meal.ingredients.isEmpty || meal.servingsDefault <= 0) {
    return RecipeCostResult(perServing: null, isComplete: false, missingIngredientIds: missing);
  }

  final perServing = RecipeCostPerServing(egp: egp / meal.servingsDefault);

  return RecipeCostResult(perServing: perServing, isComplete: missing.isEmpty, missingIngredientIds: missing);
}
