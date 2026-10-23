import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/enums.dart';
import '../../data/models/meal.dart';

const _planKitchensKey = 'plan_kitchens';

/// How much of a generated week the chosen kitchens should fill: about a
/// third. Egyptian dishes stay the majority, because Egyptian home cooking is
/// what the app is.
const double worldShareOfPlan = 1 / 3;

/// Which International Kitchens a Plus member wants in their generated week.
///
/// Kept on the phone, like the language and the reminders, so nothing about
/// it reaches the nutrition profile document or its Firestore rule. Empty by
/// default, which leaves every plan exactly as it was before this existed.
/// Egypt is not in the set because it is always in the plan and cannot be
/// switched off.
class PlanKitchensController extends StateNotifier<Set<Cuisine>> {
  PlanKitchensController() : super(const {}) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_planKitchensKey) ?? const <String>[];
      state = {
        for (final id in saved)
          if (cuisineFromId(id) != Cuisine.egyptian) cuisineFromId(id),
      };
    } catch (_) {
      // Preferences can be unavailable in a test or a locked-down profile;
      // no extra kitchens is the safe state.
    }
  }

  Future<void> setKitchen(Cuisine cuisine, {required bool on}) async {
    if (cuisine == Cuisine.egyptian) return;
    state = on ? {...state, cuisine} : ({...state}..remove(cuisine));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_planKitchensKey, [for (final c in state) c.name]);
    } catch (_) {
      // The in-memory choice still applies for this session.
    }
  }
}

final planKitchensProvider = StateNotifierProvider<PlanKitchensController, Set<Cuisine>>(
  (ref) => PlanKitchensController(),
);

/// The meals a plan may be built from, and the selection weights that make
/// the chosen kitchens fill about [worldShareOfPlan] of the picks.
class PlanPool {
  final List<Meal> meals;
  final Map<String, double> weights;

  const PlanPool({required this.meals, required this.weights});
}

/// Egyptian dishes plus the dishes of the [kitchens] the person chose.
///
/// The generator already takes a list of meals and a map of weights, so it
/// needs no change: this widens the list and gives each chosen dish a weight
/// that makes its category come out about a third foreign. Per category,
/// because a category with few foreign dishes would otherwise be flooded by
/// them or starved of them. [ratingWeights] (from cooked-meal ratings) are
/// kept and multiplied through, so a dish the person rated badly is still
/// less likely.
///
/// With no kitchens chosen the result is the Egyptian list and the rating
/// weights untouched, which is today's behaviour exactly.
PlanPool buildPlanPool({
  required List<Meal> egyptian,
  required List<Meal> world,
  required Set<Cuisine> kitchens,
  Map<String, double> ratingWeights = const {},
}) {
  final chosen = [
    for (final meal in world)
      if (kitchens.contains(meal.cuisine) && meal.cuisine != Cuisine.egyptian) meal,
  ];
  if (chosen.isEmpty) return PlanPool(meals: egyptian, weights: ratingWeights);

  final weights = {...ratingWeights};
  for (final category in MealCategory.values) {
    final egyptianCount = egyptian.where((m) => m.category == category).length;
    final foreign = chosen.where((m) => m.category == category).toList();
    if (egyptianCount == 0 || foreign.isEmpty) continue;
    // With E Egyptian dishes at weight 1 and F foreign dishes at weight b,
    // the foreign share is F*b / (E + F*b). Solving for the target share s
    // gives b = E*s / ((1-s)*F).
    final boost = egyptianCount * worldShareOfPlan / ((1 - worldShareOfPlan) * foreign.length);
    for (final meal in foreign) {
      weights[meal.id] = (ratingWeights[meal.id] ?? 1.0) * boost;
    }
  }
  return PlanPool(meals: [...egyptian, ...chosen], weights: weights);
}
