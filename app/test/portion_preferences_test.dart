import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/repositories/portion_preferences_repository.dart';

void main() {
  group('PortionPreferences.forMeal', () {
    test('falls back to one portion when nothing is saved', () {
      expect(const PortionPreferences().forMeal('koshari'), 1);
    });

    test('uses the household size for a meal with no override', () {
      const prefs = PortionPreferences(defaultServings: 4);
      expect(prefs.forMeal('koshari'), 4);
    });

    test('a per-meal override beats the household size', () {
      const prefs = PortionPreferences(defaultServings: 2, perMeal: {'koshari': 6});
      expect(prefs.forMeal('koshari'), 6);
      expect(prefs.forMeal('bamia'), 2);
    });

    test('never falls back to the recipe batch size, which is the whole point', () {
      // A four-serving recipe opens at one for a single cook. The old
      // behaviour opened at four because that is what the recipe assumed.
      expect(const PortionPreferences().forMeal('alexandrian_molokheya'), 1);
    });
  });

  group('PortionPreferences.fromJson', () {
    test('a missing document reads as the default, not an error', () {
      final prefs = PortionPreferences.fromJson(null);
      expect(prefs.defaultServings, 1);
      expect(prefs.perMeal, isEmpty);
    });

    test('reads both fields', () {
      final prefs = PortionPreferences.fromJson({
        'default_servings': 3,
        'per_meal': {'koshari': 8},
      });
      expect(prefs.defaultServings, 3);
      expect(prefs.forMeal('koshari'), 8);
    });

    test('tolerates a non-numeric override rather than throwing', () {
      // Firestore is schemaless and this map is written by a client, so a
      // bad value is a thing that can arrive. Dropping the entry keeps the
      // rest of someone's preferences usable.
      final prefs = PortionPreferences.fromJson({
        'default_servings': 2,
        'per_meal': {'koshari': 'lots', 'bamia': 5},
      });
      expect(prefs.forMeal('koshari'), 2, reason: 'bad entry falls back to the default');
      expect(prefs.forMeal('bamia'), 5);
    });

    test('a null default_servings reads as one portion', () {
      final prefs = PortionPreferences.fromJson({'per_meal': <String, dynamic>{}});
      expect(prefs.defaultServings, 1);
    });
  });
}
