import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/budget/shopping_list_cost_calculator.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/shopping_list_item.dart';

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

ShoppingListItem _item({
  required String id,
  String? ingredientId,
  num quantity = 1,
  String unit = 'g',
  bool isCustom = false,
}) =>
    ShoppingListItem(
      id: id,
      ingredientId: ingredientId,
      nameAr: id,
      nameEn: id,
      quantity: quantity,
      unit: unit,
      purchased: false,
      isCustom: isCustom,
    );

void main() {
  test('sums grams-weighted cost across every non-custom line', () {
    final rice = _ingredient('rice', priceEgpPer100g: 4.0);
    final items = [
      _item(id: '1', ingredientId: 'rice', quantity: 200, unit: 'g'),
      _item(id: '2', ingredientId: 'rice', quantity: 100, unit: 'g'),
    ];

    final result = calculateShoppingListCost(items: items, ingredientsById: {'rice': rice});

    // 200g + 100g = 300g at 4 EGP/100g = 12 EGP.
    expect(result.totalEgp, closeTo(12.0, 0.001));
    expect(result.isComplete, isTrue);
  });

  test('skips custom items without counting them as missing', () {
    final rice = _ingredient('rice', priceEgpPer100g: 4.0);
    final items = [
      _item(id: '1', ingredientId: 'rice', quantity: 100, unit: 'g'),
      _item(id: '2', ingredientId: null, quantity: 1, unit: 'piece', isCustom: true),
    ];

    final result = calculateShoppingListCost(items: items, ingredientsById: {'rice': rice});

    expect(result.totalEgp, closeTo(4.0, 0.001));
    expect(result.isComplete, isTrue);
  });

  test('flags a partial sum as incomplete when an ingredient has no price on file', () {
    final rice = _ingredient('rice', priceEgpPer100g: 4.0);
    final noPrice = _ingredient('mystery');
    final items = [
      _item(id: '1', ingredientId: 'rice', quantity: 100, unit: 'g'),
      _item(id: '2', ingredientId: 'mystery', quantity: 100, unit: 'g'),
    ];

    final result =
        calculateShoppingListCost(items: items, ingredientsById: {'rice': rice, 'mystery': noPrice});

    expect(result.totalEgp, closeTo(4.0, 0.001));
    expect(result.isComplete, isFalse);
  });

  test('flags a partial sum as incomplete when an item references an unknown ingredient', () {
    final items = [_item(id: '1', ingredientId: 'unknown', quantity: 100, unit: 'g')];

    final result = calculateShoppingListCost(items: items, ingredientsById: const {});

    expect(result.totalEgp, 0);
    expect(result.isComplete, isFalse);
  });

  test('an empty list has zero cost and is complete', () {
    final result = calculateShoppingListCost(items: const [], ingredientsById: const {});
    expect(result.totalEgp, 0);
    expect(result.isComplete, isTrue);
  });

  group('shoppingListItemCostEgp', () {
    test('returns the cost of a single line', () {
      final rice = _ingredient('rice', priceEgpPer100g: 4.0);
      final item = _item(id: '1', ingredientId: 'rice', quantity: 200, unit: 'g');

      expect(shoppingListItemCostEgp(item: item, ingredientsById: {'rice': rice}), closeTo(8.0, 0.001));
    });

    test('null for a custom item', () {
      final item = _item(id: '1', ingredientId: null, quantity: 1, unit: 'piece', isCustom: true);
      expect(shoppingListItemCostEgp(item: item, ingredientsById: const {}), isNull);
    });

    test('null when the ingredient has no price on file', () {
      final noPrice = _ingredient('mystery');
      final item = _item(id: '1', ingredientId: 'mystery', quantity: 100, unit: 'g');
      expect(shoppingListItemCostEgp(item: item, ingredientsById: {'mystery': noPrice}), isNull);
    });

    test('null when the ingredient is not in the catalog', () {
      final item = _item(id: '1', ingredientId: 'unknown', quantity: 100, unit: 'g');
      expect(shoppingListItemCostEgp(item: item, ingredientsById: const {}), isNull);
    });
  });
}
