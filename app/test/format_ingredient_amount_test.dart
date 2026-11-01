import 'dart:ui' show TextDirection;

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/widgets/format_quantity.dart';

void main() {
  group('roundIngredientAmount, in a recipe', () {
    test('two thirds of an egg becomes half an egg, not 0.67', () {
      expect(roundIngredientAmount(2 / 3, 'piece'), 0.5);
      expect(formatIngredientAmount(2 / 3, 'piece', TextDirection.ltr), '½');
    });

    test('counted things go to the nearest half and never below one', () {
      expect(roundIngredientAmount(0.1, 'clove'), 0.5);
      expect(roundIngredientAmount(1.3, 'piece'), 1.5);
      expect(roundIngredientAmount(1.2, 'piece'), 1);
      expect(roundIngredientAmount(2.67, 'bunch'), 2.5);
    });

    test('cups and spoons go to the nearest quarter', () {
      expect(roundIngredientAmount(0.67, 'cup'), 0.75);
      expect(roundIngredientAmount(0.33, 'tsp'), 0.25);
      expect(roundIngredientAmount(0.01, 'tbsp'), 0.25);
      expect(formatIngredientAmount(1.33, 'tbsp', TextDirection.ltr), '1¼');
    });

    test('grams go to a step a scale can show', () {
      expect(roundIngredientAmount(7.4, 'g'), 7);
      expect(roundIngredientAmount(47, 'g'), 45);
      expect(roundIngredientAmount(166.7, 'g'), 170);
      expect(roundIngredientAmount(0.2, 'g'), 1);
    });

    test('a unit it does not know is left as it was', () {
      expect(roundIngredientAmount(0.67, 'handful'), 0.67);
    });

    test('nothing it produces is an off-quarter decimal for a known unit', () {
      for (final unit in [
        'piece',
        'clove',
        'bunch',
        'can',
        'cup',
        'tbsp',
        'tsp'
      ]) {
        for (var servings = 1; servings <= 12; servings++) {
          for (final quantity in [0.5, 1.0, 1.5, 2.0, 3.0]) {
            for (final base in [2, 4, 6, 8]) {
              final out = formatIngredientAmount(
                  quantity * servings / base, unit, TextDirection.ltr);
              expect(out, isNot(matches(RegExp(r'\.\d')))); // no "0.67"
            }
          }
        }
      }
    });
  });

  group('roundIngredientAmount, on a shopping list', () {
    test('counted things round up to a whole one to buy', () {
      expect(roundIngredientAmount(2 / 3, 'piece', forShopping: true), 1);
      expect(roundIngredientAmount(2.33, 'piece', forShopping: true), 3);
      expect(roundIngredientAmount(0.2, 'clove', forShopping: true), 1);
    });

    test('float noise does not buy an extra one', () {
      // 1 * 3 / 3 is 1.0000000000000002.
      expect(
          roundIngredientAmount(1 * 3 / 3 + 2e-16, 'piece', forShopping: true),
          1);
      expect(
          roundIngredientAmount(3.0000000001, 'piece', forShopping: true), 3);
    });

    test('measures are not forced up to a whole', () {
      expect(roundIngredientAmount(0.67, 'cup', forShopping: true), 0.75);
    });
  });

  group('formatIngredientWithUnit', () {
    test('inflects the Arabic unit for the rounded amount', () {
      // 1.67 eggs rounds to 1.5, a fraction, so the singular.
      expect(formatIngredientWithUnit(1.67, 'piece', 'ar', TextDirection.rtl),
          '1.5 حبة');
      // 1.9 rounds to 2, so the dual.
      expect(formatIngredientWithUnit(1.9, 'piece', 'ar', TextDirection.rtl),
          '2 حبتين');
    });

    test('English reads the same unit label', () {
      expect(formatIngredientWithUnit(2 / 3, 'piece', 'en', TextDirection.ltr),
          '½ piece');
    });

    test('English takes the plural above one, and the measures never change',
        () {
      String en(num v, String unit) =>
          formatIngredientWithUnit(v, unit, 'en', TextDirection.ltr);
      expect(en(1, 'piece'), '1 piece');
      expect(en(3, 'piece'), '3 pieces');
      expect(en(2, 'clove'), '2 cloves');
      expect(en(2, 'bunch'), '2 bunches');
      expect(en(1.5, 'cup'), '1½ cups');
      expect(en(0.75, 'cup'), '¾ cup');
      expect(en(2, 'tbsp'), '2 tbsp');
      expect(en(250, 'g'), '250 g');
    });
  });
}
