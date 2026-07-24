import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/nutrition_calculation_service.dart';
import 'package:molokheya/core/nutrition/nutrition_constants.dart';
import 'package:molokheya/data/models/enums.dart';

void main() {
  group('calculateRestingMetabolicRate', () {
    test('male formula: 10*kg + 6.25*cm - 5*age + 5', () {
      final rmr = calculateRestingMetabolicRate(
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
      );
      expect(rmr, 10 * 80 + 6.25 * 180 - 5 * 30 + 5);
    });

    test('female formula: 10*kg + 6.25*cm - 5*age - 161', () {
      final rmr = calculateRestingMetabolicRate(
        sex: BiologicalSex.female,
        weightKg: 65,
        heightCm: 165,
        age: 30,
      );
      expect(rmr, 10 * 65 + 6.25 * 165 - 5 * 30 - 161);
    });

    test('same body stats, only the sex constant differs by 166', () {
      final male = calculateRestingMetabolicRate(sex: BiologicalSex.male, weightKg: 70, heightCm: 170, age: 25);
      final female = calculateRestingMetabolicRate(sex: BiologicalSex.female, weightKg: 70, heightCm: 170, age: 25);
      expect(male - female, 166);
    });
  });

  group('calculateCalorieTarget — activity levels', () {
    for (final level in ActivityLevel.values) {
      test('applies the configured factor for $level', () {
        final result = calculateCalorieTarget(
          sex: BiologicalSex.male,
          weightKg: 80,
          heightCm: 180,
          age: 30,
          activityLevel: level,
          goal: NutritionGoal.maintain,
        );
        final expectedTdee = result.restingCalories * NutritionConstants.activityFactors[level]!;
        expect(result.activityAdjustedCalories, closeTo(expectedTdee, 0.001));
      });
    }
  });

  group('calculateCalorieTarget — goals', () {
    late double tdee;
    setUp(() {
      final maintain = calculateCalorieTarget(
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.maintain,
      );
      tdee = maintain.activityAdjustedCalories;
    });

    test('maintain applies no adjustment', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.maintain,
      );
      expect(result.goalAdjustmentKcal, 0);
      expect(result.rawCalculatedCalories, closeTo(tdee, 0.001));
    });

    test('loseGradually applies the configured negative adjustment', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.loseGradually,
      );
      expect(result.goalAdjustmentKcal, NutritionConstants.loseGraduallyAdjustmentKcal);
      expect(result.rawCalculatedCalories, closeTo(tdee + NutritionConstants.loseGraduallyAdjustmentKcal, 0.001));
    });

    test('gainGradually applies the configured positive adjustment', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.gainGradually,
      );
      expect(result.goalAdjustmentKcal, NutritionConstants.gainGraduallyAdjustmentKcal);
      expect(result.rawCalculatedCalories, closeTo(tdee + NutritionConstants.gainGraduallyAdjustmentKcal, 0.001));
    });

    test('custom applies no adjustment (same as maintain)', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.custom,
      );
      expect(result.goalAdjustmentKcal, 0);
    });
  });

  group('calculateCalorieTarget — safety floor', () {
    test('clamps to the female floor when a large deficit would go below it', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.female,
        weightKg: 45,
        heightCm: 150,
        age: 60,
        activityLevel: ActivityLevel.sedentary,
        goal: NutritionGoal.loseGradually,
      );
      expect(result.rawCalculatedCalories, lessThan(NutritionConstants.minimumSafeCaloriesFemale));
      expect(result.belowSafetyFloor, isTrue);
      expect(result.recommendedCalories, NutritionConstants.minimumSafeCaloriesFemale);
      expect(result.safetyFloorApplied, NutritionConstants.minimumSafeCaloriesFemale);
    });

    test('clamps to the male floor, not the female one, for a male profile', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.male,
        weightKg: 50,
        heightCm: 160,
        age: 60,
        activityLevel: ActivityLevel.sedentary,
        goal: NutritionGoal.loseGradually,
      );
      if (result.belowSafetyFloor) {
        expect(result.safetyFloorApplied, NutritionConstants.minimumSafeCaloriesMale);
        expect(result.recommendedCalories, NutritionConstants.minimumSafeCaloriesMale);
      }
    });

    test('does not clamp a normal maintenance calorie target', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.male,
        weightKg: 80,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.maintain,
      );
      expect(result.belowSafetyFloor, isFalse);
      expect(result.recommendedCalories, closeTo(result.rawCalculatedCalories, 0.001));
    });
  });

  group('shouldBlockAutomaticGoalCalculation', () {
    test('true when under 18', () {
      expect(
        shouldBlockAutomaticGoalCalculation(
            isUnder18: true, isPregnantOrBreastfeeding: false, hasMedicallyPrescribedDiet: false),
        isTrue,
      );
    });

    test('true when pregnant or breastfeeding', () {
      expect(
        shouldBlockAutomaticGoalCalculation(
            isUnder18: false, isPregnantOrBreastfeeding: true, hasMedicallyPrescribedDiet: false),
        isTrue,
      );
    });

    test('true when on a medically prescribed diet', () {
      expect(
        shouldBlockAutomaticGoalCalculation(
            isUnder18: false, isPregnantOrBreastfeeding: false, hasMedicallyPrescribedDiet: true),
        isTrue,
      );
    });

    test('false when none of the safety flags are set', () {
      expect(
        shouldBlockAutomaticGoalCalculation(
            isUnder18: false, isPregnantOrBreastfeeding: false, hasMedicallyPrescribedDiet: false),
        isFalse,
      );
    });
  });
}
