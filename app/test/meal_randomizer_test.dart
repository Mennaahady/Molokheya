import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/meal_randomizer.dart';

void main() {
  group('pick', () {
    test('throws on an empty list', () {
      final random = MealRandomizer.seeded(1);
      expect(() => random.pick<int>(const []), throwsA(anything));
    });
  });

  group('pickWeighted', () {
    test('a heavier weight is picked more often across many draws', () {
      final random = MealRandomizer.seeded(7);
      final items = ['a', 'b'];
      final counts = {'a': 0, 'b': 0};
      for (var i = 0; i < 2000; i++) {
        final picked = random.pickWeighted(items, const [9.0, 1.0]);
        counts[picked] = counts[picked]! + 1;
      }
      expect(counts['a']!, greaterThan(counts['b']!));
      // 'b' still has a nonzero (never-excluded) chance.
      expect(counts['b']!, greaterThan(0));
    });

    test('falls back to uniform pick when every weight is zero', () {
      final random = MealRandomizer.seeded(3);
      final items = ['a', 'b', 'c'];
      final counts = {'a': 0, 'b': 0, 'c': 0};
      for (var i = 0; i < 900; i++) {
        final picked = random.pickWeighted(items, const [0.0, 0.0, 0.0]);
        counts[picked] = counts[picked]! + 1;
      }
      for (final count in counts.values) {
        expect(count, greaterThan(0));
      }
    });

    test('throws on an empty list', () {
      final random = MealRandomizer.seeded(1);
      expect(() => random.pickWeighted<int>(const [], const []), throwsA(anything));
    });
  });
}
