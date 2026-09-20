import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/meal_randomizer.dart';
import 'package:molokheya/core/nutrition/roulette_picker.dart';
import 'package:molokheya/data/models/cooked_meal_entry.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';

final _today = DateTime(2026, 9, 20);

Meal _meal(String id, {IngredientTags tags = const IngredientTags(), double? egp}) => Meal(
      id: id,
      nameAr: id,
      nameEn: id,
      category: MealCategory.mainDish,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 2,
      steps: const [],
      ingredients: const [],
      tags: tags,
      costPerServing: egp == null ? null : RecipeCostPerServing(egp: egp),
    );

CookedMealEntry _cooked(String mealId, {required int daysAgo, int? rating}) => CookedMealEntry(
      id: '$mealId-$daysAgo',
      mealId: mealId,
      cookedAt: _today.subtract(Duration(days: daysAgo)),
      rating: rating,
    );

NutritionProfile _profile({Map<String, bool> allergies = const {}}) => NutritionProfile(
      age: 30,
      heightCm: 175,
      currentWeightKg: 75,
      sex: BiologicalSex.male,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: NutritionGoal.maintain,
      targetsAreManual: true,
      targets: const NutritionTargets(
        calories: 2000,
        proteinGrams: 100,
        carbsGrams: 250,
        fatGrams: 65,
        fiberGrams: 30,
      ),
      dietaryPreferences: DietaryPreferences(allergiesAndIntolerances: allergies),
      mealSlotShare: const {},
      lastUpdated: DateTime(2026, 1, 1),
    );

/// Spins the same inputs over many seeds and collects which meals came up.
/// A single seed only ever proves what that seed does; a filter that holds
/// for the seed a test happened to pick can still fail whoever spins at the
/// wrong moment.
Set<String> _idsOverSeeds(
  List<Meal> pool, {
  NutritionProfile? profile,
  List<CookedMealEntry> cooked = const [],
  Set<String> favorites = const {},
  Map<String, double> ratingWeights = const {},
  double? maxCostEgp,
  int seeds = 200,
}) =>
    {
      for (var seed = 0; seed < seeds; seed++)
        ...?() {
          final pick = pickRouletteMeal(
            pool: pool,
            profile: profile,
            randomizer: MealRandomizer.seeded(seed),
            cookedEntries: cooked,
            favoriteIds: favorites,
            ratingWeights: ratingWeights,
            maxCostEgp: maxCostEgp,
            now: _today,
          );
          return pick == null ? null : [pick.meal.id];
        }(),
    };

void main() {
  group('allergies and preferences are a hard filter', () {
    test('never returns a meal that violates a strict allergy', () {
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});
      final pool = [
        _meal('with_milk_1', tags: const IngredientTags(containsMilk: true)),
        _meal('safe_1'),
        _meal('with_milk_2', tags: const IngredientTags(containsMilk: true)),
        _meal('safe_2'),
      ];

      expect(_idsOverSeeds(pool, profile: profile), {'safe_1', 'safe_2'});
    });

    test('returns null rather than an unsafe pick when the profile rules out everything', () {
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});
      final pool = [
        _meal('with_milk_1', tags: const IngredientTags(containsMilk: true)),
        _meal('with_milk_2', tags: const IngredientTags(containsMilk: true)),
      ];

      expect(
        pickRouletteMeal(pool: pool, profile: profile, randomizer: MealRandomizer.seeded(1)),
        isNull,
      );
    });

    test('with no profile, picks from the whole pool unfiltered', () {
      final pool = [
        _meal('with_milk', tags: const IngredientTags(containsMilk: true)),
        _meal('safe'),
      ];

      expect(_idsOverSeeds(pool), {'with_milk', 'safe'});
    });

    test('an empty pool is null, not a crash', () {
      expect(
        pickRouletteMeal(pool: const [], profile: null, randomizer: MealRandomizer.seeded(1)),
        isNull,
      );
    });

    test('the same seed always makes the same pick', () {
      final pool = [_meal('a'), _meal('b'), _meal('c'), _meal('d')];

      final first = pickRouletteMeal(pool: pool, profile: null, randomizer: MealRandomizer.seeded(7));
      final second = pickRouletteMeal(pool: pool, profile: null, randomizer: MealRandomizer.seeded(7));

      expect(first!.meal.id, second!.meal.id);
    });
  });

  group('recency', () {
    test('holds back what was cooked in the last three weeks', () {
      final pool = [_meal('last_week'), _meal('rested_1'), _meal('rested_2')];
      final cooked = [
        _cooked('last_week', daysAgo: 6),
        _cooked('rested_1', daysAgo: 40),
      ];

      expect(_idsOverSeeds(pool, cooked: cooked), {'rested_1', 'rested_2'});
    });

    test('a dish cooked exactly at the window edge is available again', () {
      final pool = [_meal('edge')];
      final cooked = [_cooked('edge', daysAgo: rouletteRecencyDays)];

      expect(_idsOverSeeds(pool, cooked: cooked), {'edge'});
    });

    test('recency gives way rather than leaving nothing to spin', () {
      // Everything is recent. Repetition is a preference, not a promise,
      // so the roulette still answers instead of refusing.
      final pool = [_meal('a'), _meal('b')];
      final cooked = [_cooked('a', daysAgo: 1), _cooked('b', daysAgo: 2)];

      expect(_idsOverSeeds(pool, cooked: cooked), {'a', 'b'});
    });

    test('a cook logged in the future counts as just cooked, not as overdue', () {
      final pool = [_meal('future'), _meal('rested')];
      final cooked = [_cooked('future', daysAgo: -30)];

      expect(_idsOverSeeds(pool, cooked: cooked), {'rested'});
    });
  });

  group('favourites and ratings are a nudge, not a filter', () {
    test('a favourite comes up more often but the rest stay reachable', () {
      final pool = [_meal('fav'), _meal('plain_1'), _meal('plain_2')];

      var favCount = 0;
      final seen = <String>{};
      for (var seed = 0; seed < 600; seed++) {
        final pick = pickRouletteMeal(
          pool: pool,
          profile: null,
          randomizer: MealRandomizer.seeded(seed),
          favoriteIds: const {'fav'},
          now: _today,
        )!;
        seen.add(pick.meal.id);
        if (pick.meal.id == 'fav') favCount++;
      }

      expect(seen, {'fav', 'plain_1', 'plain_2'}, reason: 'weighting must not make a dish unreachable');
      // Weight 1.8 against 1.0 and 1.0 is 1.8/3.8, about 47%. Asserted as a
      // band, not a number: the point is "clearly favoured, not exclusive".
      expect(favCount / 600, greaterThan(0.33));
      expect(favCount / 600, lessThan(0.62));
    });

    test('a badly rated meal is less likely but never impossible', () {
      final pool = [_meal('disliked'), _meal('plain')];

      final seen = _idsOverSeeds(pool, ratingWeights: const {'disliked': 0.4}, seeds: 400);

      expect(seen, {'disliked', 'plain'});
    });
  });

  group('budget cap', () {
    test('never returns a dish over the cap', () {
      final pool = [_meal('cheap', egp: 12), _meal('mid', egp: 25), _meal('pricey', egp: 80)];

      expect(_idsOverSeeds(pool, maxCostEgp: 30), {'cheap', 'mid'});
    });

    test('a dish with no price on file is excluded rather than assumed cheap', () {
      final pool = [_meal('cheap', egp: 12), _meal('unpriced')];

      expect(_idsOverSeeds(pool, maxCostEgp: 30), {'cheap'});
    });

    test('returns null when nothing fits the cap', () {
      final pool = [_meal('pricey', egp: 80)];

      expect(
        pickRouletteMeal(
          pool: pool,
          profile: null,
          randomizer: MealRandomizer.seeded(1),
          maxCostEgp: 30,
        ),
        isNull,
      );
    });
  });

  group('the reason line', () {
    RouletteReason? reasonFor(
      List<Meal> pool, {
      List<CookedMealEntry> cooked = const [],
      Set<String> favorites = const {},
      double? maxCostEgp,
    }) =>
        pickRouletteMeal(
          pool: pool,
          profile: null,
          randomizer: MealRandomizer.seeded(3),
          cookedEntries: cooked,
          favoriteIds: favorites,
          maxCostEgp: maxCostEgp,
          now: _today,
        )!
            .reason;

    test('a dish never cooked says so', () {
      expect(reasonFor([_meal('new_one')])!.kind, RouletteReasonKind.neverCooked);
    });

    test('a rested dish reports how many whole weeks it has been', () {
      final reason = reasonFor([_meal('rested')], cooked: [_cooked('rested', daysAgo: 25)])!;

      expect(reason.kind, RouletteReasonKind.notCookedInAWhile);
      // 25 days is three whole weeks and a bit — it rounds down, so the
      // line never overstates the gap.
      expect(reason.weeks, 3);
    });

    test('a recent, well-rated dish leads on the rating', () {
      final reason = reasonFor(
        [_meal('loved')],
        cooked: [_cooked('loved', daysAgo: 3, rating: 5), _cooked('loved', daysAgo: 10, rating: 5)],
      )!;

      expect(reason.kind, RouletteReasonKind.ratedHighly);
      expect(reason.stars, 5);
    });

    test('a middling rating is left unsaid rather than spun as a reason', () {
      final reason = reasonFor(
        [_meal('ok', egp: 14)],
        cooked: [_cooked('ok', daysAgo: 3, rating: 3)],
      )!;

      expect(reason.kind, isNot(RouletteReasonKind.ratedHighly));
    });

    test('a recent favourite falls back to being a favourite', () {
      final reason = reasonFor(
        [_meal('fav')],
        cooked: [_cooked('fav', daysAgo: 2)],
        favorites: const {'fav'},
      )!;

      expect(reason.kind, RouletteReasonKind.favorite);
    });

    test('a budget spin answers with the price, because that is what was asked', () {
      final reason = reasonFor([_meal('cheap', egp: 12)], maxCostEgp: 30)!;

      expect(reason.kind, RouletteReasonKind.cheapPerServing);
      expect(reason.egp, 12);
    });

    test('price is the last resort when nothing else is true', () {
      final reason = reasonFor([_meal('plain', egp: 18)], cooked: [_cooked('plain', daysAgo: 4)])!;

      expect(reason.kind, RouletteReasonKind.cheapPerServing);
      expect(reason.egp, 18);
    });

    test('no reason is invented when there is nothing true to say', () {
      final reason = reasonFor([_meal('bare')], cooked: [_cooked('bare', daysAgo: 4)]);

      expect(reason, isNull);
    });
  });
}
