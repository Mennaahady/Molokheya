import 'dart:ui' show TextDirection;

import 'format_unit.dart';

/// Formats a recipe/shopping quantity: whole numbers with no decimal part,
/// fractional amounts trimmed to at most 2 decimal places (e.g. 1.5, 0.25).
///
/// This is the plain-number form, and it is what nutrition figures and
/// serving counts want. For an amount a cook measures out — an ingredient
/// quantity on a recipe or a shopping list — use [formatCookingQuantity].
String formatQuantity(num value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

/// Quarter-step fraction glyphs, keyed by hundredths of a unit.
///
/// Deliberately the same three the social card renderer uses (`FRACTIONS`
/// in social/render_cards.py) — a card and the app are often read side by
/// side, and they must not write the same amount two different ways.
const Map<int, String> _fractionGlyphs = {25: '¼', 50: '½', 75: '¾'};

/// Formats an amount a cook measures out: `0.25` reads as `¼`, `1.5` as
/// `1½`. Anything that isn't a quarter step falls back to [formatQuantity],
/// so an aggregated shopping-list total like `2.33` still reads as a
/// number rather than being forced to the nearest fraction.
///
/// Takes [direction] because a mixed number cannot keep its glyph in a
/// right-to-left layout. U+00BC to U+00BE carry bidi class ON, not EN, so
/// the neutral resolves to the paragraph direction and swaps places with
/// the digit beside it: `1½ كوب` is laid out reading `½1 كوب`. A cook sees
/// half of one where the recipe means one and a half, and it looks
/// deliberate rather than broken, which is worse than an obvious glitch.
///
/// A pure fraction is unaffected, having no digit to swap with, so it keeps
/// its glyph in both directions. Only the mixed case changes, and only in
/// RTL, where it becomes a decimal: every character in `1.5` is EN or CS,
/// leaving nothing for the algorithm to reorder. Tried and rejected on the
/// card renderer: LRM leaves a stray mark behind, and the isolate controls
/// are worse to carry around than simply having nothing to reorder.
///
/// [direction] is required rather than defaulted, so a new call site cannot
/// silently reintroduce this by forgetting it.
///
/// Mirrors `qty_text()` in social/render_cards.py, which makes the same
/// swap for the same reason. Western digits are standard in Egyptian usage,
/// so both builds use them throughout.
String formatCookingQuantity(num value, TextDirection direction) {
  final whole = value.truncate();
  final glyph = _fractionGlyphs[((value - whole) * 100).round()];
  if (glyph == null) return formatQuantity(value);
  if (whole == 0) return glyph;
  if (direction == TextDirection.rtl) return formatQuantity(value);
  return '$whole$glyph';
}

/// Whole things that are counted, not measured: an egg, a clove, a bunch.
const Set<String> _countedUnits = {'piece', 'clove', 'bunch', 'can'};

/// Spoons and cups, which a cook measures in quarter steps.
const Set<String> _measuredUnits = {'cup', 'tbsp', 'tsp'};

/// The amount a person can actually measure out, for a recipe scaled to their
/// servings. Scaling a recipe for 3 down to 1 serving gives 0.67 of an egg,
/// which nobody can cook, so the figure is rounded to something a kitchen has:
///
/// * counted things (piece, clove, bunch, can) to the nearest half, never
///   below a half. For a shopping list ([forShopping]) up to the next whole
///   one instead, because a shop does not sell two thirds of an egg.
/// * cups and spoons to the nearest quarter, never below a quarter.
/// * grams to a weighable step: 1 g under 20, 5 g under 100, 10 g above.
///
/// Costs and nutrition are worked out from the true quantity and are not
/// touched by this: it only changes what is written on the screen.
///
/// Anything else (a unit this does not know) is returned as given.
num roundIngredientAmount(num value, String unit, {bool forShopping = false}) {
  if (value <= 0) return value;
  // 1 * 3 / 3 is 1.0000000000000002 in floating point; a ceil on that would
  // turn one egg into two.
  final v = double.parse(value.toStringAsFixed(6));
  if (_countedUnits.contains(unit)) {
    if (forShopping) return v.ceil();
    final halves = (v * 2).round() / 2;
    return halves < 0.5 ? 0.5 : halves;
  }
  if (_measuredUnits.contains(unit)) {
    final quarters = (v * 4).round() / 4;
    return quarters < 0.25 ? 0.25 : quarters;
  }
  if (unit == 'g') {
    final step = v < 20 ? 1 : (v < 100 ? 5 : 10);
    final stepped = (v / step).round() * step;
    return stepped < 1 ? 1 : stepped;
  }
  return value;
}

/// [roundIngredientAmount] written the way [formatCookingQuantity] writes it.
String formatIngredientAmount(
  num value,
  String unit,
  TextDirection direction, {
  bool forShopping = false,
}) =>
    formatCookingQuantity(
        roundIngredientAmount(value, unit, forShopping: forShopping), direction);

/// "¾ cup", "2 حبات": the rounded amount followed by its unit in the reading
/// language. The unit is inflected for the rounded amount, so an egg that
/// rounds to two reads "حبتين", not the singular it would be at 1.67.
String formatIngredientWithUnit(
  num value,
  String unit,
  String languageCode,
  TextDirection direction, {
  bool forShopping = false,
}) {
  final rounded = roundIngredientAmount(value, unit, forShopping: forShopping);
  return '${formatCookingQuantity(rounded, direction)} ${localizedUnit(languageCode, unit, rounded)}';
}
