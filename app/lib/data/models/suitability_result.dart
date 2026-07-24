/// Every kind of reason [RecipeSuitabilityService] can attach to a result —
/// deliberately an enum (not a formatted string) so the UI layer decides
/// how to phrase each one per language, the same pattern used by
/// TodaySuggestionKind elsewhere in this app. [detail] carries whichever
/// id the reason needs to interpolate (an allergy name, preference name,
/// or ingredient id) — null when the reason needs no parameter.
enum SuitabilityReasonKind {
  fitsCalorieTarget,
  highProtein,
  goodFiber,
  withinFatLimit,
  withinSatFatLimit,
  withinSodiumLimit,
  withinSugarLimit,
  matchesFlexiblePreference,
  nutritionDataIncomplete,
  violatesStrictAllergy,
  violatesStrictPreference,
  violatesExcludedIngredient,
  violatesDislikedIngredient,
}

class SuitabilityReason {
  final SuitabilityReasonKind kind;
  final String? detail;

  const SuitabilityReason({required this.kind, this.detail});
}

/// The full, explainable result of checking one recipe against one user
/// profile. [isAllowed] is false the moment any strict restriction is
/// violated — in that case scoring/positive-reason fields are left at
/// their zero/empty defaults, since an excluded recipe was never scored.
class SuitabilityResult {
  final bool isAllowed;
  final List<SuitabilityReason> violations;
  final List<SuitabilityReason> matchedFlexiblePreferences;
  final double suitabilityScore;
  final double nutritionFitScore;
  final List<SuitabilityReason> positiveReasons;
  final num? suggestedServings;

  const SuitabilityResult({
    required this.isAllowed,
    this.violations = const [],
    this.matchedFlexiblePreferences = const [],
    this.suitabilityScore = 0,
    this.nutritionFitScore = 0,
    this.positiveReasons = const [],
    this.suggestedServings,
  });
}
