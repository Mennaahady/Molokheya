import '../../data/models/ingredient.dart';

/// Grams for universal metric units — the same regardless of ingredient,
/// so these never need a per-ingredient override. Deliberately excludes
/// `ml`/`l`: a milliliter of oil and a milliliter of honey don't weigh the
/// same, so those go through [Ingredient.gramsPerUnit] like any other
/// ingredient-dependent unit rather than assuming water-density.
const Map<String, double> universalUnitGrams = {
  'g': 1,
  'gram': 1,
  'grams': 1,
  'kg': 1000,
  'kilogram': 1000,
};

/// Converts [quantity] of [unit] for [ingredient] to grams. A cup of rice
/// and a cup of oil, or a tablespoon of tomato paste and a tablespoon of
/// sugar, do not weigh the same — so for any unit that isn't a universal
/// metric weight, this only trusts [Ingredient.gramsPerUnit], which is
/// specific to that one ingredient.
///
/// Returns null — rather than inventing a number — when [unit] is
/// ingredient-dependent and this ingredient has no gram value on file for
/// it. Callers (recipe nutrition calculation) must treat a null result as
/// "flag this recipe for review", never as zero.
double? convertToGrams({
  required Ingredient ingredient,
  required num quantity,
  required String unit,
}) {
  final universal = universalUnitGrams[unit];
  if (universal != null) return quantity * universal;

  final specific = ingredient.gramsPerUnit[unit];
  if (specific != null) return quantity * specific;

  return null;
}
