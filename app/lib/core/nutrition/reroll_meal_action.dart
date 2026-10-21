import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import 'meal_rating_service.dart';
import 'personalized_weekly_plan_generator.dart';
import 'plan_kitchens.dart';

/// Meal ids already shown for a given (day, category) "pick something
/// different" session — ephemeral, in-memory only (resets on app
/// restart), keyed by [rerollSlotKey]. Its only job is keeping repeated
/// taps on the same slot cycling through the eligible pool instead of
/// looping straight back to something the user just dismissed.
final rerollExclusionsProvider = StateProvider.family<Set<String>, String>((ref, slotKey) => const {});

String rerollSlotKey({required String day, required String category}) => '$day|$category';

/// The "pick something different" action behind the reroll button next to
/// a planned meal — replaces just that one meal (see [rerollMeal]) and
/// remembers it was shown so the next tap on the same slot won't offer it
/// straight back. Returns false (and leaves the plan untouched) when
/// there's no eligible alternative for this profile, so the caller can
/// tell the user rather than silently doing nothing.
Future<bool> rerollPlannedMeal(
  WidgetRef ref, {
  required String day,
  required String mealId,
}) async {
  final profile = ref.read(nutritionProfileProvider).valueOrNull;
  if (profile == null) return false;
  final currentPlan = ref.read(weeklyPlanProvider).valueOrNull;
  if (currentPlan == null) return false;
  // Candidates are the Egyptian dishes plus the chosen kitchens', exactly as
  // the generator sees them. The dish being replaced is added if it is not
  // already there, because it may come from a kitchen that has since been
  // switched off, and rerollMeal has to find it to know its category.
  final pool = buildPlanPool(
    egyptian: await ref.read(mealsProvider.future),
    world: await ref.read(worldMealsProvider.future),
    kitchens: ref.read(planKitchensProvider),
    ratingWeights: ref.read(mealRatingWeightsProvider),
  );
  final allMeals = await ref.read(allMealsProvider.future);
  final meals = [
    ...pool.meals,
    for (final meal in allMeals)
      if (meal.id == mealId && !pool.meals.any((m) => m.id == mealId)) meal,
  ];

  String? category;
  for (final meal in meals) {
    if (meal.id == mealId) {
      category = meal.category.name;
      break;
    }
  }
  if (category == null) return false;

  final slotKey = rerollSlotKey(day: day, category: category);
  final exclusions = ref.read(rerollExclusionsProvider(slotKey));

  final updatedPlan = rerollMeal(
    currentPlan: currentPlan,
    day: day,
    currentMealId: mealId,
    meals: meals,
    profile: profile,
    excludedMealIds: exclusions,
    mealRatingWeights: pool.weights,
  );
  if (identical(updatedPlan, currentPlan)) return false;

  final uid = ref.read(currentUidProvider);
  await ref.read(planRepositoryProvider).save(uid, updatedPlan);
  ref.read(rerollExclusionsProvider(slotKey).notifier).state = {...exclusions, mealId};
  return true;
}
