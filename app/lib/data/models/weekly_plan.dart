import 'package:cloud_firestore/cloud_firestore.dart';

import 'nutrition_plan_generation_context.dart';

/// Days of the week in Egypt's calendar order (week starts Sunday, weekend is Fri-Sat).
const List<String> weekDayOrder = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];

/// Any number of meals per day. `days[day]` is the list of meal ids planned
/// for that day, in the order they were added.
///
/// [generatedWeekStart] marks a plan as app-managed: the YYYY-MM-DD id of
/// the calendar week (see `currentWeekStartId`) it was auto-generated for,
/// set only by [generatePersonalizedWeeklyPlan]. A manually-built plan
/// (the Free experience, and the only thing this app ever produced before
/// that generator existed) leaves this null. It's what lets a premium
/// user's plan quietly regenerate itself once a new week starts, instead of
/// silently going stale.
class WeeklyPlan {
  final Map<String, List<String>> days;
  final String? generatedWeekStart;

  /// Recommended serving multiplier for a planned meal, keyed by day then
  /// meal id (e.g. `servings['mon']['koshari'] == 1.5`). Only ever set by
  /// [generatePersonalizedWeeklyPlan] — a meal added manually (the Free
  /// planner) simply has no entry here, and every reader falls back to the
  /// meal's own `servingsDefault`, so this is purely additive and never
  /// breaks a plan that predates it.
  final Map<String, Map<String, double>> servings;

  /// The profile fingerprint this plan was generated from (see
  /// [NutritionPlanGenerationContext]) — null for a manually-built (Free)
  /// plan, or any plan saved before this field existed. Comparing this
  /// against the user's *current* profile is what lets a stored plan be
  /// judged stale for reasons other than the calendar week rolling over —
  /// e.g. an edited allergy list — without needing the historical
  /// "previous profile" kept around anywhere.
  final NutritionPlanGenerationContext? generationContext;

  const WeeklyPlan({
    required this.days,
    this.generatedWeekStart,
    this.servings = const {},
    this.generationContext,
  });

  factory WeeklyPlan.empty() => WeeklyPlan(days: {for (final d in weekDayOrder) d: const []});

  /// [mealServings] is the recommended portion for this specific placement
  /// (e.g. 1.5 servings) — omit for a manually-added meal, which then reads
  /// back as the recipe's own default serving size.
  WeeklyPlan addMeal({required String day, required String mealId, double? mealServings}) {
    final next = Map<String, List<String>>.from(days);
    final dayMeals = List<String>.from(next[day] ?? const []);
    if (!dayMeals.contains(mealId)) dayMeals.add(mealId);
    next[day] = dayMeals;

    final nextServings = Map<String, Map<String, double>>.from(servings);
    if (mealServings != null) {
      nextServings[day] = Map<String, double>.from(nextServings[day] ?? const {})..[mealId] = mealServings;
    }
    return WeeklyPlan(
      days: next,
      generatedWeekStart: generatedWeekStart,
      servings: nextServings,
      generationContext: generationContext,
    );
  }

  /// Swaps [oldMealId] for [newMealId] *in place*, keeping the slot's
  /// position in the day. [removeMeal] followed by [addMeal] cannot do
  /// this: [addMeal] appends, so the replacement always landed at the end
  /// of the day and the card the user had tapped showed whichever meal
  /// slid up into its place. Rerolling breakfast looked like it had turned
  /// into lunch (reported 2026-09-23). Servings for the old id are dropped;
  /// the caller sets the new one's.
  WeeklyPlan replaceMeal({required String day, required String oldMealId, required String newMealId}) {
    final next = Map<String, List<String>>.from(days);
    final dayMeals = List<String>.from(next[day] ?? const []);
    final index = dayMeals.indexOf(oldMealId);
    if (index == -1) return this;
    dayMeals[index] = newMealId;
    next[day] = dayMeals;
    final nextServings = Map<String, Map<String, double>>.from(servings);
    if (nextServings.containsKey(day)) {
      nextServings[day] = Map<String, double>.from(nextServings[day]!)..remove(oldMealId);
    }
    return WeeklyPlan(
      days: next,
      generatedWeekStart: generatedWeekStart,
      servings: nextServings,
      generationContext: generationContext,
    );
  }

  WeeklyPlan removeMeal({required String day, required String mealId}) {
    final next = Map<String, List<String>>.from(days);
    next[day] = List<String>.from(next[day] ?? const [])..remove(mealId);
    final nextServings = Map<String, Map<String, double>>.from(servings);
    if (nextServings.containsKey(day)) {
      nextServings[day] = Map<String, double>.from(nextServings[day]!)..remove(mealId);
    }
    return WeeklyPlan(
      days: next,
      generatedWeekStart: generatedWeekStart,
      servings: nextServings,
      generationContext: generationContext,
    );
  }

  WeeklyPlan withGeneratedWeekStart(String weekStart) => WeeklyPlan(
        days: days,
        generatedWeekStart: weekStart,
        servings: servings,
        generationContext: generationContext,
      );

  WeeklyPlan withGenerationContext(NutritionPlanGenerationContext context) => WeeklyPlan(
        days: days,
        generatedWeekStart: generatedWeekStart,
        servings: servings,
        generationContext: context,
      );

  /// The recommended servings for [mealId] on [day], or null when this plan
  /// has no override (i.e. use the recipe's own default serving size).
  double? servingsFor({required String day, required String mealId}) => servings[day]?[mealId];

  List<String> get plannedMealIds =>
      days.values.expand((mealIds) => mealIds).toList(growable: false);

  factory WeeklyPlan.fromJson(Map<String, dynamic>? json) {
    if (json == null) return WeeklyPlan.empty();
    final raw = Map<String, dynamic>.from(json['days'] as Map? ?? {});
    final rawServings = Map<String, dynamic>.from(json['servings'] as Map? ?? {});
    final rawContext = json['generation_context'] as Map?;
    return WeeklyPlan(
      days: {for (final d in weekDayOrder) d: _parseDayMeals(raw[d])},
      generatedWeekStart: json['generated_week_start'] as String?,
      servings: {
        for (final entry in rawServings.entries)
          entry.key: (entry.value as Map? ?? const {}).map((k, v) => MapEntry(k as String, (v as num).toDouble())),
      },
      generationContext:
          rawContext != null ? NutritionPlanGenerationContext.fromJson(Map<String, dynamic>.from(rawContext)) : null,
    );
  }

  /// Reads either the current format (a list of meal ids) or the older
  /// single-meal-per-day format (a plain string, or null) that earlier
  /// saved plans may still have in Firestore — migrates it in place rather
  /// than crashing or losing the user's existing plan.
  static List<String> _parseDayMeals(Object? value) {
    if (value == null) return const [];
    if (value is String) return [value];
    if (value is List) return value.map((e) => e as String).toList();
    return const [];
  }

  Map<String, dynamic> toJson() => {
        'days': days,
        if (generatedWeekStart != null) 'generated_week_start': generatedWeekStart,
        if (servings.isNotEmpty) 'servings': servings,
        if (generationContext != null) 'generation_context': generationContext!.toJson(),
      };

  static WeeklyPlan fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) =>
      WeeklyPlan.fromJson(snapshot.data());

  static Map<String, dynamic> toFirestore(WeeklyPlan plan, SetOptions? options) =>
      plan.toJson();
}
