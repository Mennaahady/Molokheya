import 'enums.dart';
import 'nutrition_profile.dart';

/// A snapshot of every profile field that actually influences plan
/// generation — targets (however they were arrived at: calculated or
/// manual) plus every eligibility-affecting preference. Stored alongside a
/// generated [WeeklyPlan] so a later check can tell "is this plan still
/// valid for the user's *current* profile" without needing the historical
/// previous-profile object kept around in memory — the fingerprint travels
/// with the plan itself.
///
/// Deliberately excludes fields that don't affect generation (e.g. age/
/// height/sex/activity/goal aren't compared directly — a change to any of
/// those already shows up here indirectly, because it changes the
/// computed `targets` the fingerprint *does* track; comparing the
/// resulting numbers instead of the raw inputs is what makes Custom mode
/// "just work" without a special case: if weight changes but Custom mode
/// keeps targets pinned, the fingerprint is unchanged and no regeneration
/// is triggered on that basis alone).
class NutritionPlanGenerationContext {
  final double calorieTarget;
  final double proteinTarget;
  final double carbTarget;
  final double fatTarget;
  final Map<String, bool> allergiesAndIntolerances;
  final Map<String, bool> dietaryPreferenceKinds;
  final Map<String, bool> religiousPreferences;
  final List<String> excludedIngredientIds;
  final List<String> dislikedIngredientIds;
  final double? budgetAmountEgp;
  final BudgetPeriod? budgetPeriod;

  const NutritionPlanGenerationContext({
    required this.calorieTarget,
    required this.proteinTarget,
    required this.carbTarget,
    required this.fatTarget,
    required this.allergiesAndIntolerances,
    required this.dietaryPreferenceKinds,
    required this.religiousPreferences,
    required this.excludedIngredientIds,
    required this.dislikedIngredientIds,
    this.budgetAmountEgp,
    this.budgetPeriod,
  });

  factory NutritionPlanGenerationContext.fromProfile(NutritionProfile profile) {
    final prefs = profile.dietaryPreferences;
    return NutritionPlanGenerationContext(
      calorieTarget: profile.targets.calories,
      proteinTarget: profile.targets.proteinGrams,
      carbTarget: profile.targets.carbsGrams,
      fatTarget: profile.targets.fatGrams,
      allergiesAndIntolerances: Map.of(prefs.allergiesAndIntolerances),
      dietaryPreferenceKinds: Map.of(prefs.dietaryPreferenceKinds),
      religiousPreferences: Map.of(prefs.religiousPreferences),
      excludedIngredientIds: List.of(prefs.excludedIngredientIds),
      dislikedIngredientIds: List.of(prefs.dislikedIngredientIds),
      budgetAmountEgp: profile.targets.budgetAmountEgp,
      budgetPeriod: profile.targets.budgetPeriod,
    );
  }

  /// Whether generating from [profile] right now would produce the exact
  /// same fingerprint as this one — i.e. whether a plan generated under
  /// this context is still valid for that profile.
  bool matches(NutritionProfile profile) => this == NutritionPlanGenerationContext.fromProfile(profile);

  @override
  bool operator ==(Object other) =>
      other is NutritionPlanGenerationContext &&
      calorieTarget == other.calorieTarget &&
      proteinTarget == other.proteinTarget &&
      carbTarget == other.carbTarget &&
      fatTarget == other.fatTarget &&
      _mapEquals(allergiesAndIntolerances, other.allergiesAndIntolerances) &&
      _mapEquals(dietaryPreferenceKinds, other.dietaryPreferenceKinds) &&
      _mapEquals(religiousPreferences, other.religiousPreferences) &&
      _listEquals(excludedIngredientIds, other.excludedIngredientIds) &&
      _listEquals(dislikedIngredientIds, other.dislikedIngredientIds) &&
      budgetAmountEgp == other.budgetAmountEgp &&
      budgetPeriod == other.budgetPeriod;

  @override
  int get hashCode => Object.hash(
        calorieTarget,
        proteinTarget,
        carbTarget,
        fatTarget,
        allergiesAndIntolerances.length,
        dietaryPreferenceKinds.length,
        religiousPreferences.length,
        excludedIngredientIds.length,
        dislikedIngredientIds.length,
        budgetAmountEgp,
        budgetPeriod,
      );

  factory NutritionPlanGenerationContext.fromJson(Map<String, dynamic> json) => NutritionPlanGenerationContext(
        calorieTarget: (json['calorie_target'] as num).toDouble(),
        proteinTarget: (json['protein_target'] as num).toDouble(),
        carbTarget: (json['carb_target'] as num).toDouble(),
        fatTarget: (json['fat_target'] as num).toDouble(),
        allergiesAndIntolerances: _readBoolMap(json['allergies_and_intolerances']),
        dietaryPreferenceKinds: _readBoolMap(json['dietary_preference_kinds']),
        religiousPreferences: _readBoolMap(json['religious_preferences']),
        excludedIngredientIds: _readStringList(json['excluded_ingredient_ids']),
        dislikedIngredientIds: _readStringList(json['disliked_ingredient_ids']),
        budgetAmountEgp: (json['budget_amount_egp'] as num?)?.toDouble(),
        budgetPeriod:
            json['budget_period'] != null ? budgetPeriodFromId(json['budget_period'] as String) : null,
      );

  Map<String, dynamic> toJson() => {
        'calorie_target': calorieTarget,
        'protein_target': proteinTarget,
        'carb_target': carbTarget,
        'fat_target': fatTarget,
        'allergies_and_intolerances': allergiesAndIntolerances,
        'dietary_preference_kinds': dietaryPreferenceKinds,
        'religious_preferences': religiousPreferences,
        'excluded_ingredient_ids': excludedIngredientIds,
        'disliked_ingredient_ids': dislikedIngredientIds,
        'budget_amount_egp': budgetAmountEgp,
        'budget_period': budgetPeriod?.name,
      };
}

Map<String, bool> _readBoolMap(Object? value) =>
    (value as Map<String, dynamic>? ?? const {}).map((k, v) => MapEntry(k, v as bool));

List<String> _readStringList(Object? value) =>
    (value as List<dynamic>? ?? const []).map((e) => e as String).toList();

bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) return false;
  }
  return true;
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
