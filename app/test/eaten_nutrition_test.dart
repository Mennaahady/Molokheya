import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/dish_recognition.dart';
import 'package:molokheya/core/nutrition/eaten_nutrition_service.dart';
import 'package:molokheya/data/models/cooked_meal_entry.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';

Meal _meal(String id, {double calories = 400, bool complete = true, bool withNutrition = true}) => Meal(
      id: id,
      nameAr: id,
      nameEn: id,
      category: MealCategory.mainDish,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 4,
      steps: const [],
      ingredients: const [],
      nutritionDataComplete: complete,
      nutritionPerServing: withNutrition
          ? RecipeNutritionPerServing(
              calories: calories,
              proteinGrams: 20,
              carbsGrams: 50,
              fatGrams: 10,
              satFatGrams: 3,
              fiberGrams: 5,
              sugarGrams: 4,
              sodiumMg: 500,
              servingSizeGrams: 300,
            )
          : null,
    );

CookedMealEntry _entry(String id, String mealId, DateTime at, {double? servings}) =>
    CookedMealEntry(id: id, mealId: mealId, cookedAt: at, servings: servings);

void main() {
  final today = DateTime(2026, 10, 23, 13);
  final mealsById = {
    'koshari': _meal('koshari', calories: 500),
    'ful': _meal('ful', calories: 300),
  };

  group('CookedMealEntry servings', () {
    test('an entry from before this field existed has no servings and is not eaten', () {
      final entry = CookedMealEntry.fromJson('1', {'meal_id': 'koshari', 'cooked_at': '2026-10-23T12:00:00.000'});
      expect(entry.servings, isNull);
      expect(entry.isEaten, isFalse);
    });

    test('servings survive a round trip, including a half', () {
      final entry = CookedMealEntry.fromJson('1', _entry('1', 'koshari', today, servings: 1.5).toJson());
      expect(entry.servings, 1.5);
      expect(entry.isEaten, isTrue);
    });

    test('a whole number from the database still reads as a double', () {
      final entry = CookedMealEntry.fromJson('1', {
        'meal_id': 'koshari',
        'cooked_at': '2026-10-23T12:00:00.000',
        'servings': 2,
      });
      expect(entry.servings, 2.0);
    });

    test('servings are not written when there are none', () {
      expect(_entry('1', 'koshari', today).toJson().containsKey('servings'), isFalse);
    });

    test('copyWith keeps servings, so rating an entry cannot lose its portion', () {
      expect(_entry('1', 'koshari', today, servings: 1).copyWith(rating: 4).servings, 1);
    });
  });

  group('eatenNutritionForDay', () {
    test('scales each dish by the servings eaten and adds them up', () {
      final totals = eatenNutritionForDay(
        entries: [
          _entry('1', 'koshari', today, servings: 1),
          _entry('2', 'ful', today.add(const Duration(hours: 3)), servings: 1.5),
        ],
        day: today,
        mealsById: mealsById,
      );
      expect(totals.calories, 500 + 300 * 1.5);
      expect(totals.proteinGrams, 20 + 20 * 1.5);
      expect(totals.mealCount, 2);
      expect(totals.hasIncompleteData, isFalse);
    });

    test('a plain "I cooked this" entry is not counted as eaten', () {
      final totals = eatenNutritionForDay(
        entries: [_entry('1', 'koshari', today)],
        day: today,
        mealsById: mealsById,
      );
      expect(totals.calories, 0);
      expect(totals.mealCount, 0);
    });

    test('only the requested calendar day is counted', () {
      final totals = eatenNutritionForDay(
        entries: [
          _entry('1', 'koshari', today, servings: 1),
          _entry('2', 'koshari', DateTime(2026, 10, 22, 23, 59), servings: 1),
          _entry('3', 'koshari', DateTime(2026, 10, 24, 0, 1), servings: 1),
        ],
        day: today,
        mealsById: mealsById,
      );
      expect(totals.calories, 500);
      expect(totals.mealCount, 1);
    });

    test('a dish with no complete nutrition is left out and the total says it is partial', () {
      final totals = eatenNutritionForDay(
        entries: [
          _entry('1', 'koshari', today, servings: 1),
          _entry('2', 'mystery', today, servings: 1),
          _entry('3', 'incomplete', today, servings: 1),
          _entry('4', 'bare', today, servings: 1),
        ],
        day: today,
        mealsById: {
          ...mealsById,
          'incomplete': _meal('incomplete', complete: false),
          'bare': _meal('bare', withNutrition: false),
        },
      );
      expect(totals.calories, 500);
      expect(totals.mealCount, 1);
      expect(totals.hasIncompleteData, isTrue);
    });

    test('nothing logged is zero, not partial', () {
      final totals = eatenNutritionForDay(entries: const [], day: today, mealsById: mealsById);
      expect(totals.calories, 0);
      expect(totals.hasIncompleteData, isFalse);
    });

    test('the portion choices are half, one, one and a half, and two', () {
      expect(eatenPortionChoices, [0.5, 1, 1.5, 2]);
    });
  });

  group('topDishMatches', () {
    test('keeps the three most confident, best first', () {
      final top = topDishMatches(
        const [
          DishMatch(mealId: 'a', confidence: 0.2),
          DishMatch(mealId: 'b', confidence: 0.9),
          DishMatch(mealId: 'c', confidence: 0.5),
          DishMatch(mealId: 'd', confidence: 0.7),
        ],
        {'a', 'b', 'c', 'd'},
      );
      expect(top.map((m) => m.mealId), ['b', 'd', 'c']);
    });

    test('drops any dish that is not in our catalogue, whatever the recognizer said', () {
      final top = topDishMatches(
        const [
          DishMatch(mealId: 'pizza_from_nowhere', confidence: 0.99),
          DishMatch(mealId: 'koshari', confidence: 0.4),
        ],
        {'koshari'},
      );
      expect(top.map((m) => m.mealId), ['koshari']);
    });

    test('a dish listed twice appears once', () {
      final top = topDishMatches(
        const [
          DishMatch(mealId: 'koshari', confidence: 0.4),
          DishMatch(mealId: 'koshari', confidence: 0.9),
        ],
        {'koshari'},
      );
      expect(top, hasLength(1));
    });

    test('nothing recognized is an empty list', () {
      expect(topDishMatches(const [], {'koshari'}), isEmpty);
    });
  });

  group('the recognizer that ships', () {
    test('photo recognition is switched off', () {
      expect(kDishPhotoEnabled, isFalse);
    });

    test('the default recognizer is always unavailable, so no photo can go anywhere', () async {
      expect(
        () => const UnavailableDishRecognition().recognize(Uint8List(0)),
        throwsA(isA<DishRecognitionUnavailable>()),
      );
    });
  });
}
