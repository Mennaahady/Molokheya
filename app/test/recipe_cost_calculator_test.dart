import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/budget/recipe_cost_calculator.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';

Ingredient _ingredient(
  String id, {
  Map<String, double> gramsPerUnit = const {},
  double? priceEgpPer100g,
}) =>
    Ingredient(
      id: id,
      nameAr: id,
      nameEn: id,
      category: IngredientCategory.produce,
      defaultUnit: 'g',
      unitType: UnitType.weight,
      commonStoreTypeIds: const [],
      gramsPerUnit: gramsPerUnit,
      priceEgpPer100g: priceEgpPer100g,
    );

Meal _meal(List<MealIngredientRef> ingredients, {int servingsDefault = 2}) => Meal(
      id: 'test_meal',
      nameAr: 'test',
      nameEn: 'test',
      category: MealCategory.mainDish,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: servingsDefault,
      steps: const [],
      ingredients: ingredients,
    );

void main() {
  test('sums grams-weighted cost and divides by servings', () {
    final rice = _ingredient('rice', gramsPerUnit: {'cup': 200}, priceEgpPer100g: 4.0);
    final meal = _meal(
      [const MealIngredientRef(ingredientId: 'rice', quantity: 1, unit: 'cup')],
      servingsDefault: 2,
    );

    final result = calculateRecipeCost(meal: meal, ingredientsById: {'rice': rice});

    expect(result.isComplete, isTrue);
    expect(result.missingIngredientIds, isEmpty);
    // 200g of rice at 4 EGP/100g = 8 EGP total, / 2 servings = 4.
    expect(result.perServing!.egp, closeTo(4.0, 0.001));
  });

  test('flags a meal referencing an ingredient not present in the catalog', () {
    final meal = _meal([const MealIngredientRef(ingredientId: 'unknown', quantity: 1, unit: 'cup')]);
    final result = calculateRecipeCost(meal: meal, ingredientsById: const {});

    expect(result.isComplete, isFalse);
    expect(result.missingIngredientIds, contains('unknown'));
  });

  test('flags an ingredient with no priceEgpPer100g on file', () {
    final noPrice = _ingredient('mystery', gramsPerUnit: {'cup': 100});
    final meal = _meal([const MealIngredientRef(ingredientId: 'mystery', quantity: 1, unit: 'cup')]);

    final result = calculateRecipeCost(meal: meal, ingredientsById: {'mystery': noPrice});

    expect(result.isComplete, isFalse);
    expect(result.missingIngredientIds, contains('mystery'));
  });

  test('flags an ingredient with no unit conversion on file, rather than guessing', () {
    final oil = _ingredient('oil', gramsPerUnit: const {}, priceEgpPer100g: 7.0); // no 'cup' conversion
    final meal = _meal([const MealIngredientRef(ingredientId: 'oil', quantity: 1, unit: 'cup')]);

    final result = calculateRecipeCost(meal: meal, ingredientsById: {'oil': oil});

    expect(result.isComplete, isFalse);
    expect(result.missingIngredientIds, contains('oil'));
  });

  test('a partial sum still comes back (not null) so the UI has something to show', () {
    final rice = _ingredient('rice', gramsPerUnit: {'cup': 200}, priceEgpPer100g: 4.0);
    final meal = _meal([
      const MealIngredientRef(ingredientId: 'rice', quantity: 1, unit: 'cup'),
      const MealIngredientRef(ingredientId: 'unknown', quantity: 1, unit: 'cup'),
    ]);

    final result = calculateRecipeCost(meal: meal, ingredientsById: {'rice': rice});

    expect(result.isComplete, isFalse);
    expect(result.perServing, isNotNull);
    expect(result.missingIngredientIds, ['unknown']);
  });

  test('an empty ingredient list yields no perServing and is not complete', () {
    final meal = _meal(const []);
    final result = calculateRecipeCost(meal: meal, ingredientsById: const {});
    expect(result.perServing, isNull);
    expect(result.isComplete, isFalse);
  });

  test('consumedFraction does not discount cost - you buy the whole frying bath', () {
    final oil = _ingredient('oil', gramsPerUnit: {'cup': 200}, priceEgpPer100g: 7.0);
    final fried = _meal(
      [const MealIngredientRef(ingredientId: 'oil', quantity: 1, unit: 'cup', consumedFraction: 0.15)],
      servingsDefault: 1,
    );
    final eaten = _meal(
      [const MealIngredientRef(ingredientId: 'oil', quantity: 1, unit: 'cup')],
      servingsDefault: 1,
    );

    // 200 g at 7 EGP/100 g = 14 EGP either way: the cook pours the whole cup
    // in the pot whether or not the food absorbs it.
    expect(calculateRecipeCost(meal: fried, ingredientsById: {'oil': oil}).perServing!.egp, closeTo(14, 0.001));
    expect(calculateRecipeCost(meal: eaten, ingredientsById: {'oil': oil}).perServing!.egp, closeTo(14, 0.001));
  });
}
