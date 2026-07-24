import '../../data/models/nutrition_plan_generation_context.dart';
import '../../data/models/nutrition_profile.dart';

/// Why a stored plan no longer matches the user's profile — kept distinct
/// from a plain boolean because Custom-target mode needs to tell these
/// apart: a target-only change is a no-op in Custom mode (targets are
/// pinned to whatever the user typed), but an eligibility change must
/// *always* regenerate, Custom mode or not.
enum PlanInvalidationReason { none, targetsChanged, eligibilityChanged }

/// The single place old-vs-new profile comparison happens — used by both
/// the profile-save flow (which has the real previous [NutritionProfile])
/// and, via [NutritionPlanGenerationContext.matches], the auto-regenerate
/// check (which only has the fingerprint stored on the plan). Comparing
/// the *resulting* targets rather than the raw inputs (age/weight/sex/
/// activity/goal) is what makes Custom mode "just work" without a special
/// case: if weight changes but Custom mode keeps targets pinned, targets
/// genuinely haven't changed, so this correctly reports no target-driven
/// invalidation — while an allergy/preference change is still always
/// caught regardless of target mode.
PlanInvalidationReason getPlanInvalidationReason({
  required NutritionProfile? oldProfile,
  required NutritionProfile newProfile,
}) {
  if (oldProfile == null) return PlanInvalidationReason.targetsChanged; // never generated before

  final oldContext = NutritionPlanGenerationContext.fromProfile(oldProfile);
  final newContext = NutritionPlanGenerationContext.fromProfile(newProfile);

  final targetsChanged = oldContext.calorieTarget != newContext.calorieTarget ||
      oldContext.proteinTarget != newContext.proteinTarget ||
      oldContext.carbTarget != newContext.carbTarget ||
      oldContext.fatTarget != newContext.fatTarget;
  if (targetsChanged) return PlanInvalidationReason.targetsChanged;

  final eligibilityChanged = !_mapEquals(oldContext.allergiesAndIntolerances, newContext.allergiesAndIntolerances) ||
      !_mapEquals(oldContext.dietaryPreferenceKinds, newContext.dietaryPreferenceKinds) ||
      !_mapEquals(oldContext.religiousPreferences, newContext.religiousPreferences) ||
      !_listEquals(oldContext.excludedIngredientIds, newContext.excludedIngredientIds) ||
      !_listEquals(oldContext.dislikedIngredientIds, newContext.dislikedIngredientIds);
  if (eligibilityChanged) return PlanInvalidationReason.eligibilityChanged;

  return PlanInvalidationReason.none;
}

/// Convenience boolean wrapper — most callers just need "regenerate or
/// not", not the reason.
bool shouldRegeneratePlan({required NutritionProfile? oldProfile, required NutritionProfile newProfile}) =>
    getPlanInvalidationReason(oldProfile: oldProfile, newProfile: newProfile) != PlanInvalidationReason.none;

bool _mapEquals(Map<String, bool> a, Map<String, bool> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
