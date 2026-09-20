import 'dart:ui' show TextDirection;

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
