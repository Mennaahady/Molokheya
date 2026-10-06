import '../../data/models/enums.dart';

/// Central, documented configuration for every tunable number the nutrition
/// feature uses — activity multipliers, calorie adjustments, safety floors,
/// and suitability-scoring weights — kept in one file so they can be
/// reviewed or retuned without hunting through calculation code. Nothing in
/// this file is personalized to any one user; it's the same for everyone.
class NutritionConstants {
  NutritionConstants._();

  // ---- Activity level -> TDEE multiplier ----
  // Standard physical-activity-level (PAL) multipliers, the same tiers used
  // by most public resting-metabolic-rate calculators. TDEE = RMR * factor.
  static const Map<ActivityLevel, double> activityFactors = {
    ActivityLevel.sedentary: 1.2, // little or no exercise, desk job
    ActivityLevel.lightlyActive: 1.375, // light exercise 1-3 days/week
    ActivityLevel.moderatelyActive: 1.55, // moderate exercise 3-5 days/week
    ActivityLevel.veryActive: 1.725, // hard exercise 6-7 days/week
    ActivityLevel.extremelyActive: 1.9, // very hard training or physical job, ~2x/day
  };

  // ---- Goal calorie adjustment, in kcal/day relative to TDEE ----
  // Deliberately conservative flat adjustments (not percentages, so they
  // stay predictable at any TDEE level) — roughly a gentle, gradual pace
  // rather than an aggressive deficit/surplus. Never promised as an exact
  // weight-change rate to the user; see NutritionCalculationService.
  static const double loseGraduallyAdjustmentKcal = -400;
  static const double gainGraduallyAdjustmentKcal = 300;

  // Energy stored in a kilogram of body tissue, for turning a daily
  // adjustment into a rough time-to-goal. The classic figure (7700 kcal/kg,
  // i.e. 3500 per pound) treats the change as pure fat and ignores the way
  // expenditure falls as the body gets lighter, so a real timeline runs
  // longer than this at the far end. Good enough for "roughly how long",
  // which is all it is ever used for — never presented as a promise.
  static const double kcalPerKgBodyWeight = 7700;

  // ---- Nutrition profile input bounds ----
  // Physiologically plausible ranges for the profile form — rejects clearly
  // impossible entries (negative age, 0kg weight, a 999cm height) before
  // they ever reach the BMR formula, which has no such guard of its own and
  // will otherwise happily compute (and save, and plan around) a nonsense
  // calorie target from nonsense inputs.
  static const int profileMinAge = 10;
  static const int profileMaxAge = 120;
  static const double profileMinHeightCm = 100;
  static const double profileMaxHeightCm = 250;
  static const double profileMinWeightKg = 20;
  static const double profileMaxWeightKg = 300;

  // ---- Minimum-calorie safety floor ----
  // Below this, an automatic calculation is not silently applied — the UI
  // must warn and point the user to a manual target or a professional
  // instead. Conservative, widely-cited general minimums; not a
  // personalized medical judgment.
  static const double minimumSafeCaloriesFemale = 1200;
  static const double minimumSafeCaloriesMale = 1500;

  // ---- Macro split (only used when the user hasn't set manual targets) ----
  // Standard Atwater factors for kcal/gram, and a common general-purpose
  // macro split as the default starting point — always user-adjustable.
  static const double kcalPerGramProtein = 4;
  static const double kcalPerGramCarb = 4;
  static const double kcalPerGramFat = 9;
  static const double defaultProteinCaloriePercent = 0.25;
  static const double defaultFatCaloriePercent = 0.30;
  static const double defaultCarbCaloriePercent = 0.45;

  // General reference point (~14g fiber per 1000 kcal), not a clinical
  // prescription — used only to seed a starting default fiber target.
  static const double defaultFiberGramsPer1000Kcal = 14;

  // ---- Meal-slot default distribution of daily targets ----
  // A starting point only; NutritionProfile.mealSlotShareOverride lets the
  // user change it. Keys match the meal-slot ids used throughout this
  // feature (see meal_slot.dart).
  static const Map<String, double> defaultMealSlotShare = {
    'breakfast': 0.25,
    'lunch': 0.35,
    'dinner': 0.30,
    'snacks': 0.10,
  };

  // ---- Planner "near target" band ----
  // Planned totals within this fraction of the target read as "near"
  // rather than strictly "below"/"above" — avoids flagging a plan as
  // "over target" for a rounding-level difference.
  static const double nearTargetTolerance = 0.10; // +/- 10%

  // ---- RecipeSuitabilityService scoring weights ----
  // Weights are relative to each other, not absolute — only their ratios
  // matter, since the total is clamped to [minScore, maxScore]. Every
  // factor below is documented in RecipeSuitabilityService itself next to
  // where it's applied; this is the only place their magnitudes live.
  static const double calorieFitWeight = 30;
  static const double proteinFitWeight = 20;
  static const double fiberWeight = 15;
  static const double fatLimitWeight = 10;
  static const double satFatLimitWeight = 10;
  static const double sodiumLimitWeight = 10;
  static const double sugarLimitWeight = 5;
  static const double perMatchedFlexiblePreferenceWeight = 10;

  static const double minScore = 0;
  static const double maxScore = 100;

  // ---- Flexible dietary-preference detection thresholds ----
  // Simple, deterministic per-serving/per-calorie-share rules used only to
  // decide whether a recipe *matches* a flexible preference like "high
  // protein" for scoring purposes — approximate, commonly-cited reference
  // points (not a clinical labeling standard), and adjustable here.
  static const double highProteinCalorieSharePercent = 0.25;
  static const double lowerCarbCalorieSharePercent = 0.35;
  static const double lowFatCalorieSharePercent = 0.25;
  static const double highFiberGramsPerServing = 5;
  static const double lowSatFatGramsPerServing = 5;
  static const double lowSodiumMgPerServing = 500;
  static const double lowSugarGramsPerServing = 5;

  /// Fallback share of daily calories/macros a single meal is assumed to
  /// cover when no specific meal slot is given (e.g. a general "does this
  /// fit me" check from search, outside any particular meal context).
  static const double defaultSingleMealShare = 1 / 3;

  /// Suggested-serving-size rounding step and clamp range (spec: "Suggested
  /// serving amount when appropriate") — offered only as a rough fit
  /// suggestion, never auto-applied.
  static const double suggestedServingStep = 0.5;
  static const double suggestedServingMin = 0.5;
  static const double suggestedServingMax = 3.0;

  // ---- Personalized weekly plan generation: portion optimization ----
  // Every selected recipe starts at this baseline before any target-driven
  // adjustment — never the recipe's own default serving count, and never a
  // number picked before eligibility/diversity have already chosen the
  // meal. planMinServing/planMaxServing/planServingStep bound and round
  // the adjustment so a single recipe is never scaled to an unrealistic
  // size (e.g. 4x) just to chase an exact calorie match.
  static const double planBaselineServing = 1.0;
  static const double planMinServing = 0.5;
  static const double planMaxServing = 2.0;
  static const double planServingStep = 0.25;

  // ---- Personalized weekly plan generation: diversity rules ----
  // A meal already used on the immediately-previous day for the same
  // category is skipped; a meal already used this many times this week is
  // also skipped — both only while there's still another eligible
  // candidate left, never at the cost of leaving a slot empty.
  static const int planMaxRepeatsPerWeek = 2;

  // ---- Molokheya+ rating feedback: how much a meal's average cook-rating
  // nudges its odds of being picked again. A soft weight multiplier, never
  // a filter — clamped well above 0 so even a poorly-rated meal can still
  // turn up occasionally, just less often. An unrated meal always gets the
  // neutral weight of 1.0 (today's exact uniform-random behavior). ----
  static const double ratingWeightPerStarDelta = 0.3;
  static const double minRatingWeight = 0.4;
  static const double maxRatingWeight = 1.8;

  // ---- Budget: period -> days, for converting a profile's budget amount
  // into a per-day EGP ceiling (see weekly_plan_budget_service.dart) ----
  // There's no multi-week plan state in this app, so "a month" is treated
  // as a flat 4 weeks (matching how users actually described it), not a
  // real calendar month.
  static const int planBudgetMonthDays = 28;
}
