import 'dart:math';

/// Thin, injectable wrapper around [Random] so meal-plan generation never
/// calls `Random()` directly. Production code uses the default
/// (time-seeded) constructor; tests pass [MealRandomizer.seeded] so a whole
/// generation run is reproducible — the same seed always picks the same
/// meals, which is what makes randomization testable at all.
class MealRandomizer {
  final Random _random;

  MealRandomizer() : _random = Random();

  MealRandomizer.seeded(int seed) : _random = Random(seed);

  /// Picks one element uniformly at random. Throws on an empty list —
  /// callers are expected to check `isNotEmpty` first, the same contract
  /// as `List.first`.
  T pick<T>(List<T> items) => items[_random.nextInt(items.length)];

  /// Picks one element with probability proportional to its entry in
  /// [weights] (same length/order as [items], not required to sum to 1) —
  /// a soft nudge, not a filter: every item with a positive weight can
  /// still be picked, just more or less often. Falls back to uniform
  /// [pick] when every weight is zero (or the total is otherwise <= 0), so
  /// a caller can never accidentally make a whole pool unreachable. Same
  /// throws-on-empty contract as [pick].
  T pickWeighted<T>(List<T> items, List<double> weights) {
    final total = weights.fold(0.0, (sum, w) => sum + w);
    if (total <= 0) return pick(items);

    final threshold = _random.nextDouble() * total;
    var cumulative = 0.0;
    for (var i = 0; i < items.length; i++) {
      cumulative += weights[i];
      if (threshold < cumulative) return items[i];
    }
    return items.last;
  }

  /// True with roughly [probability] chance (0.0-1.0).
  bool chance(double probability) => _random.nextDouble() < probability;
}
