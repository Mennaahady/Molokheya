import '../../data/models/meal.dart';
import '../../data/models/shopping_list_item.dart';
import '../../data/models/today_suggestion.dart';
import '../../data/models/weekly_plan.dart';

/// A curated, fixed set of well-known dishes for [_discoveryMealId], which
/// wants a small, stable "safe bet" list. Nothing to do with the Food
/// Roulette, which picks from the whole catalogue.
const List<String> _featuredMealIds = [
  'koshari',
  'molokhia_chicken',
  'ful_medames',
  'sayadeya',
  'taameya',
  'hawawshi',
  'salata_baladi',
  'shorbet_ads',
  'om_ali',
  'basbousa',
];

/// Meals that read as an especially good "gather the family" Friday pick.
/// A small curated subset (like [_featuredMealIds]) rather than a random
/// main dish, so the suggestion stays recognizably special.
const List<String> _fridayFamilyMealIds = ['molokhia_chicken', 'sayadeya', 'hawawshi'];

/// [weekDayOrder] rotated to start from today, so callers can walk "today,
/// then the rest of the week" without re-deriving weekday math themselves.
List<String> upcomingDayOrder(DateTime now) {
  // DateTime.weekday is 1=Monday..7=Sunday; weekDayOrder starts at Sunday.
  const dartWeekdayToCode = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  final todayCode = dartWeekdayToCode[now.weekday - 1];
  final todayIndex = weekDayOrder.indexOf(todayCode);
  return [for (var i = 0; i < weekDayOrder.length; i++) weekDayOrder[(todayIndex + i) % weekDayOrder.length]];
}

/// One planned meal surfaced by [upcomingPlannedMeals].
class UpcomingPlannedMeal {
  final String day;
  final String mealId;

  const UpcomingPlannedMeal({required this.day, required this.mealId});
}

/// The next few planned *days* starting today, in day order, for the "Your
/// Week" preview — the first meal of each day, never two from the same one.
///
/// A generated plan gives every day a breakfast, a main and often a side
/// (see personalized_weekly_plan_generator.dart), so walking meal by meal
/// filled all three preview slots from today alone: three cards that all
/// read "Sunday". The preview is called Your Week and has room for three
/// things, so it spends them on three different days and the full plan
/// stays one tap away in the Planner.
List<UpcomingPlannedMeal> upcomingPlannedMeals(
  WeeklyPlan plan,
  DateTime now, {
  int limit = 3,
}) {
  final result = <UpcomingPlannedMeal>[];
  for (final day in upcomingDayOrder(now)) {
    final mealIds = plan.days[day] ?? const <String>[];
    if (mealIds.isEmpty) continue;
    result.add(UpcomingPlannedMeal(day: day, mealId: mealIds.first));
    if (result.length >= limit) return result;
  }
  return result;
}

/// Ingredients a [meal] still needs, defined as: on the shopping list and
/// not yet purchased. Ingredients absent from the shopping list entirely
/// are treated as unknown (neither "have" nor "missing") since the app has
/// no pantry data to say otherwise.
List<ShoppingListItem> _missingIngredientsFor(
  Meal meal,
  Map<String, ShoppingListItem> unpurchasedByIngredientId,
) {
  return meal.ingredients
      .map((ref) => unpurchasedByIngredientId[ref.ingredientId])
      .whereType<ShoppingListItem>()
      .toList(growable: false);
}

String? _fridayMealId(DateTime now, List<Meal> meals) {
  final available = _fridayFamilyMealIds.where((id) => meals.any((m) => m.id == id)).toList();
  if (available.isEmpty) return meals.isNotEmpty ? meals.first.id : null;
  return available[now.day % available.length];
}

Meal? _quickMeal(List<Meal> meals) {
  if (meals.isEmpty) return null;
  final quick = meals.where((m) => m.prepTimeMin + m.cookTimeMin <= 30).toList()
    ..sort((a, b) => (a.prepTimeMin + a.cookTimeMin).compareTo(b.prepTimeMin + b.cookTimeMin));
  return quick.isNotEmpty ? quick.first : meals.first;
}

String? _discoveryMealId(DateTime now, List<Meal> meals) {
  final available = _featuredMealIds.where((id) => meals.any((m) => m.id == id)).toList();
  if (available.isEmpty) return meals.isNotEmpty ? meals.first.id : null;
  return available[now.weekday % available.length];
}

/// Picks the single best "For You Today" suggestion, in priority order:
///
/// 1. A planned meal (today or later this week) that's missing a handful of
///    ingredients — real data from [plan] + [shoppingListItems].
/// 2. Failing that, any catalog meal the shopping list happens to be close
///    to completing, even if it isn't on the plan — same real data, just
///    without requiring a plan entry.
/// 3. Friday.
/// 4. Late afternoon/evening local time.
/// 5. A general discovery pick.
///
/// [pantryIngredientIds] and [isWeatherHot] are forward-looking hooks: pass
/// real data once a pantry feature or weather source exists and
/// [TodaySuggestionKind.pantryIdea] / [TodaySuggestionKind.weatherLight]
/// join the rotation. Left unset, they never fire — the card only ever
/// shows a suggestion backed by real app state.
TodaySuggestion pickTodaySuggestion({
  required WeeklyPlan plan,
  required List<Meal> meals,
  required List<ShoppingListItem> shoppingListItems,
  required DateTime now,
  List<String> pantryIngredientIds = const [],
  bool? isWeatherHot,
}) {
  final mealsById = {for (final m in meals) m.id: m};
  final unpurchasedByIngredientId = {
    for (final item in shoppingListItems)
      if (!item.purchased && !item.isCustom && item.ingredientId != null) item.ingredientId!: item,
  };

  // 1. Planned meal with a handful of missing ingredients.
  for (final day in upcomingDayOrder(now)) {
    for (final mealId in plan.days[day] ?? const <String>[]) {
      final meal = mealsById[mealId];
      if (meal == null) continue;
      final missing = _missingIngredientsFor(meal, unpurchasedByIngredientId);
      if (missing.isNotEmpty && missing.length <= 3) {
        return TodaySuggestion(
          kind: TodaySuggestionKind.plannerMissingIngredients,
          mealId: meal.id,
          day: day,
          missingItems: missing,
        );
      }
    }
  }

  // 2. Any catalog meal the shopping list is already mostly covering.
  Meal? nearMeal;
  List<ShoppingListItem> nearMealMissing = const [];
  for (final meal in meals) {
    if (meal.ingredients.isEmpty) continue;
    final missing = _missingIngredientsFor(meal, unpurchasedByIngredientId);
    if (missing.isEmpty || missing.length > 2) continue;
    final haveShare = (meal.ingredients.length - missing.length) / meal.ingredients.length;
    if (haveShare < 0.5) continue;
    if (nearMeal == null || missing.length < nearMealMissing.length) {
      nearMeal = meal;
      nearMealMissing = missing;
    }
  }
  if (nearMeal != null) {
    return TodaySuggestion(
      kind: TodaySuggestionKind.shoppingListNearRecipe,
      mealId: nearMeal.id,
      missingItems: nearMealMissing,
    );
  }

  // (Forward-looking, inactive until real data exists.)
  if (pantryIngredientIds.isNotEmpty) {
    return const TodaySuggestion(kind: TodaySuggestionKind.pantryIdea);
  }

  // 3. Friday.
  if (now.weekday == DateTime.friday) {
    return TodaySuggestion(kind: TodaySuggestionKind.friday, mealId: _fridayMealId(now, meals));
  }

  // 4. Late afternoon/evening.
  if (now.hour >= 17 && now.hour < 21) {
    return TodaySuggestion(kind: TodaySuggestionKind.timeBasedDinner, mealId: _quickMeal(meals)?.id);
  }

  // (Forward-looking, inactive until real data exists.)
  if (isWeatherHot == true) {
    return const TodaySuggestion(kind: TodaySuggestionKind.weatherLight);
  }

  // 5. General discovery fallback.
  return TodaySuggestion(kind: TodaySuggestionKind.discovery, mealId: _discoveryMealId(now, meals));
}
