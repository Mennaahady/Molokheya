import 'shopping_list_item.dart';

/// The different "For You Today" card variants the recommendation service
/// can produce. [pantryIdea] and [weatherLight] are fully modeled (and have
/// matching copy + UI) but aren't reachable from
/// `pickTodaySuggestion` yet — the app has no pantry or weather data source
/// today. They're kept here so a future feature only has to supply the
/// missing input; no model/UI changes needed at that point.
enum TodaySuggestionKind {
  plannerMissingIngredients,
  shoppingListNearRecipe,
  friday,
  timeBasedDinner,
  pantryIdea,
  weatherLight,
  discovery,
}

/// A single "For You Today" recommendation. Carries only ids/raw data —
/// no localized strings — so the widget layer decides how to phrase it per
/// language. [missingItems] is used by the two ingredient-based kinds to
/// name what's still needed (already bilingual via [ShoppingListItem]).
class TodaySuggestion {
  final TodaySuggestionKind kind;
  final String? mealId;
  final String? day;
  final List<ShoppingListItem> missingItems;

  const TodaySuggestion({
    required this.kind,
    this.mealId,
    this.day,
    this.missingItems = const [],
  });
}
