import '../../core/nutrition/planned_nutrition_service.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/models/weekly_plan.dart';

/// What the assistant is allowed to know about a Molokheya+ user's plan.
/// Names and numbers only: no age, weight, allergies, photos or email, and
/// no goal either: the privacy policy lists "goal" as profile data that is
/// never shared.
Map<String, dynamic> buildAssistantSnapshot({
  required WeeklyPlan plan,
  required Map<String, Meal> mealsById,
  NutritionTargets? targets,
  required String languageCode,
  required DateTime now,
}) {
  final days = <String, List<Map<String, dynamic>>>{};
  final dayTotals = <String, Map<String, dynamic>>{};

  for (final day in weekDayOrder) {
    final entries = <Map<String, dynamic>>[];
    for (final mealId in plan.days[day] ?? const <String>[]) {
      final meal = mealsById[mealId];
      final servings = plan.servingsFor(day: day, mealId: mealId) ?? 1.0;
      final nutrition = meal?.nutritionPerServing;
      final hasCalories = meal != null && nutrition != null && meal.nutritionDataComplete;
      entries.add({
        'meal': meal?.name(languageCode) ?? mealId,
        'servings': double.parse(servings.toStringAsFixed(1)),
        'calories': hasCalories ? nutrition.scaledBy(servings).calories.round() : null,
      });
    }
    days[day] = entries;

    final totals = plannedNutritionForDay(plan: plan, day: day, mealsById: mealsById);
    dayTotals[day] = {
      'calories': totals.calories.round(),
      'proteinG': totals.proteinGrams.round(),
      'carbsG': totals.carbsGrams.round(),
      'fatG': totals.fatGrams.round(),
      'incomplete': totals.hasIncompleteData,
    };
  }

  return {
    'today': weekDayOrder[now.weekday % 7],
    'targets': targets == null
        ? null
        : {
            'calories': targets.calories.round(),
            'proteinG': targets.proteinGrams.round(),
            'carbsG': targets.carbsGrams.round(),
            'fatG': targets.fatGrams.round(),
            'fiberG': targets.fiberGrams.round(),
          },
    'days': days,
    'dayTotals': dayTotals,
  };
}
