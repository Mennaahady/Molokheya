import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/meal_slot.dart';
import '../../data/models/nutrition_plan_generation_context.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/models/suitability_result.dart';
import '../../data/models/weekly_plan.dart';
import '../../widgets/meals_by_category_list.dart' show mealCategoryOrder;
import '../budget/weekly_plan_budget_service.dart';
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

/// Assigns every meal on one day a serving so the *day's total* calories
/// lands as close to [calorieTarget] as possible without going over it —
/// this is what actually makes a day add up to the target, which a fixed
/// "breakfast is always 25%, lunch is always 35%" split (the old approach)
/// can't guarantee: a day with only two required meals and a day with all
/// five categories included both need their calories to add up to the
/// *same* daily target, from a completely different number of meals.
///
/// Every meal gets the same scale factor — `calorieTarget / (the day's
/// total baseline calories)` — applied via [optimizePlanServing], so
/// portions move together rather than one meal being scaled up while
/// another is scaled down. Each meal is still clamped to
/// [NutritionConstants.planMinServing]..[NutritionConstants.planMaxServing],
/// so if that clamping alone leaves the day over target (every meal was
/// already at the floor and still too much), the largest remaining
/// contributors are trimmed further — in that order — until the day is
/// back at or under target, or every meal has hit the floor. Never invents
/// portions to reach the target from below; a day that's short even at
/// every meal's maximum just stays short.
Map<String, double> optimizeDayServings({
  required List<Meal> dayMeals,
  required double calorieTarget,
}) {
  if (dayMeals.isEmpty) return {};

  final baselineCalories = <String, double>{
    for (final meal in dayMeals) meal.id: meal.nutritionPerServing?.calories ?? 0,
  };
  final total = baselineCalories.values.fold(0.0, (sum, cal) => sum + cal);

  if (total <= 0 || calorieTarget <= 0) {
    return {for (final meal in dayMeals) meal.id: NutritionConstants.planBaselineServing};
  }

  final servings = <String, double>{
    for (final meal in dayMeals)
      meal.id: optimizePlanServing(
        meal: meal,
        mealShareBudgetCalories: calorieTarget * (baselineCalories[meal.id]! / total),
      ),
  };

  double dayTotal() =>
      dayMeals.fold(0.0, (sum, meal) => sum + baselineCalories[meal.id]! * servings[meal.id]!);

  if (dayTotal() > calorieTarget) {
    final byContribution = List<Meal>.from(dayMeals)
      ..sort((a, b) =>
          (baselineCalories[b.id]! * servings[b.id]!).compareTo(baselineCalories[a.id]! * servings[a.id]!));
    for (final meal in byContribution) {
      while (dayTotal() > calorieTarget && servings[meal.id]! > NutritionConstants.planMinServing) {
        servings[meal.id] = (servings[meal.id]! - NutritionConstants.planServingStep)
            .clamp(NutritionConstants.planMinServing, NutritionConstants.planMaxServing);
      }
      if (dayTotal() <= calorieTarget) break;
    }
  }

  return servings;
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
  Map<String, double> mealRatingWeights = const {},
}) {
  final random = randomizer ?? MealRandomizer();
  final mealsByCategory = <MealCategory, List<Meal>>{
    for (final category in mealCategoryOrder) category: meals.where((m) => m.category == category).toList(),
  };

  // Budget ceilings, computed once for the whole run — both null (a pure
  // no-op) when the profile has no budget set. perMealCeiling, when set, is
  // flat and never decremented; perDayCeiling is reset and tracked down
  // fresh for each day below.
  final perMealCeiling = perMealBudgetCeilingEgp(
    budgetAmountEgp: profile.targets.budgetAmountEgp,
    budgetPeriod: profile.targets.budgetPeriod,
  );
  final perDayCeiling = perDayBudgetCeilingEgp(
    budgetAmountEgp: profile.targets.budgetAmountEgp,
    budgetPeriod: profile.targets.budgetPeriod,
  );

  final usedCountThisWeek = <String, int>{};
  var lastUsedDayIndexByMealId = <String, int>{};
  var plan = WeeklyPlan.empty();

  for (var dayIndex = 0; dayIndex < weekDayOrder.length; dayIndex++) {
    final day = weekDayOrder[dayIndex];
    final dayChosenMeals = <Meal>[];
    var remainingDayBudget = perDayCeiling ?? double.infinity;

    for (final category in mealCategoryOrder) {
      if (!_requiredCategories.contains(category) && !_includesOptionalCategory(category, dayIndex)) {
        continue;
      }

      final candidates = mealsByCategory[category] ?? const [];
      if (candidates.isEmpty) continue;

      final slots = mealSlotsForCategory[category];
      final mealSlot = slots != null && slots.isNotEmpty ? slots.first : null;

      // Budget decides which meal is eligible here, same as suitability;
      // calories alone still decide the final portion size, in
      // optimizeDayServings below — the two constraints never both try to
      // rewrite `servings`.
      final budgetCeiling = perMealCeiling ?? remainingDayBudget;

      final allowed = <_Candidate>[];
      for (final meal in candidates) {
        final result = evaluateRecipeSuitability(meal: meal, profile: profile, mealSlot: mealSlot);
        if (!result.isAllowed) continue;
        if (!fitsRemainingBudget(meal: meal, remainingBudgetEgp: budgetCeiling)) continue;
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

      final chosen = random.pickWeighted(
        pool,
        [for (final c in pool) mealRatingWeights[c.meal.id] ?? 1.0],
      );
      usedCountThisWeek[chosen.meal.id] = (usedCountThisWeek[chosen.meal.id] ?? 0) + 1;
      lastUsedDayIndexByMealId = {...lastUsedDayIndexByMealId, chosen.meal.id: dayIndex};
      dayChosenMeals.add(chosen.meal);
      if (perMealCeiling == null) {
        remainingDayBudget -= chosen.meal.costPerServing?.egp ?? 0;
      }
    }

    // Servings are decided once per day, across every meal that ended up
    // on it together (see optimizeDayServings) — not per meal against a
    // fixed % share, which is what let a day's actual total drift away
    // from the target depending on how many optional categories it
    // happened to include.
    final dayServings = optimizeDayServings(dayMeals: dayChosenMeals, calorieTarget: profile.targets.calories);
    for (final meal in dayChosenMeals) {
      plan = plan.addMeal(day: day, mealId: meal.id, mealServings: dayServings[meal.id]);
    }
  }

  return plan;
}

/// The "pick something different" reroll: replaces just the one meal at
/// [day] currently occupying [currentMealId]'s slot with a different,
/// eligible meal of the same category — every other day and slot in
/// [currentPlan] is untouched. Unlike [generatePersonalizedWeeklyPlan],
/// this isn't building a week from scratch, so diversity state (how many
/// times each meal is already used this week, what ran yesterday) is
/// reconstructed from [currentPlan] itself rather than carried over from a
/// generation loop.
///
/// [excludedMealIds] lets a caller keep excluding meals across repeated
/// taps in one sitting (see reroll_meal_action.dart) so mashing the button
/// cycles through the eligible pool instead of looping straight back to
/// something just dismissed — once that pool is exhausted, this falls
/// back to allowing a repeat rather than refusing to change anything.
///
/// Returns [currentPlan] itself (same instance) if [currentMealId] isn't
/// actually in [meals], or if there's no eligible alternative at all —
/// callers can check with `identical(result, currentPlan)`.
WeeklyPlan rerollMeal({
  required WeeklyPlan currentPlan,
  required String day,
  required String currentMealId,
  required List<Meal> meals,
  required NutritionProfile profile,
  Set<String> excludedMealIds = const {},
  MealRandomizer? randomizer,
  Map<String, double> mealRatingWeights = const {},
}) {
  Meal? currentMeal;
  for (final meal in meals) {
    if (meal.id == currentMealId) {
      currentMeal = meal;
      break;
    }
  }
  if (currentMeal == null) return currentPlan;

  final category = currentMeal.category;
  final slots = mealSlotsForCategory[category];
  final mealSlot = slots != null && slots.isNotEmpty ? slots.first : null;

  // Same budget-ceiling logic as generatePersonalizedWeeklyPlan, but
  // reconstructed from the day's already-chosen meals (minus the one being
  // replaced) since there's no running total to carry over here.
  final mealsById = {for (final m in meals) m.id: m};
  final otherDayMealIds = List<String>.from(currentPlan.days[day] ?? const [])..remove(currentMealId);
  final otherDayCostEgp =
      otherDayMealIds.fold<double>(0, (sum, id) => sum + (mealsById[id]?.costPerServing?.egp ?? 0));
  final perMealCeiling = perMealBudgetCeilingEgp(
    budgetAmountEgp: profile.targets.budgetAmountEgp,
    budgetPeriod: profile.targets.budgetPeriod,
  );
  final perDayCeiling = perDayBudgetCeilingEgp(
    budgetAmountEgp: profile.targets.budgetAmountEgp,
    budgetPeriod: profile.targets.budgetPeriod,
  );
  final budgetCeiling = perMealCeiling ?? ((perDayCeiling ?? double.infinity) - otherDayCostEgp);

  final sameCategory = meals.where((meal) => meal.category == category && meal.id != currentMealId);
  final allowed = <Meal>[
    for (final meal in sameCategory)
      if (evaluateRecipeSuitability(meal: meal, profile: profile, mealSlot: mealSlot).isAllowed &&
          fitsRemainingBudget(meal: meal, remainingBudgetEgp: budgetCeiling))
        meal,
  ];
  if (allowed.isEmpty) return currentPlan;

  final usedCountThisWeek = <String, int>{};
  for (final dayMeals in currentPlan.days.values) {
    for (final id in dayMeals) {
      usedCountThisWeek[id] = (usedCountThisWeek[id] ?? 0) + 1;
    }
  }
  final dayIndex = weekDayOrder.indexOf(day);
  final yesterday = dayIndex > 0 ? weekDayOrder[dayIndex - 1] : null;
  final yesterdayMealIds = (yesterday != null ? currentPlan.days[yesterday] : null)?.toSet() ?? const <String>{};

  var pool = allowed.where((meal) => !excludedMealIds.contains(meal.id)).toList();
  if (pool.isEmpty) pool = allowed;

  final notUsedYesterday = pool.where((meal) => !yesterdayMealIds.contains(meal.id)).toList();
  if (notUsedYesterday.isNotEmpty) pool = notUsedYesterday;

  final underRepeatCap =
      pool.where((meal) => (usedCountThisWeek[meal.id] ?? 0) < NutritionConstants.planMaxRepeatsPerWeek).toList();
  if (underRepeatCap.isNotEmpty) pool = underRepeatCap;

  final random = randomizer ?? MealRandomizer();
  final picked = random.pickWeighted(
    pool,
    [for (final m in pool) mealRatingWeights[m.id] ?? 1.0],
  );

  // Reconcile servings across the *whole* day's post-swap meal set (see
  // optimizeDayServings), not just the swapped meal in isolation —
  // otherwise a reroll could leave the day's total off target again,
  // right after generation carefully brought it on target.
  // In place, not remove-then-add: the swap has to keep its slot, or the
  // card that was tapped ends up showing the next meal down. See
  // WeeklyPlan.replaceMeal.
  final dayMealIds = List<String>.from(currentPlan.days[day] ?? const []);
  final slotIndex = dayMealIds.indexOf(currentMealId);
  if (slotIndex == -1) {
    dayMealIds.add(picked.id);
  } else {
    dayMealIds[slotIndex] = picked.id;
  }
  final dayMeals = <Meal>[
    for (final id in dayMealIds)
      for (final meal in meals)
        if (meal.id == id) meal,
  ];
  final dayServings = optimizeDayServings(dayMeals: dayMeals, calorieTarget: profile.targets.calories);

  var updated = currentPlan.replaceMeal(day: day, oldMealId: currentMealId, newMealId: picked.id);
  for (final meal in dayMeals) {
    // addMeal on an id already in the day only updates its servings.
    updated = updated.addMeal(day: day, mealId: meal.id, mealServings: dayServings[meal.id]);
  }
  return updated;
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
  Map<String, double> mealRatingWeights = const {},
}) {
  final today = now ?? DateTime.now();
  final todayIndex = today.weekday % 7; // DateTime.sunday == 7 -> matches weekDayOrder's Sunday start
  final freshPlan = generatePersonalizedWeeklyPlan(
    meals: meals,
    profile: profile,
    randomizer: randomizer,
    mealRatingWeights: mealRatingWeights,
  );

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
