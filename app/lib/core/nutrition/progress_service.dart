import '../../data/models/enums.dart';
import '../../data/models/nutrition_profile.dart';
import 'nutrition_calculation_service.dart';

/// Threshold below which a new weight reading is treated as noise (normal
/// day-to-day fluctuation) rather than a real change in what the user's
/// body actually needs — see spec: "Weight change >= 1 kg".
const double meaningfulWeightChangeKg = 1.0;

/// Threshold below which a recalculated calorie target is treated as
/// close enough to the old one not to bother the user with a plan update —
/// see spec: "Calculated calorie target changes >= 5%".
const double meaningfulCalorieChangeFraction = 0.05;

/// Whether logging a new weight is a big enough deal to recalculate targets
/// and regenerate the plan, vs. just quietly recording it. Either condition
/// alone is enough — a big weight swing with barely-changed calories (e.g.
/// right at a goal-adjustment boundary) still matters just as much as a
/// small weight change that happens to cross a calorie-target threshold.
bool shouldRecalculateAfterProgress({
  required double previousWeightKg,
  required double updatedWeightKg,
  required double previousCalorieTarget,
  required double updatedCalorieTarget,
}) {
  final weightChanged = (updatedWeightKg - previousWeightKg).abs() >= meaningfulWeightChangeKg;
  final calorieChanged = previousCalorieTarget > 0 &&
      (updatedCalorieTarget - previousCalorieTarget).abs() / previousCalorieTarget >= meaningfulCalorieChangeFraction;
  return weightChanged || calorieChanged;
}

/// Either "you have arrived" or a rough remaining distance — the two
/// things a goal weight can honestly tell someone.
class GoalWeightPace {
  final bool reached;

  /// Null exactly when [reached] is true.
  final int? daysRemaining;

  const GoalWeightPace({required this.reached, this.daysRemaining});
}

/// What the goal weight implies right now, or null when it implies nothing
/// that can be stated honestly.
///
/// Returns null on manual targets and whenever
/// [shouldBlockAutomaticGoalCalculation] applies: in both cases the app is
/// not driving calories from the goal at all, so it has no pace to quote
/// and would be inventing one.
GoalWeightPace? goalWeightPace(NutritionProfile profile, double currentWeightKg) {
  if (profile.targetWeightKg == null) return null;

  final blockAuto = shouldBlockAutomaticGoalCalculation(
    isUnder18: profile.isUnder18,
    isPregnantOrBreastfeeding: profile.isPregnantOrBreastfeeding,
    hasMedicallyPrescribedDiet: profile.hasMedicallyPrescribedDiet,
  );
  if (profile.targetsAreManual || blockAuto) return null;

  final calculation = calculateCalorieTarget(
    sex: profile.sex,
    weightKg: currentWeightKg,
    heightCm: profile.heightCm,
    age: profile.age,
    activityLevel: profile.activityLevel,
    goal: profile.goal,
    targetWeightKg: profile.targetWeightKg,
  );

  if (calculation.goalReached) return const GoalWeightPace(reached: true);

  final days = estimateDaysToGoalWeight(
    calculation: calculation,
    goal: profile.goal,
    weightKg: currentWeightKg,
    targetWeightKg: profile.targetWeightKg,
  );
  if (days == null) return null;

  return GoalWeightPace(reached: false, daysRemaining: days);
}

/// Applies a newly-logged weight to [profile]: always updates
/// `currentWeightKg`, and — unless the user is on manual targets or one of
/// the safety flags blocks automatic calculation (see
/// [shouldBlockAutomaticGoalCalculation]) — recalculates calorie/macro
/// targets from it, the exact same formula the profile screen itself uses.
/// Manual sodium/sugar/sat-fat limits are always preserved: those are
/// independent user choices, not derived from weight.
NutritionProfile applyNewWeightToProfile(NutritionProfile profile, double newWeightKg) {
  final blockAuto = shouldBlockAutomaticGoalCalculation(
    isUnder18: profile.isUnder18,
    isPregnantOrBreastfeeding: profile.isPregnantOrBreastfeeding,
    hasMedicallyPrescribedDiet: profile.hasMedicallyPrescribedDiet,
  );

  if (profile.targetsAreManual || blockAuto) {
    return _copyWith(profile, currentWeightKg: newWeightKg);
  }

  final result = calculateCalorieTarget(
    sex: profile.sex,
    weightKg: newWeightKg,
    heightCm: profile.heightCm,
    age: profile.age,
    activityLevel: profile.activityLevel,
    goal: profile.goal,
    // The weight just logged is what decides whether the goal is met, so
    // this is the path that actually retires the deficit when someone
    // arrives.
    targetWeightKg: profile.targetWeightKg,
  );
  final macros = suggestMacroTargets(result.recommendedCalories);
  final newTargets = NutritionTargets(
    calories: macros.calories,
    proteinGrams: macros.proteinGrams,
    carbsGrams: macros.carbsGrams,
    fatGrams: macros.fatGrams,
    fiberGrams: macros.fiberGrams,
    sodiumLimitMg: profile.targets.sodiumLimitMg,
    sugarLimitG: profile.targets.sugarLimitG,
    satFatLimitG: profile.targets.satFatLimitG,
  );

  return _copyWith(profile, currentWeightKg: newWeightKg, targets: newTargets);
}

NutritionProfile _copyWith(NutritionProfile profile, {double? currentWeightKg, NutritionTargets? targets}) =>
    NutritionProfile(
      age: profile.age,
      heightCm: profile.heightCm,
      currentWeightKg: currentWeightKg ?? profile.currentWeightKg,
      targetWeightKg: profile.targetWeightKg,
      sex: profile.sex,
      activityLevel: profile.activityLevel,
      goal: profile.goal,
      targetsAreManual: profile.targetsAreManual,
      targets: targets ?? profile.targets,
      dietaryPreferences: profile.dietaryPreferences,
      isUnder18: profile.isUnder18,
      isPregnantOrBreastfeeding: profile.isPregnantOrBreastfeeding,
      hasMedicallyPrescribedDiet: profile.hasMedicallyPrescribedDiet,
      mealSlotShare: profile.mealSlotShare,
      lastUpdated: DateTime.now(),
    );

/// Whether a positive milestone toward the user's goal just happened —
/// used to decide whether to show [CelebrationModal]. Framed entirely
/// around "did they move toward their goal", never "did they move the
/// wrong way" — moving away from the goal (or a maintain-goal user
/// drifting) is simply not a celebration moment, not a failure to call out.
bool isPositiveProgressMilestone({
  required NutritionGoal goal,
  required double previousWeightKg,
  required double updatedWeightKg,
}) {
  final delta = updatedWeightKg - previousWeightKg;
  return switch (goal) {
    NutritionGoal.loseGradually => delta <= -0.5,
    NutritionGoal.gainGradually => delta >= 0.5,
    NutritionGoal.maintain => delta.abs() <= 0.5,
    NutritionGoal.custom => false,
  };
}
