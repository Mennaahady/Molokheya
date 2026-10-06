import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/shopping_list_item.dart';
import 'package:molokheya/data/repositories/shopping_list_repository.dart';

Meal _meal(
  String id,
  List<MealIngredientRef> ingredients, {
  int servingsDefault = 4,
}) =>
    Meal(
      id: id,
      nameAr: id,
      nameEn: id,
      category: MealCategory.mainDish,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: servingsDefault,
      steps: const [],
      ingredients: ingredients,
    );

Ingredient _ingredient(String id, {String nameEn = ''}) => Ingredient(
      id: id,
      nameAr: nameEn.isEmpty ? id : nameEn,
      nameEn: nameEn.isEmpty ? id : nameEn,
      category: IngredientCategory.produce,
      defaultUnit: 'piece',
      unitType: UnitType.count,
      commonStoreTypeIds: const [],
    );

void main() {
  group('aggregateShoppingList', () {
    test('keeps the same ingredient as separate lines per meal instead of summing', () {
      final meals = [
        _meal('koshari', [const MealIngredientRef(ingredientId: 'onion', quantity: 2, unit: 'piece')]),
        _meal('kofta', [const MealIngredientRef(ingredientId: 'onion', quantity: 1, unit: 'piece')]),
      ];
      final ingredientsById = {'onion': _ingredient('onion', nameEn: 'Onion')};

      final result = aggregateShoppingList(
        plannedMeals: meals,
        ingredientsById: ingredientsById,
        previousItems: const [],
      );

      expect(result, hasLength(2));
      expect(result.map((i) => i.mealId).toSet(), {'koshari', 'kofta'});
      expect(result.map((i) => i.quantity).toSet(), {2, 1});
      expect(result.every((i) => i.nameEn == 'Onion'), isTrue);
    });

    test('scales quantity by the meal\'s current servings relative to its default', () {
      final meals = [
        _meal(
          'koshari',
          [const MealIngredientRef(ingredientId: 'onion', quantity: 2, unit: 'piece')],
          servingsDefault: 4,
        ),
      ];
      final ingredientsById = {'onion': _ingredient('onion')};
      final previousItems = [
        const ShoppingListItem(
          id: 'koshari::onion::piece',
          ingredientId: 'onion',
          nameAr: 'onion',
          nameEn: 'onion',
          quantity: 4,
          unit: 'piece',
          purchased: false,
          isCustom: false,
          mealId: 'koshari',
          mealServings: 8, // previously doubled from the default of 4
        ),
      ];

      final result = aggregateShoppingList(
        plannedMeals: meals,
        ingredientsById: ingredientsById,
        previousItems: previousItems,
      );

      // 2 (per-recipe qty) * 8 (preserved servings) / 4 (default) = 4
      expect(result.single.quantity, 4);
      expect(result.single.mealServings, 8);
    });

    test('preserves the purchased flag for the same (meal, ingredient, unit)', () {
      final meals = [
        _meal('koshari', [const MealIngredientRef(ingredientId: 'onion', quantity: 2, unit: 'piece')]),
      ];
      final ingredientsById = {'onion': _ingredient('onion')};
      final previousItems = [
        const ShoppingListItem(
          id: 'koshari::onion::piece',
          ingredientId: 'onion',
          nameAr: 'onion',
          nameEn: 'onion',
          quantity: 2,
          unit: 'piece',
          purchased: true,
          isCustom: false,
          mealId: 'koshari',
          mealServings: 4,
        ),
      ];

      final result = aggregateShoppingList(
        plannedMeals: meals,
        ingredientsById: ingredientsById,
        previousItems: previousItems,
      );

      expect(result.single.purchased, isTrue);
    });

    test('a meal removed from the plan drops its lines entirely', () {
      final ingredientsById = {'onion': _ingredient('onion')};
      final previousItems = [
        const ShoppingListItem(
          id: 'koshari::onion::piece',
          ingredientId: 'onion',
          nameAr: 'onion',
          nameEn: 'onion',
          quantity: 2,
          unit: 'piece',
          purchased: true,
          isCustom: false,
          mealId: 'koshari',
          mealServings: 4,
        ),
      ];

      final result = aggregateShoppingList(
        plannedMeals: const [],
        ingredientsById: ingredientsById,
        previousItems: previousItems,
      );

      expect(result, isEmpty);
    });

    test('a meal planned more than once still produces only one shopping section', () {
      final meal = _meal('koshari', [const MealIngredientRef(ingredientId: 'onion', quantity: 2, unit: 'piece')]);
      final ingredientsById = {'onion': _ingredient('onion')};

      final result = aggregateShoppingList(
        plannedMeals: [meal, meal], // same meal instance twice, as if planned on two days
        ingredientsById: ingredientsById,
        previousItems: const [],
      );

      expect(result, hasLength(1));
    });

    test('custom items pass through untouched regardless of the plan', () {
      const custom = ShoppingListItem(
        id: 'custom:1',
        ingredientId: null,
        nameAr: 'مناديل',
        nameEn: 'Paper towels',
        quantity: 1,
        unit: '',
        purchased: false,
        isCustom: true,
      );

      final result = aggregateShoppingList(
        plannedMeals: const [],
        ingredientsById: const {},
        previousItems: [custom],
      );

      expect(result, [custom]);
    });

    test('falls back to the ingredient id as the display name when the catalog lookup misses', () {
      final meals = [
        _meal('a', [const MealIngredientRef(ingredientId: 'mystery_item', quantity: 1, unit: 'piece')]),
      ];

      final result = aggregateShoppingList(
        plannedMeals: meals,
        ingredientsById: const {},
        previousItems: const [],
      );

      expect(result.single.nameEn, 'mystery_item');
    });
  });

  // The stored list stays per meal (above); this is the read-only view a
  // shopper toggles to when they need one number per ingredient.
  group('combineShoppingListItems', () {
    ShoppingListItem line(String meal, String ingredient, num qty, String unit, {bool purchased = false}) =>
        ShoppingListItem(
          id: '$meal::$ingredient::$unit',
          ingredientId: ingredient,
          nameAr: ingredient,
          nameEn: ingredient,
          quantity: qty,
          unit: unit,
          purchased: purchased,
          isCustom: false,
          mealId: meal,
          mealNameAr: meal,
          mealNameEn: meal,
          mealServings: 4,
        );

    test('sums the same ingredient and unit across meals, in first-appearance order', () {
      final combined = combineShoppingListItems([
        line('koshari', 'coriander', 2, 'tbsp'),
        line('koshari', 'onion', 1, 'piece'),
        line('molokheya', 'coriander', 3, 'tbsp'),
      ]);
      expect(combined.map((c) => c.ingredientId), ['coriander', 'onion']);
      expect(combined.first.quantity, 5);
      expect(combined.first.unit, 'tbsp');
      expect(combined.first.mealCount, 2);
      expect(combined.first.sourceIds, {'koshari::coriander::tbsp', 'molokheya::coriander::tbsp'});
    });

    test('keeps different units of one ingredient as separate lines', () {
      final combined = combineShoppingListItems([
        line('a', 'oil', 2, 'cup'),
        line('b', 'oil', 3, 'tbsp'),
      ]);
      expect(combined.length, 2);
      expect(combined.map((c) => c.quantity), [2, 3]);
    });

    test('is purchased only when every meal share is purchased', () {
      final half = combineShoppingListItems([
        line('a', 'salt', 1, 'tsp', purchased: true),
        line('b', 'salt', 1, 'tsp'),
      ]).single;
      expect(half.purchased, isFalse);

      final all = combineShoppingListItems([
        line('a', 'salt', 1, 'tsp', purchased: true),
        line('b', 'salt', 1, 'tsp', purchased: true),
      ]).single;
      expect(all.purchased, isTrue);
    });

    test('leaves custom items out', () {
      final combined = combineShoppingListItems([
        line('a', 'salt', 1, 'tsp'),
        const ShoppingListItem(
          id: 'custom',
          ingredientId: null,
          nameAr: 'x',
          nameEn: 'x',
          quantity: 1,
          unit: '',
          purchased: false,
          isCustom: true,
        ),
      ]);
      expect(combined.single.ingredientId, 'salt');
    });
  });
}
