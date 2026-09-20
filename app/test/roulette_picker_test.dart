import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/meal_randomizer.dart';
import 'package:molokheya/core/nutrition/roulette_picker.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';

Meal _meal(String id, {IngredientTags tags = const IngredientTags()}) => Meal(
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

void main() {
  group('pickRouletteMeal', () {
    test('never returns a meal that violates a strict allergy', () {
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});
      final pool = [
        _meal('with_milk_1', tags: const IngredientTags(containsMilk: true)),
        _meal('safe_1'),
        _meal('with_milk_2', tags: const IngredientTags(containsMilk: true)),
        _meal('safe_2'),
      ];

      // Every seed, not one: a filter that only holds for the seed the test
      // happened to pick would pass while still serving an allergen to
      // whoever spins at the wrong moment.
      for (var seed = 0; seed < 200; seed++) {
        final pick = pickRouletteMeal(
          pool: pool,
          profile: profile,
          randomizer: MealRandomizer.seeded(seed),
        );
        expect(pick, isNotNull);
        expect(pick!.tags.containsMilk, isFalse, reason: 'seed $seed served a milk dish to a milk allergy');
      }
    });

    test('still reaches every allowed meal rather than settling on the first', () {
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});
      final pool = [
        _meal('with_milk', tags: const IngredientTags(containsMilk: true)),
        _meal('safe_1'),
        _meal('safe_2'),
        _meal('safe_3'),
      ];

      final seen = {
        for (var seed = 0; seed < 200; seed++)
          pickRouletteMeal(pool: pool, profile: profile, randomizer: MealRandomizer.seeded(seed))!.id,
      };

      expect(seen, {'safe_1', 'safe_2', 'safe_3'});
    });

    test('returns null rather than an unsafe pick when the profile rules out everything', () {
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});
      final pool = [
        _meal('with_milk_1', tags: const IngredientTags(containsMilk: true)),
        _meal('with_milk_2', tags: const IngredientTags(containsMilk: true)),
      ];

      final pick = pickRouletteMeal(
        pool: pool,
        profile: profile,
        randomizer: MealRandomizer.seeded(1),
      );

      expect(pick, isNull);
    });

    test('with no profile, picks from the whole pool unfiltered', () {
      final pool = [
        _meal('with_milk', tags: const IngredientTags(containsMilk: true)),
        _meal('safe'),
      ];

      final seen = {
        for (var seed = 0; seed < 200; seed++)
          pickRouletteMeal(pool: pool, profile: null, randomizer: MealRandomizer.seeded(seed))!.id,
      };

      expect(seen, {'with_milk', 'safe'});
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

      expect(first!.id, second!.id);
    });
  });
}
