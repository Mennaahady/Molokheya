import '../../data/models/enums.dart';
import '../../data/models/nutrition_profile.dart';
import 'nutrition_constants.dart';

/// Every number behind a calorie suggestion, kept visible rather than
/// collapsed into one figure — the profile UI's "calculation explanation"
/// reads directly from this. [recommendedCalories] is what's actually
/// suggested (floor-clamped); [rawCalculatedCalories] is the unclamped
/// number, shown so the floor's effect is transparent rather than hidden.
class CalorieCalculationResult {
  final double restingCalories;
  final double activityAdjustedCalories;
  final double goalAdjustmentKcal;
  final double rawCalculatedCalories;
  final double recommendedCalories;
  final bool belowSafetyFloor;
  final double safetyFloorApplied;

  /// True when the user has arrived at their goal weight, which zeroes the
  /// adjustment above. Surfaced so the UI can say why the deficit stopped
  /// rather than leaving the number to change unexplained.
  final bool goalReached;

  const CalorieCalculationResult({
    required this.restingCalories,
    required this.activityAdjustedCalories,
    required this.goalAdjustmentKcal,
    required this.rawCalculatedCalories,
    required this.recommendedCalories,
    required this.belowSafetyFloor,
    required this.safetyFloorApplied,
    this.goalReached = false,
  });
}

/// Resting metabolic rate via the Mifflin–St Jeor equation — the same
/// formula for both sexes except the final constant term.
/// Male:   10*kg + 6.25*cm - 5*age + 5
/// Female: 10*kg + 6.25*cm - 5*age - 161
double calculateRestingMetabolicRate({
  required BiologicalSex sex,
  required double weightKg,
  required double heightCm,
  required int age,
}) {
  final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
  return sex == BiologicalSex.male ? base + 5 : base - 161;
}

/// RMR -> TDEE (via the configured activity factor) -> goal-adjusted
/// estimate -> safety-floor check. Every step here is plain arithmetic on
/// values from [NutritionConstants] — nothing here calls out to any
/// external service. This is an *estimate for general informational
/// purposes*, never presented as a required or prescribed intake — see the
/// disclaimer shown alongside it in the profile UI.
/// [targetWeightKg] is optional because the profile's goal weight is
/// optional. When it is given and already reached, the goal adjustment
/// drops to zero: someone who asked to lose weight and got there must not
/// be kept in a deficit indefinitely, which is exactly what happened while
/// this function ignored the target entirely.
CalorieCalculationResult calculateCalorieTarget({
  required BiologicalSex sex,
  required double weightKg,
  required double heightCm,
  required int age,
  required ActivityLevel activityLevel,
  required NutritionGoal goal,
  double? targetWeightKg,
}) {
  final rmr = calculateRestingMetabolicRate(sex: sex, weightKg: weightKg, heightCm: heightCm, age: age);
  final activityFactor = NutritionConstants.activityFactors[activityLevel]!;
  final tdee = rmr * activityFactor;

  final goalReached = hasReachedGoalWeight(goal: goal, weightKg: weightKg, targetWeightKg: targetWeightKg);

  final goalAdjustment = goalReached
      ? 0.0
      : switch (goal) {
          NutritionGoal.loseGradually => NutritionConstants.loseGraduallyAdjustmentKcal,
          NutritionGoal.gainGradually => NutritionConstants.gainGraduallyAdjustmentKcal,
          NutritionGoal.maintain || NutritionGoal.custom => 0.0,
        };

  final raw = tdee + goalAdjustment;
  final floor = sex == BiologicalSex.male
      ? NutritionConstants.minimumSafeCaloriesMale
      : NutritionConstants.minimumSafeCaloriesFemale;
  final belowFloor = raw < floor;

  return CalorieCalculationResult(
    restingCalories: rmr,
    activityAdjustedCalories: tdee,
    goalAdjustmentKcal: goalAdjustment,
    rawCalculatedCalories: raw,
    recommendedCalories: belowFloor ? floor : raw,
    belowSafetyFloor: belowFloor,
    safetyFloorApplied: floor,
    goalReached: goalReached,
  );
}

/// Whether the goal weight has been met.
///
/// A target set on the wrong side of current weight (goal "lose" with a
/// target *above* today's weight, say) also reads as reached. That is
/// contradictory input, and the safe reading of it is to stop adjusting
/// rather than to push someone further in a direction they did not ask for.
///
/// Maintain and custom have no target to reach, so they are never "done".
bool hasReachedGoalWeight({
  required NutritionGoal goal,
  required double weightKg,
  required double? targetWeightKg,
}) {
  if (targetWeightKg == null) return false;
  return switch (goal) {
    NutritionGoal.loseGradually => weightKg <= targetWeightKg,
    NutritionGoal.gainGradually => weightKg >= targetWeightKg,
    NutritionGoal.maintain || NutritionGoal.custom => false,
  };
}

/// Rough days to reach the goal weight, or null when the question does not
/// apply — no target, no directional goal, already arrived, or no deficit
/// left to work with.
///
/// Divides by the adjustment the app is *actually* asking for
/// (recommended minus TDEE), not the nominal -400. The safety floor can
/// swallow part or all of a deficit, and quoting the nominal figure there
/// would promise a pace the app is deliberately not setting.
int? estimateDaysToGoalWeight({
  required CalorieCalculationResult calculation,
  required NutritionGoal goal,
  required double weightKg,
  required double? targetWeightKg,
}) {
  if (targetWeightKg == null) return null;
  if (goal != NutritionGoal.loseGradually && goal != NutritionGoal.gainGradually) return null;
  if (calculation.goalReached) return null;

  final deltaKg = (targetWeightKg - weightKg).abs();
  if (deltaKg < 0.1) return null;

  final dailyKcal = (calculation.recommendedCalories - calculation.activityAdjustedCalories).abs();
  if (dailyKcal < 1) return null;

  final days = (deltaKg * NutritionConstants.kcalPerKgBodyWeight) / dailyKcal;
  if (!days.isFinite || days <= 0) return null;
  return days.ceil();
}

/// A starting macro split from a calorie target, using the default
/// percentages in [NutritionConstants] — always presented as an adjustable
/// suggestion, never saved until the user confirms (or edits) it.
NutritionTargets suggestMacroTargets(double calories) {
  final proteinGrams = (calories * NutritionConstants.defaultProteinCaloriePercent) /
      NutritionConstants.kcalPerGramProtein;
  final fatGrams = (calories * NutritionConstants.defaultFatCaloriePercent) / NutritionConstants.kcalPerGramFat;
  final carbsGrams = (calories * NutritionConstants.defaultCarbCaloriePercent) / NutritionConstants.kcalPerGramCarb;
  final fiberGrams = (calories / 1000) * NutritionConstants.defaultFiberGramsPer1000Kcal;

  return NutritionTargets(
    calories: calories,
    proteinGrams: proteinGrams,
    carbsGrams: carbsGrams,
    fatGrams: fatGrams,
    fiberGrams: fiberGrams,
  );
}

/// True when automatic goal-based calculation must not be offered at all —
/// these situations need individualized professional guidance, not a
/// generic formula. The profile UI must fall back to manual targets only
/// and point the user to a qualified professional when this is true.
bool shouldBlockAutomaticGoalCalculation({
  required bool isUnder18,
  required bool isPregnantOrBreastfeeding,
  required bool hasMedicallyPrescribedDiet,
}) =>
    isUnder18 || isPregnantOrBreastfeeding || hasMedicallyPrescribedDiet;
