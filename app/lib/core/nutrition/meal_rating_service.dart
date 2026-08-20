import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/cooked_meal_entry.dart';
import '../../data/repositories/cooked_meal_repository.dart';
import 'nutrition_constants.dart';

/// Averages every rated [CookedMealEntry] per meal, then converts that
/// average into a selection-weight multiplier the Molokheya+ plan
/// generator can use directly (see personalized_weekly_plan_generator.dart)
/// — 1.0 at a neutral 3-star average, above 1.0 for meals rated higher,
/// below for meals rated lower, clamped to
/// [NutritionConstants.minRatingWeight]..[NutritionConstants.maxRatingWeight]
/// so a badly-rated meal is only ever less likely, never impossible. A meal
/// with no ratings on file simply has no entry in the returned map — the
/// generator treats a missing key as weight 1.0, today's exact uniform
/// behavior, so this is a pure no-op until the user actually starts rating
/// meals.
Map<String, double> mealRatingWeights(List<CookedMealEntry> entries) {
  final ratingSums = <String, double>{};
  final ratingCounts = <String, int>{};

  for (final entry in entries) {
    final rating = entry.rating;
    if (rating == null) continue;
    ratingSums[entry.mealId] = (ratingSums[entry.mealId] ?? 0) + rating;
    ratingCounts[entry.mealId] = (ratingCounts[entry.mealId] ?? 0) + 1;
  }

  return {
    for (final mealId in ratingSums.keys)
      mealId: (1.0 +
              NutritionConstants.ratingWeightPerStarDelta *
                  ((ratingSums[mealId]! / ratingCounts[mealId]!) - 3))
          .clamp(NutritionConstants.minRatingWeight, NutritionConstants.maxRatingWeight),
  };
}

final mealRatingWeightsProvider = Provider<Map<String, double>>((ref) {
  final entries = ref.watch(cookedMealsProvider).valueOrNull ?? const [];
  return mealRatingWeights(entries);
});
