import '../../data/models/cooked_meal_entry.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import 'meal_randomizer.dart';
import 'recipe_suitability_service.dart';

/// Why this dish, in the user's own history — shown on the reveal.
///
/// An enum rather than a formatted string, the same shape as
/// [SuitabilityReasonKind]: the phrasing is a per-language UI decision, and
/// Arabic does not build these sentences the way English does.
///
/// This is the part that turns the roulette from a gamble into a
/// recommendation. A HelloFresh/OnePoll survey of 2,000 US adults found 60%
/// repeat the same meals because doing so guarantees everyone gets
/// something they like — so a bare dice roll attacks the exact property
/// people are protecting, and they reject the result and fall back to their
/// usual dishes. Saying *why* this dish, out loud, is what makes the pick
/// something to accept rather than re-roll. (US sample; the direction
/// should hold here, the numbers are not Egyptian.)
enum RouletteReasonKind {
  /// Never cooked, as far as the log knows.
  neverCooked,

  /// Cooked, but a while ago — [RouletteReason.weeks] carries how long.
  notCookedInAWhile,

  /// Rated well on average — [RouletteReason.stars] carries the rounded
  /// average.
  ratedHighly,

  /// On the user's favourites list.
  favorite,

  /// Cheap per serving — [RouletteReason.egp] carries the figure. Cost is
  /// the strongest hook in this market, so it is a reason in its own right
  /// and not only a fallback.
  cheapPerServing,
}

class RouletteReason {
  final RouletteReasonKind kind;
  final int? weeks;
  final int? stars;
  final double? egp;

  const RouletteReason(this.kind, {this.weeks, this.stars, this.egp});
}

/// A dish, and the reason to accept it.
class RoulettePick {
  final Meal meal;

  /// Null only when nothing true and interesting could be said — a dish
  /// cooked last week, unrated, not a favourite, with no cost on file. The
  /// reveal then shows the dish alone rather than inventing a reason.
  final RouletteReason? reason;

  const RoulettePick(this.meal, this.reason);
}

/// Meals cooked within this many days are held back, so the roulette stops
/// offering what the user just made. Three weeks: long enough that a dish
/// genuinely feels due again, short enough that a modest catalogue doesn't
/// run dry. Avoiding repetition is the whole reason this feature exists.
const int rouletteRecencyDays = 21;

/// Favourites are this much likelier to come up. A nudge, not a filter:
/// every eligible dish keeps a positive weight and stays reachable, which
/// is why [MealRandomizer.pickWeighted] is the right tool for it.
const double rouletteFavoriteWeight = 1.8;

/// The pick behind the Food Roulette, kept out of the widget so it is a
/// pure function of its inputs and testable with a seeded
/// [MealRandomizer].
///
/// The filters are deliberately asymmetric, because the failure modes are
/// not comparable:
///
///  * [profile] and [maxCostEgp] are *hard*. Serving someone a declared
///    allergen, or a dish over a cap they just typed, is a broken promise;
///    this returns null and the caller says so rather than quietly
///    relaxing either one.
///  * recency is *soft*. Repetition is a preference, not a promise, so if
///    holding back recent dishes would empty the pool it is dropped and
///    the recent ones come back. A small catalogue must still spin.
RoulettePick? pickRouletteMeal({
  required List<Meal> pool,
  required NutritionProfile? profile,
  required MealRandomizer randomizer,
  List<CookedMealEntry> cookedEntries = const [],
  Set<String> favoriteIds = const {},
  Map<String, double> ratingWeights = const {},
  double? maxCostEgp,
  DateTime? now,
}) {
  if (pool.isEmpty) return null;

  var candidates = pool;

  // ---- Hard: the profile. No profile means there is nothing to filter
  // against, which is already the right answer for that user rather than a
  // degraded one.
  if (profile != null) {
    candidates = [
      for (final meal in candidates)
        if (evaluateRecipeSuitability(meal: meal, profile: profile).isAllowed) meal,
    ];
    if (candidates.isEmpty) return null;
  }

  // ---- Hard: "surprise me under X EGP". A meal with no cost on file is
  // excluded rather than assumed cheap — the cap is a promise, and an
  // unknown price cannot be shown to keep it.
  if (maxCostEgp != null) {
    candidates = [
      for (final meal in candidates)
        if ((meal.costPerServing?.egp ?? double.infinity) <= maxCostEgp) meal,
    ];
    if (candidates.isEmpty) return null;
  }

  // ---- Soft: recency.
  final today = now ?? DateTime.now();
  final lastCooked = _lastCookedByMeal(cookedEntries);
  final rested = [
    for (final meal in candidates)
      if ((_daysSinceCooked(lastCooked[meal.id], today) ?? rouletteRecencyDays) >= rouletteRecencyDays)
        meal,
  ];
  if (rested.isNotEmpty) candidates = rested;

  // ---- Soft: favourites and ratings, as weights.
  final weights = [
    for (final meal in candidates)
      (favoriteIds.contains(meal.id) ? rouletteFavoriteWeight : 1.0) * (ratingWeights[meal.id] ?? 1.0),
  ];

  final meal = randomizer.pickWeighted(candidates, weights);
  return RoulettePick(
    meal,
    _reasonFor(
      meal: meal,
      lastCookedAt: lastCooked[meal.id],
      today: today,
      isFavorite: favoriteIds.contains(meal.id),
      averageStars: _averageStars(cookedEntries, meal.id),
      budgetApplied: maxCostEgp != null,
    ),
  );
}

/// The single most compelling true thing about this pick. One reason, not a
/// list: the reveal has to be readable at a glance, and a stack of
/// justifications reads as a sales pitch rather than an answer.
RouletteReason? _reasonFor({
  required Meal meal,
  required DateTime? lastCookedAt,
  required DateTime today,
  required bool isFavorite,
  required double? averageStars,
  required bool budgetApplied,
}) {
  final egp = meal.costPerServing?.egp;

  // When the user set a cap, the price is what they asked about, so it
  // answers them first.
  if (budgetApplied && egp != null) {
    return RouletteReason(RouletteReasonKind.cheapPerServing, egp: egp);
  }

  final days = _daysSinceCooked(lastCookedAt, today);
  if (days == null) return const RouletteReason(RouletteReasonKind.neverCooked);
  if (days >= rouletteRecencyDays) {
    return RouletteReason(RouletteReasonKind.notCookedInAWhile, weeks: days ~/ 7);
  }

  // Rated 4+ on average. Below that, "you rated this three" is not a reason
  // to cook it tonight, so it goes unsaid rather than spun.
  if (averageStars != null && averageStars >= 4) {
    return RouletteReason(RouletteReasonKind.ratedHighly, stars: averageStars.round());
  }

  if (isFavorite) return const RouletteReason(RouletteReasonKind.favorite);
  if (egp != null) return RouletteReason(RouletteReasonKind.cheapPerServing, egp: egp);
  return null;
}

Map<String, DateTime> _lastCookedByMeal(List<CookedMealEntry> entries) {
  final latest = <String, DateTime>{};
  for (final entry in entries) {
    final known = latest[entry.mealId];
    if (known == null || entry.cookedAt.isAfter(known)) latest[entry.mealId] = entry.cookedAt;
  }
  return latest;
}

/// Null means never cooked. Negative gaps (a cook logged with tomorrow's
/// date, which the log does not prevent) clamp to 0, so a bad entry reads
/// as "just cooked" rather than "long overdue".
int? _daysSinceCooked(DateTime? lastCookedAt, DateTime today) {
  if (lastCookedAt == null) return null;
  final days = today.difference(lastCookedAt).inDays;
  return days < 0 ? 0 : days;
}

double? _averageStars(List<CookedMealEntry> entries, String mealId) {
  var sum = 0, count = 0;
  for (final entry in entries) {
    if (entry.mealId != mealId || entry.rating == null) continue;
    sum += entry.rating!;
    count++;
  }
  return count == 0 ? null : sum / count;
}
