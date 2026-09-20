import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import 'meal_randomizer.dart';
import 'recipe_suitability_service.dart';

/// The pick behind the Food Roulette, kept out of the widget so it can be
/// unit-tested with a seeded [MealRandomizer].
///
/// The roulette used to be `pool[Random().nextInt(pool.length)]` — uniform
/// over every meal in a category, ignoring the profile the user filled in
/// at onboarding. That could hand someone a dish containing an allergen
/// they had declared strict, and they'd only find out on the meal detail
/// screen. Everything a pick should respect already had a service; the
/// roulette just wasn't calling any of it.
///
/// Returns null when [profile] rules out every meal in [pool]. That is
/// deliberately NOT a fall back to an unfiltered pick: falling back would
/// reintroduce exactly the bug this filter exists to fix, at the one
/// moment it matters most. The caller tells the user instead.
Meal? pickRouletteMeal({
  required List<Meal> pool,
  required NutritionProfile? profile,
  required MealRandomizer randomizer,
}) {
  if (pool.isEmpty) return null;

  // No profile — the user never set one up, so there is nothing to filter
  // against and today's behaviour is already correct. Not a degraded path.
  if (profile == null) return randomizer.pick(pool);

  final allowed = [
    for (final meal in pool)
      if (evaluateRecipeSuitability(meal: meal, profile: profile).isAllowed) meal,
  ];
  if (allowed.isEmpty) return null;

  return randomizer.pick(allowed);
}
