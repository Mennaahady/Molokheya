import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/models/weekly_plan.dart';
import '../nutrition/recipe_suitability_service.dart';
import 'home_recommendation_service.dart';

class HomeMealChoice {
  final Meal meal;
  final bool planned;
  const HomeMealChoice(this.meal, {required this.planned});
}

/// Today's plan takes priority, including dishes from other kitchens. Profile
/// restrictions also apply to fallback suggestions, never relaxed silently.
HomeMealChoice? chooseHomeMeal(
    {required WeeklyPlan plan,
    required List<Meal> meals,
    required List<Meal> suggestions,
    required DateTime now,
    NutritionProfile? profile}) {
  bool allowed(Meal meal) =>
      profile == null ||
      evaluateRecipeSuitability(meal: meal, profile: profile).isAllowed;
  final byId = {
    for (final meal in meals)
      if (allowed(meal)) meal.id: meal
  };
  final planned = [
    for (final id in plan.days[upcomingDayOrder(now).first] ?? const <String>[])
      if (byId[id] != null) byId[id]!
  ];
  if (planned.isNotEmpty) {
    return HomeMealChoice(
        planned.firstWhere((m) => m.category == MealCategory.mainDish,
            orElse: () => planned.first),
        planned: true);
  }
  final pool = suggestions.where((m) => byId.containsKey(m.id)).toList();
  if (pool.isEmpty) return null;
  final suggestion = pickTodaySuggestion(
      plan: WeeklyPlan.empty(),
      meals: pool,
      shoppingListItems: const [],
      now: now);
  return HomeMealChoice(byId[suggestion.mealId] ?? pool.first, planned: false);
}
