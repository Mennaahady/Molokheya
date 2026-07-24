import 'dart:math' as math;

import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/meal_slot.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/models/suitability_result.dart';
import 'nutrition_constants.dart';

/// Deterministic recipe-vs-profile evaluation: the same recipe and profile
/// always produce the same result — no randomness, no AI, nothing hidden.
/// Every scoring weight lives in [NutritionConstants]; every rule below has
/// a comment explaining what it checks and why.
///
/// [remainingTargets] lets a caller (e.g. the planner, mid-week) pass
/// what's left of the day's targets rather than the full daily targets;
/// defaults to the profile's full targets for simple one-off checks (e.g.
/// from search). [mealSlot] scales targets down to a single-meal share via
/// [NutritionConstants.defaultMealSlotShare]; when null, a generic
/// one-third share is used instead.
SuitabilityResult evaluateRecipeSuitability({
  required Meal meal,
  required NutritionProfile profile,
  NutritionTargets? remainingTargets,
  MealSlot? mealSlot,
}) {
  final targets = remainingTargets ?? profile.targets;
  final tags = meal.tags;
  final prefs = profile.dietaryPreferences;
  final violations = <SuitabilityReason>[];

  // ---- 1. Strict allergies/intolerances: any selected-and-strict match
  // that this recipe actually contains excludes it outright. ----
  void checkAllergy(AllergyOrIntolerance allergy, bool mealHasIt) {
    final isStrict = prefs.allergiesAndIntolerances[allergy.name];
    if (isStrict == true && mealHasIt) {
      violations.add(SuitabilityReason(kind: SuitabilityReasonKind.violatesStrictAllergy, detail: allergy.name));
    }
  }

  checkAllergy(AllergyOrIntolerance.lactoseIntolerance, tags.containsLactose);
  checkAllergy(AllergyOrIntolerance.milkAllergy, tags.containsMilk);
  checkAllergy(AllergyOrIntolerance.eggAllergy, tags.containsEgg);
  checkAllergy(AllergyOrIntolerance.glutenAvoidance, tags.containsGluten);
  checkAllergy(AllergyOrIntolerance.wheatAllergy, tags.containsWheat);
  checkAllergy(AllergyOrIntolerance.peanutAllergy, tags.containsPeanuts);
  checkAllergy(AllergyOrIntolerance.treeNutAllergy, tags.containsTreeNuts);
  checkAllergy(AllergyOrIntolerance.sesameAllergy, tags.containsSesame);
  checkAllergy(AllergyOrIntolerance.soyAllergy, tags.containsSoy);
  checkAllergy(AllergyOrIntolerance.fishAllergy, tags.containsFish);
  checkAllergy(AllergyOrIntolerance.shellfishAllergy, tags.containsShellfish);

  // ---- 2. Strict dietary preferences. Only the preferences with a clear
  // yes/no tag (vegetarian/vegan/pescatarian/no-red-meat/no-poultry/no-
  // seafood) can be a hard exclusion this way. low-fat/low-sat-fat/low-
  // sodium/low-sugar/high-protein/high-fiber/lower-carb are threshold-based
  // rather than boolean, so "strict" for those three that have a matching
  // manual limit field (sat fat, sodium, sugar) instead excludes recipes
  // that exceed that specific numeric limit; the rest (no numeric limit
  // field exists for a generic "fat" or "carb" cap) stay scoring-only
  // regardless of their strict flag — documented here rather than silently
  // ignored. ----
  void checkBooleanPref(DietaryPreferenceKind kind, bool violatesIf) {
    final isStrict = prefs.dietaryPreferenceKinds[kind.name];
    if (isStrict == true && violatesIf) {
      violations.add(SuitabilityReason(kind: SuitabilityReasonKind.violatesStrictPreference, detail: kind.name));
    }
  }

  checkBooleanPref(DietaryPreferenceKind.vegetarian, !tags.isVegetarian);
  checkBooleanPref(DietaryPreferenceKind.vegan, !tags.isVegan);
  checkBooleanPref(DietaryPreferenceKind.pescatarian, tags.containsRedMeat || tags.containsPoultry);
  checkBooleanPref(DietaryPreferenceKind.noRedMeat, tags.containsRedMeat);
  checkBooleanPref(DietaryPreferenceKind.noPoultry, tags.containsPoultry);
  checkBooleanPref(DietaryPreferenceKind.noSeafood, tags.containsFish || tags.containsShellfish);

  final nutrition = meal.nutritionPerServing;
  if (nutrition != null) {
    void checkNumericLimitPref(DietaryPreferenceKind kind, double? limit, double actual) {
      final isStrict = prefs.dietaryPreferenceKinds[kind.name];
      if (isStrict == true && limit != null && actual > limit) {
        violations.add(SuitabilityReason(kind: SuitabilityReasonKind.violatesStrictPreference, detail: kind.name));
      }
    }

    checkNumericLimitPref(DietaryPreferenceKind.lowSatFat, profile.targets.satFatLimitG, nutrition.satFatGrams);
    checkNumericLimitPref(DietaryPreferenceKind.lowSodium, profile.targets.sodiumLimitMg, nutrition.sodiumMg);
    checkNumericLimitPref(DietaryPreferenceKind.lowSugar, profile.targets.sugarLimitG, nutrition.sugarGrams);
  }

  // ---- 3. Religious / ingredient preferences ----
  if (prefs.religiousPreferences[ReligiousOrIngredientPreference.halalOnly.name] == true && !tags.isHalal) {
    violations.add(SuitabilityReason(
      kind: SuitabilityReasonKind.violatesStrictPreference,
      detail: ReligiousOrIngredientPreference.halalOnly.name,
    ));
  }
  if (prefs.religiousPreferences[ReligiousOrIngredientPreference.noPork.name] == true && tags.containsPork) {
    violations.add(SuitabilityReason(
      kind: SuitabilityReasonKind.violatesStrictPreference,
      detail: ReligiousOrIngredientPreference.noPork.name,
    ));
  }
  if (prefs.religiousPreferences[ReligiousOrIngredientPreference.syamiFasting.name] == true && !tags.isVegan) {
    violations.add(SuitabilityReason(
      kind: SuitabilityReasonKind.violatesStrictPreference,
      detail: ReligiousOrIngredientPreference.syamiFasting.name,
    ));
  }

  // ---- 4. User-excluded ingredients: always a hard exclude, regardless of
  // any strict/flexible flag — this list only ever means "never show me
  // this". ----
  final mealIngredientIds = meal.ingredients.map((r) => r.ingredientId).toSet();
  for (final excludedId in prefs.excludedIngredientIds) {
    if (mealIngredientIds.contains(excludedId)) {
      violations.add(
        SuitabilityReason(kind: SuitabilityReasonKind.violatesExcludedIngredient, detail: excludedId),
      );
    }
  }

  // ---- 5. Disliked ingredients: also a hard exclude — "I dislike this"
  // means never plan it, the same as "I've excluded this", just a
  // separate list so the UI can explain the two differently. ----
  for (final dislikedId in prefs.dislikedIngredientIds) {
    if (mealIngredientIds.contains(dislikedId)) {
      violations.add(
        SuitabilityReason(kind: SuitabilityReasonKind.violatesDislikedIngredient, detail: dislikedId),
      );
    }
  }

  if (violations.isNotEmpty) {
    return SuitabilityResult(isAllowed: false, violations: violations);
  }

  // ---- Scoring (only reached for compatible recipes) ----
  final mealShare = mealSlot != null
      ? (NutritionConstants.defaultMealSlotShare[mealSlotId(mealSlot)] ?? NutritionConstants.defaultSingleMealShare)
      : NutritionConstants.defaultSingleMealShare;

  final positiveReasons = <SuitabilityReason>[];
  double nutritionFitScore = 0;

  if (nutrition == null) {
    positiveReasons.add(const SuitabilityReason(kind: SuitabilityReasonKind.nutritionDataIncomplete));
  } else {
    // Calorie fit: full weight at an exact match to the per-meal calorie
    // budget, tapering to zero the further away (over OR under) the
    // recipe's calories are, capped at a 100%-off distance.
    final calorieBudget = targets.calories * mealShare;
    if (calorieBudget > 0) {
      final distance = (nutrition.calories - calorieBudget).abs() / calorieBudget;
      final fit = (1 - math.min(1, distance)).clamp(0, 1);
      nutritionFitScore += NutritionConstants.calorieFitWeight * fit;
      if (fit > 0.7) positiveReasons.add(const SuitabilityReason(kind: SuitabilityReasonKind.fitsCalorieTarget));
    }

    // Protein fit: reward meeting or exceeding the per-meal protein share,
    // capped at full weight (no bonus for far exceeding it).
    final proteinBudget = targets.proteinGrams * mealShare;
    if (proteinBudget > 0) {
      final fit = math.min(1, nutrition.proteinGrams / proteinBudget);
      nutritionFitScore += NutritionConstants.proteinFitWeight * fit;
      if (fit >= 1) positiveReasons.add(const SuitabilityReason(kind: SuitabilityReasonKind.highProtein));
    }

    // Fiber: same "meet or exceed the share" reward shape as protein.
    final fiberBudget = targets.fiberGrams * mealShare;
    if (fiberBudget > 0) {
      final fit = math.min(1, nutrition.fiberGrams / fiberBudget);
      nutritionFitScore += NutritionConstants.fiberWeight * fit;
      if (nutrition.fiberGrams >= NutritionConstants.highFiberGramsPerServing) {
        positiveReasons.add(const SuitabilityReason(kind: SuitabilityReasonKind.goodFiber));
      }
    }

    // Fat / sat-fat / sodium / sugar: full weight while under the per-meal
    // share of the relevant limit (fat uses the overall fat target as its
    // "limit" since there's no separate manual fat-limit field), tapering
    // linearly to zero once 100% over that share.
    final fatBudget = targets.fatGrams * mealShare;
    if (fatBudget > 0) {
      final over = math.max(0, nutrition.fatGrams - fatBudget) / fatBudget;
      final fit = (1 - math.min(1, over)).clamp(0, 1);
      nutritionFitScore += NutritionConstants.fatLimitWeight * fit;
      if (nutrition.fatGrams <= fatBudget) {
        positiveReasons.add(const SuitabilityReason(kind: SuitabilityReasonKind.withinFatLimit));
      }
    }

    if (targets.satFatLimitG != null && targets.satFatLimitG! > 0) {
      final limitShare = targets.satFatLimitG! * mealShare;
      final over = math.max(0, nutrition.satFatGrams - limitShare) / limitShare;
      final fit = (1 - math.min(1, over)).clamp(0, 1);
      nutritionFitScore += NutritionConstants.satFatLimitWeight * fit;
      if (nutrition.satFatGrams <= limitShare) {
        positiveReasons.add(const SuitabilityReason(kind: SuitabilityReasonKind.withinSatFatLimit));
      }
    }

    if (targets.sodiumLimitMg != null && targets.sodiumLimitMg! > 0) {
      final limitShare = targets.sodiumLimitMg! * mealShare;
      final over = math.max(0, nutrition.sodiumMg - limitShare) / limitShare;
      final fit = (1 - math.min(1, over)).clamp(0, 1);
      nutritionFitScore += NutritionConstants.sodiumLimitWeight * fit;
      if (nutrition.sodiumMg <= limitShare) {
        positiveReasons.add(const SuitabilityReason(kind: SuitabilityReasonKind.withinSodiumLimit));
      }
    }

    if (targets.sugarLimitG != null && targets.sugarLimitG! > 0) {
      final limitShare = targets.sugarLimitG! * mealShare;
      final over = math.max(0, nutrition.sugarGrams - limitShare) / limitShare;
      final fit = (1 - math.min(1, over)).clamp(0, 1);
      nutritionFitScore += NutritionConstants.sugarLimitWeight * fit;
      if (nutrition.sugarGrams <= limitShare) {
        positiveReasons.add(const SuitabilityReason(kind: SuitabilityReasonKind.withinSugarLimit));
      }
    }
  }

  // ---- Flexible (non-strict) preference matches: additive, don't affect
  // whether the recipe is shown, only its rank. ----
  final matched = <SuitabilityReason>[];
  void checkFlexibleMatch(DietaryPreferenceKind kind, bool matches) {
    final isSelected = prefs.dietaryPreferenceKinds.containsKey(kind.name);
    final isStrict = prefs.dietaryPreferenceKinds[kind.name] ?? false;
    if (isSelected && !isStrict && matches) {
      matched.add(SuitabilityReason(kind: SuitabilityReasonKind.matchesFlexiblePreference, detail: kind.name));
    }
  }

  checkFlexibleMatch(DietaryPreferenceKind.vegetarian, tags.isVegetarian);
  checkFlexibleMatch(DietaryPreferenceKind.vegan, tags.isVegan);
  checkFlexibleMatch(DietaryPreferenceKind.pescatarian, !tags.containsRedMeat && !tags.containsPoultry);
  checkFlexibleMatch(DietaryPreferenceKind.noRedMeat, !tags.containsRedMeat);
  checkFlexibleMatch(DietaryPreferenceKind.noPoultry, !tags.containsPoultry);
  checkFlexibleMatch(DietaryPreferenceKind.noSeafood, !tags.containsFish && !tags.containsShellfish);
  if (nutrition != null) {
    final proteinCalShare = nutrition.calories > 0
        ? (nutrition.proteinGrams * NutritionConstants.kcalPerGramProtein) / nutrition.calories
        : 0.0;
    final carbCalShare = nutrition.calories > 0
        ? (nutrition.carbsGrams * NutritionConstants.kcalPerGramCarb) / nutrition.calories
        : 0.0;
    final fatCalShare =
        nutrition.calories > 0 ? (nutrition.fatGrams * NutritionConstants.kcalPerGramFat) / nutrition.calories : 0.0;

    checkFlexibleMatch(
      DietaryPreferenceKind.highProtein,
      proteinCalShare >= NutritionConstants.highProteinCalorieSharePercent,
    );
    checkFlexibleMatch(
      DietaryPreferenceKind.highFiber,
      nutrition.fiberGrams >= NutritionConstants.highFiberGramsPerServing,
    );
    checkFlexibleMatch(
      DietaryPreferenceKind.lowerCarb,
      carbCalShare <= NutritionConstants.lowerCarbCalorieSharePercent,
    );
    checkFlexibleMatch(DietaryPreferenceKind.lowFat, fatCalShare <= NutritionConstants.lowFatCalorieSharePercent);
    checkFlexibleMatch(
      DietaryPreferenceKind.lowSatFat,
      nutrition.satFatGrams <= NutritionConstants.lowSatFatGramsPerServing,
    );
    checkFlexibleMatch(
      DietaryPreferenceKind.lowSodium,
      nutrition.sodiumMg <= NutritionConstants.lowSodiumMgPerServing,
    );
    checkFlexibleMatch(
      DietaryPreferenceKind.lowSugar,
      nutrition.sugarGrams <= NutritionConstants.lowSugarGramsPerServing,
    );
  }

  final suitabilityScore = (nutritionFitScore +
          matched.length * NutritionConstants.perMatchedFlexiblePreferenceWeight)
      .clamp(NutritionConstants.minScore, NutritionConstants.maxScore);

  num? suggestedServings;
  if (nutrition != null && nutrition.calories > 0) {
    final rawServings = (targets.calories * mealShare) / nutrition.calories;
    final stepped = (rawServings / NutritionConstants.suggestedServingStep).round() *
        NutritionConstants.suggestedServingStep;
    suggestedServings = stepped.clamp(
      NutritionConstants.suggestedServingMin,
      NutritionConstants.suggestedServingMax,
    );
  }

  return SuitabilityResult(
    isAllowed: true,
    matchedFlexiblePreferences: matched,
    suitabilityScore: suitabilityScore.toDouble(),
    nutritionFitScore: nutritionFitScore.clamp(NutritionConstants.minScore, NutritionConstants.maxScore).toDouble(),
    positiveReasons: positiveReasons,
    suggestedServings: suggestedServings,
  );
}
