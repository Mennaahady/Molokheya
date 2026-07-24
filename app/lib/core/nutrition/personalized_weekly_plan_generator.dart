import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/meal_slot.dart';
import '../../data/models/nutrition_plan_generation_context.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/models/suitability_result.dart';
import '../../data/models/weekly_plan.dart';
import '../../widgets/meals_by_category_list.dart' show mealCategoryOrder;
import 'meal_randomizer.dart';
import 'nutrition_constants.dart';
import 'recipe_suitability_service.dart';

/// Breakfast and a main dish anchor every day. There's no pairing data in
/// the catalog to say a specific side "goes with" a specific main, so this
/// generator doesn't attempt real dish-pairing intelligence — only these
/// two categories are ever required.
const List<MealCategory> _requiredCategories = [MealCategory.breakfast, MealCategory.mainDish];

/// Whether [category] rounds out a given day — sides, soup/stew, and
/// dessert are extras layered on top of the two required meals, included
/// several times a week rather than forced onto every single day. This is
/// a simple, deterministic cadence (not a claim about real Egyptian dietary
/// patterns), chosen only so a generated week has some natural variety.
bool _includesOptionalCategory(MealCategory category, int dayIndex) {
  switch (category) {
    case MealCategory.side:
      return dayIndex % 7 != 6;
    case MealCategory.soupStew:
      return dayIndex % 2 == 0;
    case MealCategory.dessert:
      return dayIndex % 3 == 0;
    case MealCategory.breakfast:
    case MealCategory.mainDish:
      return true;
  }
}

/// One eligible candidate for a specific day+category slot — nothing more
/// than "this recipe is allowed" at this point; portion is decided
/// separately, after a meal is actually chosen (see [optimizePlanServing]),
/// never before.
class _Candidate {
  final Meal meal;
  final SuitabilityResult result;

  _Candidate({required this.meal, required this.result});
}

/// The portion this generator assigns a chosen recipe: always starts from
/// [NutritionConstants.planBaselineServing] (1 serving — never the
/// recipe's own default serving count, never a number invented before the
/// meal was even chosen), then scales toward [mealShareBudgetCalories] —
/// this meal-slot's share of the day's calorie target — rounded to
/// [NutritionConstants.planServingStep] and clamped to
/// [NutritionConstants.planMinServing]..[NutritionConstants.planMaxServing]
/// so a single recipe never gets scaled to an unrealistic size just to
/// chase an exact match. Falls back to the baseline itself when there's
/// nothing to optimize against (no nutrition data, or no calorie budget).
double optimizePlanServing({required Meal meal, required double mealShareBudgetCalories}) {
  const baseline = NutritionConstants.planBaselineServing;
  final nutrition = meal.nutritionPerServing;
  final caloriesAtBaseline = nutrition?.calories;
  if (caloriesAtBaseline == null || caloriesAtBaseline <= 0 || mealShareBudgetCalories <= 0) {
    return baseline;
  }

  final ratio = mealShareBudgetCalories / caloriesAtBaseline;
  final raw = baseline * ratio;
  final stepped = (raw / NutritionConstants.planServingStep).round() * NutritionConstants.planServingStep;
  return stepped.clamp(NutritionConstants.planMinServing, NutritionConstants.planMaxServing);
}

/// Builds a full week using the same deterministic [evaluateRecipeSuitability]
/// check the rest of the nutrition feature uses to establish which recipes
/// are even allowed (strict allergies/exclusions/religious/excluded-
/// ingredient rules are never negotiable — this is the single source of
/// truth for eligibility, reused as-is, not reimplemented here) — then
/// picks *randomly* via [randomizer] among the allowed, diversity-filtered
/// candidates, rather than always the single top-ranked one. That
/// randomness is what makes two profiles (or the same profile two weeks
/// running) end up with a genuinely different week instead of the same
/// deterministic best-fit list every time.
///
/// Diversity rules (no same meal on consecutive days, no meal more than
/// [NutritionConstants.planMaxRepeatsPerWeek] times a week) are applied
/// before randomizing, but only when doing so still leaves at least one
/// candidate — a narrow profile with few eligible recipes is allowed to
/// repeat rather than leave a slot empty.
///
/// Selection is deliberately blind to how well a candidate's macros fit —
/// every eligible, diversity-filtered recipe is equally likely to be
/// picked. Fit against the target is handled entirely afterward, by
/// [optimizePlanServing] choosing that specific meal's portion — this
/// keeps "is this recipe allowed" and "how much of it" as two clearly
/// separate steps instead of one entangled one.
WeeklyPlan generatePersonalizedWeeklyPlan({
  required List<Meal> meals,
  required NutritionProfile profile,
  MealRandomizer? randomizer,
}) {
  final random = randomizer ?? MealRandomizer();
  final mealsByCategory = <MealCategory, List<Meal>>{
    for (final category in mealCategoryOrder) category: meals.where((m) => m.category == category).toList(),
  };

  final usedCountThisWeek = <String, int>{};
  var lastUsedDayIndexByMealId = <String, int>{};
  var plan = WeeklyPlan.empty();

  for (var dayIndex = 0; dayIndex < weekDayOrder.length; dayIndex++) {
    final day = weekDayOrder[dayIndex];
    for (final category in mealCategoryOrder) {
      if (!_requiredCategories.contains(category) && !_includesOptionalCategory(category, dayIndex)) {
        continue;
      }

      final candidates = mealsByCategory[category] ?? const [];
      if (candidates.isEmpty) continue;

      final slots = mealSlotsForCategory[category];
      final mealSlot = slots != null && slots.isNotEmpty ? slots.first : null;
      final mealShare = mealSlot != null
          ? (NutritionConstants.defaultMealSlotShare[mealSlotId(mealSlot)] ??
              NutritionConstants.defaultSingleMealShare)
          : NutritionConstants.defaultSingleMealShare;

      final allowed = <_Candidate>[];
      for (final meal in candidates) {
        final result = evaluateRecipeSuitability(meal: meal, profile: profile, mealSlot: mealSlot);
        if (!result.isAllowed) continue;
        allowed.add(_Candidate(meal: meal, result: result));
      }
      if (allowed.isEmpty) continue;

      // Diversity filter — drop yesterday's meal and anything already at
      // the weekly repeat cap, but only while candidates remain.
      var pool = allowed;
      final notUsedYesterday = pool
          .where((c) => lastUsedDayIndexByMealId[c.meal.id] != dayIndex - 1)
          .toList();
      if (notUsedYesterday.isNotEmpty) pool = notUsedYesterday;

      final underRepeatCap = pool
          .where((c) => (usedCountThisWeek[c.meal.id] ?? 0) < NutritionConstants.planMaxRepeatsPerWeek)
          .toList();
      if (underRepeatCap.isNotEmpty) pool = underRepeatCap;

      final chosen = random.pick(pool);
      usedCountThisWeek[chosen.meal.id] = (usedCountThisWeek[chosen.meal.id] ?? 0) + 1;
      lastUsedDayIndexByMealId = {...lastUsedDayIndexByMealId, chosen.meal.id: dayIndex};

      final servings = optimizePlanServing(
        meal: chosen.meal,
        mealShareBudgetCalories: profile.targets.calories * mealShare,
      );
      plan = plan.addMeal(day: day, mealId: chosen.meal.id, mealServings: servings);
    }
  }

  return plan;
}

/// Regenerates only today-and-later days of [currentPlan], leaving earlier
/// days in the week exactly as they were. Used when a profile edit or a
/// meaningful progress update changes targets mid-week: past days stay
/// historically accurate (the user may have already eaten from them),
/// while today onward reflects the new targets. Generates a full fresh
/// week internally (cheap — this is pure computation, no I/O) and only
/// splices in the days that are today or later.
WeeklyPlan regenerateFromToday({
  required WeeklyPlan currentPlan,
  required List<Meal> meals,
  required NutritionProfile profile,
  MealRandomizer? randomizer,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  final todayIndex = today.weekday % 7; // DateTime.sunday == 7 -> matches weekDayOrder's Sunday start
  final freshPlan = generatePersonalizedWeeklyPlan(meals: meals, profile: profile, randomizer: randomizer);

  var merged = currentPlan;
  for (var i = todayIndex; i < weekDayOrder.length; i++) {
    final day = weekDayOrder[i];
    for (final mealId in List<String>.from(merged.days[day] ?? const [])) {
      merged = merged.removeMeal(day: day, mealId: mealId);
    }
    for (final mealId in freshPlan.days[day] ?? const []) {
      merged = merged.addMeal(day: day, mealId: mealId, mealServings: freshPlan.servingsFor(day: day, mealId: mealId));
    }
  }
  return merged
      .withGeneratedWeekStart(currentPlan.generatedWeekStart ?? currentWeekStartId(today))
      .withGenerationContext(NutritionPlanGenerationContext.fromProfile(profile));
}

/// The id of "this week" for auto-regeneration purposes — the most recent
/// Sunday's date (today itself if today is Sunday) as YYYY-MM-DD, matching
/// [weekDayOrder]'s Sunday start. Two calls on the same calendar week
/// always return the same id, which is what lets a stale premium plan be
/// detected with a simple string comparison.
String currentWeekStartId([DateTime? now]) {
  final today = now ?? DateTime.now();
  final daysSinceSunday = today.weekday % 7; // DateTime.sunday == 7
  final sunday = today.subtract(Duration(days: daysSinceSunday));
  return '${sunday.year.toString().padLeft(4, '0')}-'
      '${sunday.month.toString().padLeft(2, '0')}-'
      '${sunday.day.toString().padLeft(2, '0')}';
}
