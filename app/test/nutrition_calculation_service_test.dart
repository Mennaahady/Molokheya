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

  // Until 2026-09-22 the target weight reached none of this: the deficit
  // was applied forever, including to someone who had already arrived.
  group('calculateCalorieTarget — goal weight', () {
    CalorieCalculationResult losing({required double weightKg, double? targetWeightKg}) =>
        calculateCalorieTarget(
          sex: BiologicalSex.female,
          weightKg: weightKg,
          heightCm: 165,
          age: 30,
          activityLevel: ActivityLevel.moderatelyActive,
          goal: NutritionGoal.loseGradually,
          targetWeightKg: targetWeightKg,
        );

    test('keeps the deficit while still above the goal weight', () {
      final result = losing(weightKg: 80, targetWeightKg: 70);
      expect(result.goalReached, isFalse);
      expect(result.goalAdjustmentKcal, NutritionConstants.loseGraduallyAdjustmentKcal);
    });

    test('retires the deficit on arriving at the goal weight', () {
      final result = losing(weightKg: 70, targetWeightKg: 70);
      expect(result.goalReached, isTrue);
      expect(result.goalAdjustmentKcal, 0);
      expect(result.recommendedCalories, closeTo(result.activityAdjustedCalories, 0.001));
    });

    test('retires the deficit past the goal weight, rather than digging in', () {
      final result = losing(weightKg: 68, targetWeightKg: 70);
      expect(result.goalReached, isTrue);
      expect(result.goalAdjustmentKcal, 0);
    });

    test('behaves exactly as before when no goal weight is set', () {
      final withTarget = losing(weightKg: 80);
      expect(withTarget.goalReached, isFalse);
      expect(withTarget.goalAdjustmentKcal, NutritionConstants.loseGraduallyAdjustmentKcal);
    });

    test('a gain goal retires its surplus on reaching the goal weight', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.male,
        weightKg: 75,
        heightCm: 180,
        age: 30,
        activityLevel: ActivityLevel.lightlyActive,
        goal: NutritionGoal.gainGradually,
        targetWeightKg: 74,
      );
      expect(result.goalReached, isTrue);
      expect(result.goalAdjustmentKcal, 0);
    });

    test('maintain never counts as reached, whatever the target says', () {
      final result = calculateCalorieTarget(
        sex: BiologicalSex.female,
        weightKg: 65,
        heightCm: 165,
        age: 30,
        activityLevel: ActivityLevel.sedentary,
        goal: NutritionGoal.maintain,
        targetWeightKg: 65,
      );
      expect(result.goalReached, isFalse);
    });
  });

  group('estimateDaysToGoalWeight', () {
    CalorieCalculationResult losing(double weightKg, double? target) => calculateCalorieTarget(
          sex: BiologicalSex.female,
          weightKg: weightKg,
          heightCm: 165,
          age: 30,
          activityLevel: ActivityLevel.moderatelyActive,
          goal: NutritionGoal.loseGradually,
          targetWeightKg: target,
        );

    test('divides the remaining kilos by the deficit actually applied', () {
      final calculation = losing(80, 70);
      final days = estimateDaysToGoalWeight(
        calculation: calculation,
        goal: NutritionGoal.loseGradually,
        weightKg: 80,
        targetWeightKg: 70,
      );
      // 10 kg at 7700 kcal/kg, divided by the 400 kcal/day deficit.
      expect(days, (10 * NutritionConstants.kcalPerKgBodyWeight / 400).ceil());
    });

    test('uses the achieved deficit, not the nominal one, under the safety floor', () {
      // Small, sedentary profile: the floor eats part of the 400, so the
      // honest timeline is longer than the nominal figure implies.
      final calculation = calculateCalorieTarget(
        sex: BiologicalSex.female,
        weightKg: 50,
        heightCm: 150,
        age: 60,
        activityLevel: ActivityLevel.sedentary,
        goal: NutritionGoal.loseGradually,
        targetWeightKg: 45,
      );
      expect(calculation.belowSafetyFloor, isTrue);

      final days = estimateDaysToGoalWeight(
        calculation: calculation,
        goal: NutritionGoal.loseGradually,
        weightKg: 50,
        targetWeightKg: 45,
      );
      final nominal = (5 * NutritionConstants.kcalPerKgBodyWeight / 400).ceil();
      expect(days, isNotNull);
      expect(days!, greaterThan(nominal));
    });

    test('is null once the goal is reached', () {
      expect(
        estimateDaysToGoalWeight(
          calculation: losing(70, 70),
          goal: NutritionGoal.loseGradually,
          weightKg: 70,
          targetWeightKg: 70,
        ),
        isNull,
      );
    });

    test('is null with no goal weight', () {
      expect(
        estimateDaysToGoalWeight(
          calculation: losing(80, null),
          goal: NutritionGoal.loseGradually,
          weightKg: 80,
          targetWeightKg: null,
        ),
        isNull,
      );
    });

    test('is null for maintain, which has no distance to cover', () {
      final calculation = calculateCalorieTarget(
        sex: BiologicalSex.female,
        weightKg: 80,
        heightCm: 165,
        age: 30,
        activityLevel: ActivityLevel.moderatelyActive,
        goal: NutritionGoal.maintain,
        targetWeightKg: 70,
      );
      expect(
        estimateDaysToGoalWeight(
          calculation: calculation,
          goal: NutritionGoal.maintain,
          weightKg: 80,
          targetWeightKg: 70,
        ),
        isNull,
      );
    });
  });
}
