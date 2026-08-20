import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

/// The final daily numbers the rest of the app reads — whichever way they
/// were arrived at (calculated then adjusted, or fully manual), a saved
/// profile always has concrete targets here. Optional limits are null when
/// the user hasn't set one, meaning "no limit configured", not zero.
class NutritionTargets {
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double fiberGrams;
  final double? sodiumLimitMg;
  final double? sugarLimitG;
  final double? satFatLimitG;

  /// Optional spending limit — [budgetPeriod] says what [budgetAmountEgp]
  /// applies to (a single meal, a day, a week, or four weeks). Both null
  /// together means "no budget set", same "null = not set" idiom as the
  /// limits above; the UI is responsible for keeping them set/unset in
  /// tandem, not this model.
  final double? budgetAmountEgp;
  final BudgetPeriod? budgetPeriod;

  const NutritionTargets({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.fiberGrams,
    this.sodiumLimitMg,
    this.sugarLimitG,
    this.satFatLimitG,
    this.budgetAmountEgp,
    this.budgetPeriod,
  });

  factory NutritionTargets.fromJson(Map<String, dynamic> json) => NutritionTargets(
        calories: (json['calories'] as num).toDouble(),
        proteinGrams: (json['protein_g'] as num).toDouble(),
        carbsGrams: (json['carbs_g'] as num).toDouble(),
        fatGrams: (json['fat_g'] as num).toDouble(),
        fiberGrams: (json['fiber_g'] as num).toDouble(),
        sodiumLimitMg: (json['sodium_limit_mg'] as num?)?.toDouble(),
        sugarLimitG: (json['sugar_limit_g'] as num?)?.toDouble(),
        satFatLimitG: (json['sat_fat_limit_g'] as num?)?.toDouble(),
        budgetAmountEgp: (json['budget_amount_egp'] as num?)?.toDouble(),
        budgetPeriod:
            json['budget_period'] != null ? budgetPeriodFromId(json['budget_period'] as String) : null,
      );

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein_g': proteinGrams,
        'carbs_g': carbsGrams,
        'fat_g': fatGrams,
        'fiber_g': fiberGrams,
        'sodium_limit_mg': sodiumLimitMg,
        'sugar_limit_g': sugarLimitG,
        'sat_fat_limit_g': satFatLimitG,
        'budget_amount_egp': budgetAmountEgp,
        'budget_period': budgetPeriod?.name,
      };
}

/// Every allergy/preference map is keyed by the relevant enum's `.name` and
/// valued by "is this strict" (true = must exclude incompatible recipes
/// entirely; false = flexible, only affects ranking). Presence in a map
/// means the user selected it at all; absence means not selected.
/// [excludedIngredientIds] are always hard excludes (equivalent to a
/// strict restriction); [dislikedIngredientIds] are always soft
/// (ranking-only) — these are deliberately separate lists, not the same
/// list with a flag, since they come from different UI actions.
class DietaryPreferences {
  final Map<String, bool> allergiesAndIntolerances;
  final Map<String, bool> dietaryPreferenceKinds;
  final Map<String, bool> religiousPreferences;
  final List<String> excludedIngredientIds;
  final List<String> dislikedIngredientIds;

  const DietaryPreferences({
    this.allergiesAndIntolerances = const {},
    this.dietaryPreferenceKinds = const {},
    this.religiousPreferences = const {},
    this.excludedIngredientIds = const [],
    this.dislikedIngredientIds = const [],
  });

  factory DietaryPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DietaryPreferences();
    Map<String, bool> readBoolMap(String key) =>
        (json[key] as Map<String, dynamic>? ?? const {}).map((k, v) => MapEntry(k, v as bool));
    return DietaryPreferences(
      allergiesAndIntolerances: readBoolMap('allergies_and_intolerances'),
      dietaryPreferenceKinds: readBoolMap('dietary_preference_kinds'),
      religiousPreferences: readBoolMap('religious_preferences'),
      excludedIngredientIds:
          (json['excluded_ingredient_ids'] as List<dynamic>? ?? const []).map((e) => e as String).toList(),
      dislikedIngredientIds:
          (json['disliked_ingredient_ids'] as List<dynamic>? ?? const []).map((e) => e as String).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'allergies_and_intolerances': allergiesAndIntolerances,
        'dietary_preference_kinds': dietaryPreferenceKinds,
        'religious_preferences': religiousPreferences,
        'excluded_ingredient_ids': excludedIngredientIds,
        'disliked_ingredient_ids': dislikedIngredientIds,
      };
}

/// A user's personal nutrition profile. Lives at
/// `users/{uid}/nutritionProfile/current` (see firestore_service.dart) —
/// local to that account, never public, matching how weeklyPlan/
/// shoppingList are already scoped.
class NutritionProfile {
  final int age;
  final double heightCm;
  final double currentWeightKg;
  final double? targetWeightKg;
  final BiologicalSex sex;
  final ActivityLevel activityLevel;
  final NutritionGoal goal;

  /// True once the user has edited away from the calculated suggestion (or
  /// chose [NutritionGoal.custom]) — shown in the UI as "using your own
  /// targets" rather than re-deriving from age/weight/activity every time.
  final bool targetsAreManual;
  final NutritionTargets targets;

  final DietaryPreferences dietaryPreferences;

  /// Safety flags (see NutritionCalculationService) — any of these true
  /// means the app must not auto-calculate a loss/gain target and should
  /// steer the user to manual entry + professional guidance instead.
  final bool isUnder18;
  final bool isPregnantOrBreastfeeding;
  final bool hasMedicallyPrescribedDiet;

  /// Share of daily targets per meal slot (breakfast/lunch/dinner/snacks,
  /// summing to 1.0) — defaults to NutritionConstants.defaultMealSlotShare
  /// when the user hasn't customized it.
  final Map<String, double> mealSlotShare;

  final DateTime lastUpdated;

  const NutritionProfile({
    required this.age,
    required this.heightCm,
    required this.currentWeightKg,
    this.targetWeightKg,
    required this.sex,
    required this.activityLevel,
    required this.goal,
    required this.targetsAreManual,
    required this.targets,
    this.dietaryPreferences = const DietaryPreferences(),
    this.isUnder18 = false,
    this.isPregnantOrBreastfeeding = false,
    this.hasMedicallyPrescribedDiet = false,
    required this.mealSlotShare,
    required this.lastUpdated,
  });

  factory NutritionProfile.fromJson(Map<String, dynamic> json) => NutritionProfile(
        age: (json['age'] as num).toInt(),
        heightCm: (json['height_cm'] as num).toDouble(),
        currentWeightKg: (json['current_weight_kg'] as num).toDouble(),
        targetWeightKg: (json['target_weight_kg'] as num?)?.toDouble(),
        sex: biologicalSexFromId(json['sex'] as String),
        activityLevel: activityLevelFromId(json['activity_level'] as String),
        goal: nutritionGoalFromId(json['goal'] as String),
        targetsAreManual: json['targets_are_manual'] as bool? ?? false,
        targets: NutritionTargets.fromJson(Map<String, dynamic>.from(json['targets'] as Map)),
        dietaryPreferences: DietaryPreferences.fromJson(
          json['dietary_preferences'] != null
              ? Map<String, dynamic>.from(json['dietary_preferences'] as Map)
              : null,
        ),
        isUnder18: json['is_under_18'] as bool? ?? false,
        isPregnantOrBreastfeeding: json['is_pregnant_or_breastfeeding'] as bool? ?? false,
        hasMedicallyPrescribedDiet: json['has_medically_prescribed_diet'] as bool? ?? false,
        mealSlotShare: (json['meal_slot_share'] as Map<String, dynamic>? ?? const {})
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
        lastUpdated: DateTime.tryParse(json['last_updated'] as String? ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'age': age,
        'height_cm': heightCm,
        'current_weight_kg': currentWeightKg,
        'target_weight_kg': targetWeightKg,
        'sex': sex.name,
        'activity_level': activityLevel.name,
        'goal': goal.name,
        'targets_are_manual': targetsAreManual,
        'targets': targets.toJson(),
        'dietary_preferences': dietaryPreferences.toJson(),
        'is_under_18': isUnder18,
        'is_pregnant_or_breastfeeding': isPregnantOrBreastfeeding,
        'has_medically_prescribed_diet': hasMedicallyPrescribedDiet,
        'meal_slot_share': mealSlotShare,
        'last_updated': lastUpdated.toIso8601String(),
      };

  static NutritionProfile? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data();
    if (data == null) return null;
    return NutritionProfile.fromJson(data);
  }

  static Map<String, dynamic> toFirestore(NutritionProfile? profile, SetOptions? options) =>
      profile?.toJson() ?? {};
}
