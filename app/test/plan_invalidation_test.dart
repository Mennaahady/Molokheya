import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/plan_invalidation.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';

NutritionProfile _profile({
  double currentWeightKg = 80,
  BiologicalSex sex = BiologicalSex.male,
  NutritionGoal goal = NutritionGoal.loseGradually,
  ActivityLevel activityLevel = ActivityLevel.moderatelyActive,
  NutritionTargets? targets,
  Map<String, bool> allergies = const {},
  Map<String, bool> preferences = const {},
  Map<String, bool> religious = const {},
  List<String> excludedIngredientIds = const [],
}) =>
    NutritionProfile(
      age: 30,
      heightCm: 175,
      currentWeightKg: currentWeightKg,
      sex: sex,
      activityLevel: activityLevel,
      goal: goal,
      targetsAreManual: false,
      targets: targets ??
          const NutritionTargets(calories: 2200, proteinGrams: 140, carbsGrams: 220, fatGrams: 70, fiberGrams: 30),
      dietaryPreferences: DietaryPreferences(
        allergiesAndIntolerances: allergies,
        dietaryPreferenceKinds: preferences,
        religiousPreferences: religious,
        excludedIngredientIds: excludedIngredientIds,
      ),
      mealSlotShare: const {},
      lastUpdated: DateTime(2026, 1, 1),
    );

void main() {
  group('getPlanInvalidationReason', () {
    test('no previous profile always invalidates (first-ever generation)', () {
      expect(
        getPlanInvalidationReason(oldProfile: null, newProfile: _profile()),
        isNot(PlanInvalidationReason.none),
      );
    });

    test('an identical profile invalidates nothing', () {
      final profile = _profile();
      expect(getPlanInvalidationReason(oldProfile: profile, newProfile: profile), PlanInvalidationReason.none);
    });

    // Test A / B / C — weight, sex, and goal changes all move the
    // auto-calculated targets, which this function detects by comparing the
    // resulting targets rather than the raw inputs.
    test('a weight change that shifts the auto-calculated targets is a targetsChanged invalidation', () {
      final old = _profile(
        currentWeightKg: 80,
        targets: const NutritionTargets(calories: 2200, proteinGrams: 140, carbsGrams: 220, fatGrams: 70, fiberGrams: 30),
      );
      final updated = _profile(
        currentWeightKg: 65,
        targets: const NutritionTargets(calories: 1950, proteinGrams: 125, carbsGrams: 195, fatGrams: 62, fiberGrams: 27),
      );
      expect(getPlanInvalidationReason(oldProfile: old, newProfile: updated), PlanInvalidationReason.targetsChanged);
    });

    test('a sex change that shifts BMR-derived targets is a targetsChanged invalidation', () {
      final old = _profile(sex: BiologicalSex.male, targets: const NutritionTargets(calories: 2200, proteinGrams: 140, carbsGrams: 220, fatGrams: 70, fiberGrams: 30));
      final updated = _profile(sex: BiologicalSex.female, targets: const NutritionTargets(calories: 1900, proteinGrams: 120, carbsGrams: 190, fatGrams: 60, fiberGrams: 26));
      expect(getPlanInvalidationReason(oldProfile: old, newProfile: updated), PlanInvalidationReason.targetsChanged);
    });

    test('maintain -> lose changes the calorie target', () {
      final old = _profile(goal: NutritionGoal.maintain, targets: const NutritionTargets(calories: 2400, proteinGrams: 150, carbsGrams: 240, fatGrams: 75, fiberGrams: 32));
      final updated = _profile(goal: NutritionGoal.loseGradually, targets: const NutritionTargets(calories: 2000, proteinGrams: 130, carbsGrams: 200, fatGrams: 65, fiberGrams: 28));
      expect(getPlanInvalidationReason(oldProfile: old, newProfile: updated), PlanInvalidationReason.targetsChanged);
    });

    // Test D — Custom/manual mode: a weight change alone must NOT
    // invalidate (the screen never recalculates targets in that mode, so
    // the resulting `targets` genuinely don't change), but adding an
    // allergy on top of the same pinned targets must still invalidate.
    test('Custom mode: weight change alone with unchanged manual targets does not invalidate', () {
      const pinnedTargets = NutritionTargets(calories: 1600, proteinGrams: 110, carbsGrams: 170, fatGrams: 50, fiberGrams: 25);
      final old = _profile(currentWeightKg: 80, targets: pinnedTargets);
      final updated = _profile(currentWeightKg: 65, targets: pinnedTargets); // targets untouched, as Custom mode does
      expect(getPlanInvalidationReason(oldProfile: old, newProfile: updated), PlanInvalidationReason.none);
    });

    test('Custom mode: adding an allergy on top of unchanged manual targets still invalidates', () {
      const pinnedTargets = NutritionTargets(calories: 1600, proteinGrams: 110, carbsGrams: 170, fatGrams: 50, fiberGrams: 25);
      final old = _profile(targets: pinnedTargets);
      final updated = _profile(targets: pinnedTargets, allergies: {AllergyOrIntolerance.peanutAllergy.name: true});
      expect(
        getPlanInvalidationReason(oldProfile: old, newProfile: updated),
        PlanInvalidationReason.eligibilityChanged,
      );
    });

    // Test E — allergy change with everything else constant.
    test('an allergy change alone is an eligibilityChanged invalidation', () {
      final old = _profile();
      final updated = _profile(allergies: {AllergyOrIntolerance.shellfishAllergy.name: true});
      expect(getPlanInvalidationReason(oldProfile: old, newProfile: updated), PlanInvalidationReason.eligibilityChanged);
    });

    // Test F — religious restriction change.
    test('a religious restriction change alone is an eligibilityChanged invalidation', () {
      final old = _profile();
      final updated = _profile(religious: {ReligiousOrIngredientPreference.noPork.name: true});
      expect(getPlanInvalidationReason(oldProfile: old, newProfile: updated), PlanInvalidationReason.eligibilityChanged);
    });

    test('an excluded-ingredient change alone is an eligibilityChanged invalidation', () {
      final old = _profile();
      final updated = _profile(excludedIngredientIds: ['shrimp']);
      expect(getPlanInvalidationReason(oldProfile: old, newProfile: updated), PlanInvalidationReason.eligibilityChanged);
    });

    // Test G — manual calorie/macro edits must always invalidate, Custom
    // mode or not, since the resulting targets literally differ.
    test('a direct manual calorie/macro edit is a targetsChanged invalidation', () {
      final old = _profile(targets: const NutritionTargets(calories: 2000, proteinGrams: 140, carbsGrams: 220, fatGrams: 70, fiberGrams: 30));
      final updated = _profile(targets: const NutritionTargets(calories: 1500, proteinGrams: 110, carbsGrams: 160, fatGrams: 55, fiberGrams: 24));
      expect(getPlanInvalidationReason(oldProfile: old, newProfile: updated), PlanInvalidationReason.targetsChanged);
    });
  });

  group('shouldRegeneratePlan', () {
    test('mirrors getPlanInvalidationReason as a boolean', () {
      final profile = _profile();
      expect(shouldRegeneratePlan(oldProfile: profile, newProfile: profile), isFalse);
      expect(
        shouldRegeneratePlan(oldProfile: profile, newProfile: _profile(currentWeightKg: 60, targets: const NutritionTargets(calories: 1700, proteinGrams: 110, carbsGrams: 170, fatGrams: 55, fiberGrams: 24))),
        isTrue,
      );
    });
  });
}
