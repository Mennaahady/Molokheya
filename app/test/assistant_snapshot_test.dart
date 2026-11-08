import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/features/assistant/assistant_snapshot.dart';

Meal _meal(String id, String en, String ar, double calories, {bool complete = true}) => Meal(
      id: id,
      nameAr: ar,
      nameEn: en,
      category: MealCategory.mainDish,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 1,
      steps: const [],
      ingredients: const [],
      nutritionPerServing: RecipeNutritionPerServing(
        calories: calories,
        proteinGrams: 10,
        carbsGrams: 20,
        fatGrams: 5,
        satFatGrams: 1,
        fiberGrams: 2,
        sugarGrams: 2,
        sodiumMg: 100,
        servingSizeGrams: 200,
      ),
      nutritionDataComplete: complete,
    );

const _targets = NutritionTargets(
  calories: 2000,
  proteinGrams: 100,
  carbsGrams: 250,
  fatGrams: 70,
  fiberGrams: 30,
);

void main() {
  // 2026-10-12 is a Monday.
  final monday = DateTime(2026, 10, 12, 9);

  test('names today and the daily targets, and nothing about the user\'s goal', () {
    final snapshot = buildAssistantSnapshot(
      plan: WeeklyPlan.empty(),
      mealsById: const {},
      targets: _targets,
      languageCode: 'en',
      now: monday,
    );
    expect(snapshot['today'], 'mon');
    expect(snapshot['targets'], {
      'calories': 2000,
      'proteinG': 100,
      'carbsG': 250,
      'fatG': 70,
      'fiberG': 30,
    });
    // "goal" is on the privacy policy's list of profile data, which is never
    // shared. It must not reach the assistant.
    expect(snapshot.containsKey('goal'), isFalse);
  });

  test('lists planned meals by name in the requested language with scaled calories', () {
    final plan = WeeklyPlan.empty().addMeal(day: 'mon', mealId: 'k', mealServings: 1.5);
    final mealsById = {'k': _meal('k', 'Koshari', 'كشري', 400)};

    final en = buildAssistantSnapshot(
        plan: plan, mealsById: mealsById, targets: _targets, languageCode: 'en', now: monday);
    final ar = buildAssistantSnapshot(
        plan: plan, mealsById: mealsById, targets: _targets, languageCode: 'ar', now: monday);

    expect(en['days']['mon'], [
      {'meal': 'Koshari', 'servings': 1.5, 'calories': 600},
    ]);
    expect(ar['days']['mon'][0]['meal'], 'كشري');
  });

  test('totals each day and flags incomplete nutrition data', () {
    final plan = WeeklyPlan.empty().addMeal(day: 'tue', mealId: 'a').addMeal(day: 'tue', mealId: 'b');
    final mealsById = {
      'a': _meal('a', 'A', 'أ', 300),
      'b': _meal('b', 'B', 'ب', 200, complete: false),
    };
    final snapshot = buildAssistantSnapshot(
        plan: plan, mealsById: mealsById, targets: _targets, languageCode: 'en', now: monday);

    expect(snapshot['dayTotals']['tue']['calories'], 300);
    expect(snapshot['dayTotals']['tue']['incomplete'], true);
    expect(snapshot['days']['tue'][1]['calories'], isNull);
  });

  test('works without a nutrition profile', () {
    final snapshot = buildAssistantSnapshot(
      plan: WeeklyPlan.empty(),
      mealsById: const {},
      targets: null,
      languageCode: 'en',
      now: monday,
    );
    expect(snapshot['targets'], isNull);
  });

  test('a planned meal missing from the catalogue is named by its id and has no calories', () {
    final plan = WeeklyPlan.empty().addMeal(day: 'wed', mealId: 'ghost');
    final snapshot = buildAssistantSnapshot(
        plan: plan, mealsById: const {}, targets: null, languageCode: 'en', now: monday);
    expect(snapshot['days']['wed'], [
      {'meal': 'ghost', 'servings': 1.0, 'calories': null},
    ]);
  });

  test('never contains personal profile fields, including the goal', () {
    final snapshot = buildAssistantSnapshot(
        plan: WeeklyPlan.empty(),
        mealsById: const {},
        targets: _targets,
        languageCode: 'en',
        now: monday);
    final text = snapshot.toString().toLowerCase();
    for (final banned in ['allerg', 'weight', 'photo', 'email', 'goal', 'lose', 'gain']) {
      expect(text.contains(banned), isFalse, reason: 'snapshot leaked "$banned"');
    }
    expect(snapshot.keys.toSet(), {'today', 'targets', 'days', 'dayTotals'});
  });
}
