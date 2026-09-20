import 'dart:ui' show TextDirection;

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/widgets/format_quantity.dart';

void main() {
  group('formatCookingQuantity', () {
    test('writes quarter steps as fraction glyphs', () {
      expect(formatCookingQuantity(0.25, TextDirection.ltr), '¼');
      expect(formatCookingQuantity(0.5, TextDirection.ltr), '½');
      expect(formatCookingQuantity(0.75, TextDirection.ltr), '¾');
    });

    test('writes a mixed number as whole plus glyph', () {
      expect(formatCookingQuantity(1.5, TextDirection.ltr), '1½');
      expect(formatCookingQuantity(2.25, TextDirection.ltr), '2¼');
      expect(formatCookingQuantity(3.75, TextDirection.ltr), '3¾');
    });

    test('leaves whole numbers alone', () {
      expect(formatCookingQuantity(1, TextDirection.ltr), '1');
      expect(formatCookingQuantity(4, TextDirection.ltr), '4');
      expect(formatCookingQuantity(0, TextDirection.ltr), '0');
    });

    test('falls back to a plain number off the quarter steps', () {
      // An aggregated shopping-list total is not a quarter step and must
      // not be rounded to one.
      expect(formatCookingQuantity(2.33, TextDirection.ltr), '2.33');
      expect(formatCookingQuantity(0.3, TextDirection.ltr), '0.3');
    });

    test('survives the float noise that scaling a recipe produces', () {
      // 3 servings of a 4-serving recipe calling for 1 onion.
      expect(formatCookingQuantity(1 * 3 / 4, TextDirection.ltr), '¾');
      // 6 servings of a 4-serving recipe calling for 1 tbsp.
      expect(formatCookingQuantity(1 * 6 / 4, TextDirection.ltr), '1½');
    });

    test('agrees with qty_text() in social/render_cards.py', () {
      // The card renderer and the app must write the same amount the same
      // way; its FRACTIONS map is exactly these three.
      expect(formatCookingQuantity(0.25, TextDirection.ltr), '¼');
      expect(formatCookingQuantity(1.5, TextDirection.ltr), '1½');
    });
  });

  group('formatQuantity', () {
    test('stays a plain number, for nutrition figures and serving counts', () {
      expect(formatQuantity(0.5), '0.5');
      expect(formatQuantity(1304), '1304');
      expect(formatQuantity(12.5), '12.5');
    });
  });

  group('formatCookingQuantity in a right-to-left layout', () {
    // U+00BC to U+00BE are bidi class ON, not EN, so in an RTL paragraph the
    // neutral takes the paragraph direction and swaps with the digit next to
    // it: 1 and a half is laid out reading half and then 1. A cook reads the
    // wrong amount, and it looks intentional rather than broken.
    test('a mixed number becomes a decimal, which has nothing to reorder', () {
      expect(formatCookingQuantity(1.5, TextDirection.rtl), '1.5');
      expect(formatCookingQuantity(2.25, TextDirection.rtl), '2.25');
      expect(formatCookingQuantity(3.75, TextDirection.rtl), '3.75');
    });

    test('a pure fraction keeps its glyph, having no digit to swap with', () {
      expect(formatCookingQuantity(0.25, TextDirection.rtl), '¼');
      expect(formatCookingQuantity(0.5, TextDirection.rtl), '½');
      expect(formatCookingQuantity(0.75, TextDirection.rtl), '¾');
    });

    test('whole numbers are identical in both directions', () {
      for (final n in [1, 4, 0]) {
        expect(formatCookingQuantity(n, TextDirection.rtl),
            formatCookingQuantity(n, TextDirection.ltr));
      }
    });

    test('no glyph survives in an RTL mixed number, in any quarter step', () {
      for (final v in [1.25, 1.5, 1.75, 2.25, 9.75]) {
        final out = formatCookingQuantity(v, TextDirection.rtl);
        expect(out, isNot(contains('¼')));
        expect(out, isNot(contains('½')));
        expect(out, isNot(contains('¾')));
      }
    });
  });

}
