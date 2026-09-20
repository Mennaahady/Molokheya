import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/widgets/format_quantity.dart';

void main() {
  group('formatCookingQuantity', () {
    test('writes quarter steps as fraction glyphs', () {
      expect(formatCookingQuantity(0.25), '¼');
      expect(formatCookingQuantity(0.5), '½');
      expect(formatCookingQuantity(0.75), '¾');
    });

    test('writes a mixed number as whole plus glyph', () {
      expect(formatCookingQuantity(1.5), '1½');
      expect(formatCookingQuantity(2.25), '2¼');
      expect(formatCookingQuantity(3.75), '3¾');
    });

    test('leaves whole numbers alone', () {
      expect(formatCookingQuantity(1), '1');
      expect(formatCookingQuantity(4), '4');
      expect(formatCookingQuantity(0), '0');
    });

    test('falls back to a plain number off the quarter steps', () {
      // An aggregated shopping-list total is not a quarter step and must
      // not be rounded to one.
      expect(formatCookingQuantity(2.33), '2.33');
      expect(formatCookingQuantity(0.3), '0.3');
    });

    test('survives the float noise that scaling a recipe produces', () {
      // 3 servings of a 4-serving recipe calling for 1 onion.
      expect(formatCookingQuantity(1 * 3 / 4), '¾');
      // 6 servings of a 4-serving recipe calling for 1 tbsp.
      expect(formatCookingQuantity(1 * 6 / 4), '1½');
    });

    test('agrees with qty_text() in social/render_cards.py', () {
      // The card renderer and the app must write the same amount the same
      // way; its FRACTIONS map is exactly these three.
      expect(formatCookingQuantity(0.25), '¼');
      expect(formatCookingQuantity(1.5), '1½');
    });
  });

  group('formatQuantity', () {
    test('stays a plain number, for nutrition figures and serving counts', () {
      expect(formatQuantity(0.5), '0.5');
      expect(formatQuantity(1304), '1304');
      expect(formatQuantity(12.5), '12.5');
    });
  });
}
