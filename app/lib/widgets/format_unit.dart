/// Renders a recipe unit in the reading language.
///
/// The catalogue stores units as English identifiers (`piece`, `tbsp`,
/// `clove`…) because they key the gram-conversion tables in
/// `Ingredient.gramsPerUnit`. They were being interpolated straight into
/// the ingredient line, so an Arabic recipe read "tbsp 1".
///
/// Arabic counts its nouns rather than pluralising them the way English
/// does: one is حبة, two is حبتين, three to ten take the plural حبات, and
/// eleven upwards goes back to the singular. A fraction reads as the
/// singular. Getting this wrong is the kind of thing a native reader
/// notices immediately, so the four forms are spelled out per unit rather
/// than appending a letter.
String localizedUnit(String languageCode, String unit, num quantity) {
  final forms = _arabicForms[unit];
  if (languageCode == 'ar' && forms != null) {
    return forms.forQuantity(quantity);
  }
  final label = _englishLabels[unit];
  if (label == null) return unit;
  // More than one takes the plural: "2 cloves", "1½ cups". One or a fraction
  // of one stays singular, and the measures (tbsp, tsp, g) never change.
  return quantity > 1 ? (_englishPlurals[unit] ?? label) : label;
}

/// Singular, dual, small plural (3-10) and large plural (11+).
class _ArabicUnit {
  final String one;
  final String two;
  final String few;
  final String many;

  const _ArabicUnit(this.one, this.two, this.few, this.many);

  String forQuantity(num quantity) {
    // A fraction is not a count, so it takes the singular: "نص كوب".
    if (quantity != quantity.roundToDouble()) return one;
    final n = quantity.round();
    if (n == 1) return one;
    if (n == 2) return two;
    if (n >= 3 && n <= 10) return few;
    return many;
  }
}

const Map<String, _ArabicUnit> _arabicForms = {
  'piece': _ArabicUnit('حبة', 'حبتين', 'حبات', 'حبة'),
  'tbsp': _ArabicUnit('ملعقة كبيرة', 'ملعقتين كبار', 'ملاعق كبيرة', 'ملعقة كبيرة'),
  'tsp': _ArabicUnit('ملعقة صغيرة', 'ملعقتين صغار', 'ملاعق صغيرة', 'ملعقة صغيرة'),
  'cup': _ArabicUnit('كوب', 'كوبين', 'أكواب', 'كوب'),
  'clove': _ArabicUnit('فص', 'فصين', 'فصوص', 'فص'),
  'bunch': _ArabicUnit('باقة', 'باقتين', 'باقات', 'باقة'),
  'can': _ArabicUnit('علبة', 'علبتين', 'علب', 'علبة'),
  // A measurement, not a counted noun: جرام does not inflect here.
  'g': _ArabicUnit('جرام', 'جرام', 'جرام', 'جرام'),
};

const Map<String, String> _englishLabels = {
  'piece': 'piece',
  'tbsp': 'tbsp',
  'tsp': 'tsp',
  'cup': 'cup',
  'clove': 'clove',
  'bunch': 'bunch',
  'can': 'can',
  'g': 'g',
};

const Map<String, String> _englishPlurals = {
  'piece': 'pieces',
  'clove': 'cloves',
  'bunch': 'bunches',
  'cup': 'cups',
  'can': 'cans',
};
