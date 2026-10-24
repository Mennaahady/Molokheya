import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/recipe_nutrition_calculator.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';

Ingredient _ingredient(
  String id, {
  Map<String, double> gramsPerUnit = const {},
  IngredientNutritionPer100g? nutritionPer100g,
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
      nutritionPer100g: nutritionPer100g,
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
  test('sums grams-weighted nutrition and divides by servings', () {
    final rice = _ingredient(
      'rice',
      gramsPerUnit: {'cup': 200},
      nutritionPer100g: const IngredientNutritionPer100g(
        calories: 130,
        proteinGrams: 2.7,
        carbsGrams: 28,
        fatGrams: 0.3,
        satFatGrams: 0.1,
        fiberGrams: 0.4,
        sugarGrams: 0.1,
        sodiumMg: 1,
      ),
    );
    final meal = _meal(
      [const MealIngredientRef(ingredientId: 'rice', quantity: 1, unit: 'cup')],
      servingsDefault: 2,
    );

    final result = calculateRecipeNutrition(meal: meal, ingredientsById: {'rice': rice});

    expect(result.isComplete, isTrue);
    expect(result.missingIngredientIds, isEmpty);
    // 200g of rice at 130 kcal/100g = 260 kcal total, / 2 servings = 130.
    expect(result.perServing!.calories, closeTo(130, 0.001));
    expect(result.perServing!.proteinGrams, closeTo(2.7 * 2 / 2, 0.001));
  });

  test('flags a meal referencing an ingredient not present in the catalog', () {
    final meal = _meal([const MealIngredientRef(ingredientId: 'unknown', quantity: 1, unit: 'cup')]);
    final result = calculateRecipeNutrition(meal: meal, ingredientsById: const {});

    expect(result.isComplete, isFalse);
    expect(result.missingIngredientIds, contains('unknown'));
  });

  test('flags an ingredient with no nutritionPer100g on file', () {
    final noNutrition = _ingredient('mystery', gramsPerUnit: {'cup': 100});
    final meal = _meal([const MealIngredientRef(ingredientId: 'mystery', quantity: 1, unit: 'cup')]);

    final result = calculateRecipeNutrition(meal: meal, ingredientsById: {'mystery': noNutrition});

    expect(result.isComplete, isFalse);
    expect(result.missingIngredientIds, contains('mystery'));
  });

  test('flags an ingredient with no unit conversion on file, rather than guessing', () {
    final oil = _ingredient(
      'oil',
      gramsPerUnit: const {}, // no 'cup' conversion
      nutritionPer100g: const IngredientNutritionPer100g(
        calories: 884,
        proteinGrams: 0,
        carbsGrams: 0,
        fatGrams: 100,
        satFatGrams: 13,
        fiberGrams: 0,
        sugarGrams: 0,
        sodiumMg: 0,
      ),
    );
    final meal = _meal([const MealIngredientRef(ingredientId: 'oil', quantity: 1, unit: 'cup')]);

    final result = calculateRecipeNutrition(meal: meal, ingredientsById: {'oil': oil});

    expect(result.isComplete, isFalse);
    expect(result.missingIngredientIds, contains('oil'));
  });

  test('a partial sum still comes back (not null) so the UI has something to show', () {
    final rice = _ingredient(
      'rice',
      gramsPerUnit: {'cup': 200},
      nutritionPer100g: const IngredientNutritionPer100g(
        calories: 130,
        proteinGrams: 2.7,
        carbsGrams: 28,
        fatGrams: 0.3,
        satFatGrams: 0.1,
        fiberGrams: 0.4,
        sugarGrams: 0.1,
        sodiumMg: 1,
      ),
    );
    final meal = _meal([
      const MealIngredientRef(ingredientId: 'rice', quantity: 1, unit: 'cup'),
      const MealIngredientRef(ingredientId: 'unknown', quantity: 1, unit: 'cup'),
    ]);

    final result = calculateRecipeNutrition(meal: meal, ingredientsById: {'rice': rice});

    expect(result.isComplete, isFalse);
    expect(result.perServing, isNotNull);
    expect(result.missingIngredientIds, ['unknown']);
  });

  test('an empty ingredient list yields no perServing and is not complete', () {
    final meal = _meal(const []);
    final result = calculateRecipeNutrition(meal: meal, ingredientsById: const {});
    expect(result.perServing, isNull);
    expect(result.isComplete, isFalse);
  });

  group('consumedFraction (frying oil that is poured off, not eaten)', () {
    final oil = _ingredient(
      'oil',
      gramsPerUnit: {'cup': 200},
      nutritionPer100g: const IngredientNutritionPer100g(
        calories: 884,
        proteinGrams: 0,
        carbsGrams: 0,
        fatGrams: 100,
        satFatGrams: 13,
        fiberGrams: 0,
        sugarGrams: 0,
        sodiumMg: 0,
      ),
    );

    test('only the absorbed share counts towards macros and serving weight', () {
      final meal = _meal(
        [const MealIngredientRef(ingredientId: 'oil', quantity: 1, unit: 'cup', consumedFraction: 0.15)],
        servingsDefault: 1,
      );

      final perServing = calculateRecipeNutrition(meal: meal, ingredientsById: {'oil': oil}).perServing!;

      // 200 g bath, 30 g absorbed: 265.2 kcal and 30 g of fat, not 1768.
      expect(perServing.calories, closeTo(265.2, 0.01));
      expect(perServing.fatGrams, closeTo(30, 0.01));
      expect(perServing.servingSizeGrams, closeTo(30, 0.01));
    });

    test('defaults to the whole quantity when the recipe does not say otherwise', () {
      final meal = _meal(
        [const MealIngredientRef(ingredientId: 'oil', quantity: 1, unit: 'cup')],
        servingsDefault: 1,
      );

      final perServing = calculateRecipeNutrition(meal: meal, ingredientsById: {'oil': oil}).perServing!;

      expect(perServing.calories, closeTo(1768, 0.01));
      expect(perServing.servingSizeGrams, closeTo(200, 0.01));
    });

    test('survives a JSON round trip, and is omitted when it is the 1.0 default', () {
      const fried = MealIngredientRef(ingredientId: 'oil', quantity: 2, unit: 'cup', consumedFraction: 0.15);
      expect(fried.toJson()['consumed_fraction'], 0.15);
      expect(MealIngredientRef.fromJson(fried.toJson()).consumedFraction, 0.15);

      const eaten = MealIngredientRef(ingredientId: 'rice', quantity: 1, unit: 'cup');
      expect(eaten.toJson().containsKey('consumed_fraction'), isFalse);
      expect(MealIngredientRef.fromJson(eaten.toJson()).consumedFraction, 1.0);
    });
  });

  group('nutritionVariant (a whole chicken with the skin taken off)', () {
    const meatAndSkin = IngredientNutritionPer100g(
      calories: 215,
      proteinGrams: 18.6,
      carbsGrams: 0,
      fatGrams: 15.1,
      satFatGrams: 4.3,
      fiberGrams: 0,
      sugarGrams: 0,
      sodiumMg: 70,
    );
    const skinless = IngredientNutritionPer100g(
      calories: 119,
      proteinGrams: 21.4,
      carbsGrams: 0,
      fatGrams: 3.1,
      satFatGrams: 0.8,
      fiberGrams: 0,
      sugarGrams: 0,
      sodiumMg: 77,
    );
    const chicken = Ingredient(
      id: 'chicken',
      nameAr: 'chicken',
      nameEn: 'chicken',
      category: IngredientCategory.meatPoultry,
      defaultUnit: 'piece',
      unitType: UnitType.count,
      commonStoreTypeIds: [],
      gramsPerUnit: {'piece': 1000},
      nutritionPer100g: meatAndSkin,
      nutritionVariants: {'skinless': skinless},
    );

    Meal chickenMeal(String? variant) => _meal(
          [
            MealIngredientRef(
              ingredientId: 'chicken',
              quantity: 1,
              unit: 'piece',
              consumedFraction: 0.5,
              nutritionVariant: variant,
            ),
          ],
          servingsDefault: 1,
        );

    test('uses the variant figures when the recipe line asks for them', () {
      final perServing =
          calculateRecipeNutrition(meal: chickenMeal('skinless'), ingredientsById: {'chicken': chicken}).perServing!;

      // 500 g eaten at 119 kcal and 21.4 g protein per 100 g, not the skin-on 215 and 18.6.
      expect(perServing.calories, closeTo(595, 0.01));
      expect(perServing.proteinGrams, closeTo(107, 0.01));
      expect(perServing.fatGrams, closeTo(15.5, 0.01));
    });

    test('uses the base figures when the recipe line does not ask', () {
      final perServing =
          calculateRecipeNutrition(meal: chickenMeal(null), ingredientsById: {'chicken': chicken}).perServing!;

      expect(perServing.calories, closeTo(1075, 0.01));
    });

    test('an unknown variant name falls back to the base figures instead of hiding the dish', () {
      final result = calculateRecipeNutrition(meal: chickenMeal('nope'), ingredientsById: {'chicken': chicken});

      expect(result.isComplete, isTrue);
      expect(result.perServing!.calories, closeTo(1075, 0.01));
    });

    test('survives a JSON round trip and is omitted when unused', () {
      const boiled = MealIngredientRef(
        ingredientId: 'chicken',
        quantity: 1,
        unit: 'piece',
        nutritionVariant: 'skinless',
      );
      expect(boiled.toJson()['nutrition_variant'], 'skinless');
      expect(MealIngredientRef.fromJson(boiled.toJson()).nutritionVariant, 'skinless');

      const plain = MealIngredientRef(ingredientId: 'chicken', quantity: 1, unit: 'piece');
      expect(plain.toJson().containsKey('nutrition_variant'), isFalse);
      expect(MealIngredientRef.fromJson(plain.toJson()).nutritionVariant, isNull);

      final back = Ingredient.fromJson('chicken', chicken.toJson());
      expect(back.nutritionVariants['skinless']!.calories, 119);
      expect(Ingredient.fromJson('rice', _ingredient('rice').toJson()..['nutrition_per_100g'] = null).nutritionVariants,
          isEmpty);
    });
  });
}
