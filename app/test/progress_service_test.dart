import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/progress_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';

NutritionProfile _profile({
  double currentWeightKg = 80,
  NutritionGoal goal = NutritionGoal.loseGradually,
  bool targetsAreManual = false,
  bool isUnder18 = false,
  bool isPregnantOrBreastfeeding = false,
  bool hasMedicallyPrescribedDiet = false,
}) =>
    NutritionProfile(
      age: 30,
      heightCm: 175,
      currentWeightKg: currentWeightKg,
      sex: BiologicalSex.male,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: goal,
      targetsAreManual: targetsAreManual,
      targets: const NutritionTargets(calories: 2200, proteinGrams: 140, carbsGrams: 220, fatGrams: 70, fiberGrams: 30),
      isUnder18: isUnder18,
      isPregnantOrBreastfeeding: isPregnantOrBreastfeeding,
      hasMedicallyPrescribedDiet: hasMedicallyPrescribedDiet,
      mealSlotShare: const {},
      lastUpdated: DateTime(2026, 1, 1),
    );

void main() {
  group('shouldRecalculateAfterProgress', () {
    test('a weight change of at least 1kg is meaningful even with unchanged calories', () {
      expect(
        shouldRecalculateAfterProgress(
          previousWeightKg: 80,
          updatedWeightKg: 79,
          previousCalorieTarget: 2200,
          updatedCalorieTarget: 2200,
        ),
        isTrue,
      );
    });

    test('a sub-1kg fluctuation with a stable calorie target is not meaningful', () {
      expect(
        shouldRecalculateAfterProgress(
          previousWeightKg: 80,
          updatedWeightKg: 79.6,
          previousCalorieTarget: 2200,
          updatedCalorieTarget: 2195,
        ),
        isFalse,
      );
    });

    test('a calorie target change of at least 5% is meaningful even with a small weight change', () {
      expect(
        shouldRecalculateAfterProgress(
          previousWeightKg: 80,
          updatedWeightKg: 79.8,
          previousCalorieTarget: 2000,
          updatedCalorieTarget: 2110, // +5.5%
        ),
        isTrue,
      );
    });
  });

  group('applyNewWeightToProfile', () {
    test('recalculates targets from the new weight when targets are automatic', () {
      final profile = _profile();
      final updated = applyNewWeightToProfile(profile, 75);

      expect(updated.currentWeightKg, 75);
      expect(updated.targets.calories, isNot(profile.targets.calories));
    });

    test('only updates current weight, never targets, when the user is on manual targets', () {
      final profile = _profile(targetsAreManual: true);
      final updated = applyNewWeightToProfile(profile, 75);

      expect(updated.currentWeightKg, 75);
      expect(updated.targets.calories, profile.targets.calories);
    });

    test('respects the safety-block flags the same way manual mode does', () {
      final profile = _profile(isPregnantOrBreastfeeding: true);
      final updated = applyNewWeightToProfile(profile, 75);

      expect(updated.currentWeightKg, 75);
      expect(updated.targets.calories, profile.targets.calories);
    });

    test('preserves manual sodium/sugar/sat-fat limits through an automatic recalculation', () {
      final profile = NutritionProfile(
        age: 30,
        heightCm: 175,
        currentWeightKg: 80,
        sex: BiologicalSex.male,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.maintain,
        targetsAreManual: false,
        targets: const NutritionTargets(
          calories: 2200,
          proteinGrams: 140,
          carbsGrams: 220,
          fatGrams: 70,
          fiberGrams: 30,
          sodiumLimitMg: 1800,
        ),
        mealSlotShare: const {},
        lastUpdated: DateTime(2026, 1, 1),
      );

      final updated = applyNewWeightToProfile(profile, 78);

      expect(updated.targets.sodiumLimitMg, 1800);
    });
  });

  group('isPositiveProgressMilestone', () {
    test('a weight-loss goal celebrates a weight decrease', () {
      expect(
        isPositiveProgressMilestone(goal: NutritionGoal.loseGradually, previousWeightKg: 80, updatedWeightKg: 78.5),
        isTrue,
      );
    });

    test('a weight-loss goal does not celebrate a weight increase', () {
      expect(
        isPositiveProgressMilestone(goal: NutritionGoal.loseGradually, previousWeightKg: 80, updatedWeightKg: 81),
        isFalse,
      );
    });

    test('a weight-gain goal celebrates a weight increase', () {
      expect(
        isPositiveProgressMilestone(goal: NutritionGoal.gainGradually, previousWeightKg: 70, updatedWeightKg: 71),
        isTrue,
      );
    });

    test('a maintain goal celebrates staying within a tight range', () {
      expect(
        isPositiveProgressMilestone(goal: NutritionGoal.maintain, previousWeightKg: 70, updatedWeightKg: 70.2),
        isTrue,
      );
    });

    test('a maintain goal does not celebrate a large swing either direction', () {
      expect(
        isPositiveProgressMilestone(goal: NutritionGoal.maintain, previousWeightKg: 70, updatedWeightKg: 72),
        isFalse,
      );
    });

    test('a custom goal never triggers a celebration (no defined direction)', () {
      expect(
        isPositiveProgressMilestone(goal: NutritionGoal.custom, previousWeightKg: 70, updatedWeightKg: 65),
        isFalse,
      );
    });
  });
}
