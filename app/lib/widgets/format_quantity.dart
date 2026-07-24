/// Formats a recipe/shopping quantity: whole numbers with no decimal part,
/// fractional amounts trimmed to at most 2 decimal places (e.g. 1.5, 0.25).
String formatQuantity(num value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}
