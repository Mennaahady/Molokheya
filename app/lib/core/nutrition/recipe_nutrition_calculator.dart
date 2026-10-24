import '../../data/models/ingredient.dart';
import '../../data/models/meal.dart';
import 'unit_conversion_service.dart';

/// The result of summing a recipe's ingredient nutrition. [isComplete] is
/// false whenever at least one ingredient couldn't be converted to grams
/// or had no nutrition data on file — [perServing] in that case is still
/// returned (a partial sum, from whatever ingredients *did* resolve) so the
/// UI has something to show, but must present it as incomplete rather than
/// final, and [missingIngredientIds] is what data-quality tooling flags for
/// review.
class RecipeNutritionResult {
  final RecipeNutritionPerServing? perServing;
  final bool isComplete;
  final List<String> missingIngredientIds;

  const RecipeNutritionResult({
    required this.perServing,
    required this.isComplete,
    required this.missingIngredientIds,
  });
}

/// Sums [meal]'s ingredients (quantity -> grams -> per-100g nutrition) and
/// divides by its serving count. This is the *only* place recipe nutrition
/// is computed — the seed pipeline (test/tool_compute_nutrition.dart) and
/// any future runtime recalculation (e.g. after a substitution) both call
/// this same function, so there's one source of truth for the math.
///
/// Each ingredient contributes only the share of its quantity that gets
/// eaten ([MealIngredientRef.consumedFraction], 1.0 for all but frying
/// media), because nutrition is about what reaches the plate rather than
/// what goes in the pot. Cost deliberately does not do this — see
/// calculateRecipeCost.
RecipeNutritionResult calculateRecipeNutrition({
  required Meal meal,
  required Map<String, Ingredient> ingredientsById,
}) {
  final missing = <String>[];
  double calories = 0, protein = 0, carbs = 0, fat = 0, satFat = 0, fiber = 0, sugar = 0, sodium = 0, totalGrams = 0;

  for (final ref in meal.ingredients) {
    final ingredient = ingredientsById[ref.ingredientId];
    if (ingredient == null || ingredient.nutritionPer100g == null) {
      missing.add(ref.ingredientId);
      continue;
    }
    final purchasedGrams = convertToGrams(ingredient: ingredient, quantity: ref.quantity, unit: ref.unit);
    if (purchasedGrams == null) {
      missing.add(ref.ingredientId);
      continue;
    }
    // Only the eaten share counts, both towards the macros and towards the
    // serving weight — a serving of ta'meya does not weigh the frying bath.
    final grams = purchasedGrams * ref.consumedFraction;

    final factor = grams / 100;
    // A recipe line may ask for a variant (a whole chicken with the skin off);
    // an unknown variant name falls back to the base figures rather than
    // hiding the dish's calories.
    final n = (ref.nutritionVariant == null ? null : ingredient.nutritionVariants[ref.nutritionVariant]) ??
        ingredient.nutritionPer100g!;
    calories += n.calories * factor;
    protein += n.proteinGrams * factor;
    carbs += n.carbsGrams * factor;
    fat += n.fatGrams * factor;
    satFat += n.satFatGrams * factor;
    fiber += n.fiberGrams * factor;
    sugar += n.sugarGrams * factor;
    sodium += n.sodiumMg * factor;
    totalGrams += grams;
  }

  if (meal.ingredients.isEmpty || meal.servingsDefault <= 0) {
    return RecipeNutritionResult(perServing: null, isComplete: false, missingIngredientIds: missing);
  }

  final servings = meal.servingsDefault;
  final perServing = RecipeNutritionPerServing(
    calories: calories / servings,
    proteinGrams: protein / servings,
    carbsGrams: carbs / servings,
    fatGrams: fat / servings,
    satFatGrams: satFat / servings,
    fiberGrams: fiber / servings,
    sugarGrams: sugar / servings,
    sodiumMg: sodium / servings,
    servingSizeGrams: totalGrams / servings,
  );

  return RecipeNutritionResult(perServing: perServing, isComplete: missing.isEmpty, missingIngredientIds: missing);
}
