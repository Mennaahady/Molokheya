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
/// Mirrors `qty_text()` in social/render_cards.py. Western digits are
/// standard in Egyptian usage, so the Arabic build uses these glyphs too.
String formatCookingQuantity(num value) {
  final whole = value.truncate();
  final glyph = _fractionGlyphs[((value - whole) * 100).round()];
  if (glyph == null) return formatQuantity(value);
  return whole == 0 ? glyph : '$whole$glyph';
}
