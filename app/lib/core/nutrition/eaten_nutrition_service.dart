import '../../data/models/cooked_meal_entry.dart';
import '../../data/models/meal.dart';

/// What a person has eaten on one day, summed from their logged portions.
///
/// Counts only entries that record a portion ([CookedMealEntry.isEaten]).
/// A plain "I cooked this" entry says a dish was made, not how much of it
/// was eaten, so it is left out rather than guessed at.
class EatenNutritionTotals {
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double fiberGrams;

  /// How many logged portions went into the totals.
  final int mealCount;

  /// True when a logged dish was left out because it has no complete
  /// nutrition data, so the screen can say the total is partial instead of
  /// presenting it as final.
  final bool hasIncompleteData;

  const EatenNutritionTotals({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.fiberGrams,
    required this.mealCount,
    required this.hasIncompleteData,
  });

  static const zero = EatenNutritionTotals(
    calories: 0,
    proteinGrams: 0,
    carbsGrams: 0,
    fatGrams: 0,
    fiberGrams: 0,
    mealCount: 0,
    hasIncompleteData: false,
  );
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Sums the portions logged on [day] (the calendar day, in the phone's own
/// time), using each dish's stored nutrition per serving scaled by the
/// servings eaten. The same per-serving figures the rest of the app uses, so
/// the numbers never disagree with what the recipe screen says.
EatenNutritionTotals eatenNutritionForDay({
  required List<CookedMealEntry> entries,
  required DateTime day,
  required Map<String, Meal> mealsById,
}) {
  double calories = 0, protein = 0, carbs = 0, fat = 0, fiber = 0;
  var count = 0;
  var incomplete = false;

  for (final entry in entries) {
    final servings = entry.servings;
    if (servings == null || !_sameDay(entry.cookedAt, day)) continue;

    final meal = mealsById[entry.mealId];
    final nutrition = meal?.nutritionPerServing;
    if (meal == null || nutrition == null || !meal.nutritionDataComplete) {
      incomplete = true;
      continue;
    }
    final scaled = nutrition.scaledBy(servings);
    calories += scaled.calories;
    protein += scaled.proteinGrams;
    carbs += scaled.carbsGrams;
    fat += scaled.fatGrams;
    fiber += scaled.fiberGrams;
    count++;
  }

  return EatenNutritionTotals(
    calories: calories,
    proteinGrams: protein,
    carbsGrams: carbs,
    fatGrams: fat,
    fiberGrams: fiber,
    mealCount: count,
    hasIncompleteData: incomplete,
  );
}

/// The portions the log screen offers. Fixed rather than free entry: a
/// handful of choices is quicker on a phone and is all the precision the
/// recipe numbers justify.
const List<double> eatenPortionChoices = [0.5, 1, 1.5, 2];
