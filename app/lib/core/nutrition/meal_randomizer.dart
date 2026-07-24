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

  /// True with roughly [probability] chance (0.0-1.0).
  bool chance(double probability) => _random.nextDouble() < probability;
}
