import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/services/home_recommendation_service.dart';
import 'package:molokheya/data/models/weekly_plan.dart';

void main() {
  // A Sunday, so "today" is the first entry in weekDayOrder.
  final sunday = DateTime(2026, 9, 20);

  group('upcomingPlannedMeals', () {
    test('shows one meal per day, never two from the same day', () {
      // A generated plan gives every day a breakfast, a main and a side.
      var plan = WeeklyPlan.empty();
      for (final day in ['sun', 'mon', 'tue']) {
        plan = plan
            .addMeal(day: day, mealId: '${day}_breakfast')
            .addMeal(day: day, mealId: '${day}_main')
            .addMeal(day: day, mealId: '${day}_side');
      }

      final upcoming = upcomingPlannedMeals(plan, sunday);

      expect(upcoming.map((u) => u.day).toList(), ['sun', 'mon', 'tue']);
      expect(upcoming.map((u) => u.mealId).toList(),
          ['sun_breakfast', 'mon_breakfast', 'tue_breakfast']);
    });

    test('skips empty days rather than stopping at them', () {
      final plan = WeeklyPlan.empty()
          .addMeal(day: 'sun', mealId: 'molokhia_chicken')
          .addMeal(day: 'wed', mealId: 'koshari')
          .addMeal(day: 'fri', mealId: 'sayadeya');

      final upcoming = upcomingPlannedMeals(plan, sunday);

      expect(upcoming.map((u) => u.day).toList(), ['sun', 'wed', 'fri']);
    });

    test('honours the limit', () {
      var plan = WeeklyPlan.empty();
      for (final day in weekDayOrder) {
        plan = plan.addMeal(day: day, mealId: '${day}_main');
      }

      expect(upcomingPlannedMeals(plan, sunday).length, 3);
      expect(upcomingPlannedMeals(plan, sunday, limit: 5).length, 5);
    });

    test('starts from today and wraps past the end of the week', () {
      final friday = DateTime(2026, 9, 25);
      var plan = WeeklyPlan.empty();
      for (final day in weekDayOrder) {
        plan = plan.addMeal(day: day, mealId: '${day}_main');
      }

      final upcoming = upcomingPlannedMeals(plan, friday);

      expect(upcoming.map((u) => u.day).toList(), ['fri', 'sat', 'sun']);
    });

    test('is empty for an empty plan', () {
      expect(upcomingPlannedMeals(WeeklyPlan.empty(), sunday), isEmpty);
    });
  });
}
