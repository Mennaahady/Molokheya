import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/weekly_plan.dart';

void main() {
  group('WeeklyPlan servings', () {
    test('addMeal with a servings value is retrievable via servingsFor', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'koshari', mealServings: 1.5);

      expect(plan.servingsFor(day: 'mon', mealId: 'koshari'), 1.5);
    });

    test('a manually-added meal (no servings passed) has no override', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'koshari');

      expect(plan.servingsFor(day: 'mon', mealId: 'koshari'), isNull);
    });

    test('removeMeal also clears its servings entry', () {
      final plan = WeeklyPlan.empty()
          .addMeal(day: 'mon', mealId: 'koshari', mealServings: 2)
          .removeMeal(day: 'mon', mealId: 'koshari');

      expect(plan.servingsFor(day: 'mon', mealId: 'koshari'), isNull);
      expect(plan.days['mon'], isEmpty);
    });

    test('survives a JSON round-trip', () {
      final plan = WeeklyPlan.empty()
          .addMeal(day: 'tue', mealId: 'ful', mealServings: 0.5)
          .withGeneratedWeekStart('2026-01-11');

      final restored = WeeklyPlan.fromJson(plan.toJson());

      expect(restored.days['tue'], ['ful']);
      expect(restored.servingsFor(day: 'tue', mealId: 'ful'), 0.5);
      expect(restored.generatedWeekStart, '2026-01-11');
    });

    test('a plan with no servings at all omits the key from JSON (backward compatible)', () {
      final plan = WeeklyPlan.empty().addMeal(day: 'wed', mealId: 'salad');

      expect(plan.toJson().containsKey('servings'), isFalse);
    });

    test('reading an old-format JSON doc with no servings key defaults to no overrides', () {
      final restored = WeeklyPlan.fromJson({
        'days': {'wed': ['salad']},
      });

      expect(restored.servingsFor(day: 'wed', mealId: 'salad'), isNull);
    });
  });
}
