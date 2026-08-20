import '../../data/models/ingredient.dart';
import '../../data/models/shopping_list_item.dart';
import '../nutrition/unit_conversion_service.dart';

/// The result of summing a shopping list's estimated cost. [isComplete] is
/// false whenever at least one non-custom line couldn't be converted to
/// grams or had no price on file — [totalEgp] in that case is still a
/// partial sum (from whatever lines *did* resolve), so the UI has
/// something to show, but must present it as an estimate rather than final.
class ShoppingListCostResult {
  final double totalEgp;
  final bool isComplete;

  const ShoppingListCostResult({required this.totalEgp, required this.isComplete});
}

/// Sums the estimated EGP cost of every non-custom line in [items],
/// converting each line's quantity->grams and pricing it against the
/// ingredient catalog — the same math [calculateRecipeCost] uses per
/// recipe, applied here across a flattened, already meal-serving-scaled
/// list of lines instead. Custom (manually-added) items have no
/// ingredientId and are always skipped, never counted as missing.
ShoppingListCostResult calculateShoppingListCost({
  required List<ShoppingListItem> items,
  required Map<String, Ingredient> ingredientsById,
}) {
  double total = 0;
  var complete = true;

  for (final item in items) {
    if (item.isCustom || item.ingredientId == null) continue;
    final ingredient = ingredientsById[item.ingredientId];
    if (ingredient == null || ingredient.priceEgpPer100g == null) {
      complete = false;
      continue;
    }
    final grams = convertToGrams(ingredient: ingredient, quantity: item.quantity, unit: item.unit);
    if (grams == null) {
      complete = false;
      continue;
    }
    total += ingredient.priceEgpPer100g! * (grams / 100);
  }

  return ShoppingListCostResult(totalEgp: total, isComplete: complete);
}

/// Estimated EGP cost of a single shopping list line — same math as
/// [calculateShoppingListCost], applied to one item. Null for custom items
/// or whenever the ingredient/conversion isn't on file (never a guess).
double? shoppingListItemCostEgp({
  required ShoppingListItem item,
  required Map<String, Ingredient> ingredientsById,
}) {
  if (item.isCustom || item.ingredientId == null) return null;
  final ingredient = ingredientsById[item.ingredientId];
  if (ingredient == null || ingredient.priceEgpPer100g == null) return null;
  final grams = convertToGrams(ingredient: ingredient, quantity: item.quantity, unit: item.unit);
  if (grams == null) return null;
  return ingredient.priceEgpPer100g! * (grams / 100);
}
