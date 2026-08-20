import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/meal_rating_service.dart';
import 'package:molokheya/core/nutrition/nutrition_constants.dart';
import 'package:molokheya/data/models/cooked_meal_entry.dart';

CookedMealEntry _entry(String mealId, {int? rating}) => CookedMealEntry(
      id: '$mealId-${rating ?? 'unrated'}-${DateTime.now().microsecondsSinceEpoch}',
      mealId: mealId,
      cookedAt: DateTime(2026, 1, 1),
      rating: rating,
    );

void main() {
  test('a meal with no ratings on file has no entry in the weights map', () {
    final weights = mealRatingWeights([_entry('m1')]);
    expect(weights.containsKey('m1'), isFalse);
  });

  test('a 5-star average produces a weight above 1.0', () {
    final weights = mealRatingWeights([_entry('m1', rating: 5), _entry('m1', rating: 5)]);
    expect(weights['m1'], greaterThan(1.0));
    expect(weights['m1'], lessThanOrEqualTo(NutritionConstants.maxRatingWeight));
  });

  test('a 1-star average produces a weight below 1.0, clamped at minRatingWeight', () {
    final weights = mealRatingWeights([_entry('m1', rating: 1)]);
    expect(weights['m1'], NutritionConstants.minRatingWeight);
  });

  test('a 3-star average is exactly neutral (1.0)', () {
    final weights = mealRatingWeights([_entry('m1', rating: 3)]);
    expect(weights['m1'], 1.0);
  });

  test('averages across multiple ratings for the same meal', () {
    final weights = mealRatingWeights([
      _entry('m1', rating: 5),
      _entry('m1', rating: 1),
    ]);
    // Average is 3 -> neutral weight.
    expect(weights['m1'], 1.0);
  });

  test('unrated entries are ignored, not counted as zero', () {
    final weights = mealRatingWeights([_entry('m1', rating: 5), _entry('m1')]);
    // Unrated entries don't factor into the average — this must equal the
    // 5-star-only weight, not something dragged toward neutral by the
    // unrated entry.
    expect(weights['m1'], mealRatingWeights([_entry('m1', rating: 5)])['m1']);
  });
}
