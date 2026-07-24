import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/unit_conversion_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';

Ingredient _ingredient({Map<String, double> gramsPerUnit = const {}}) => Ingredient(
      id: 'test_ingredient',
      nameAr: 'test',
      nameEn: 'test',
      category: IngredientCategory.produce,
      defaultUnit: 'g',
      unitType: UnitType.weight,
      commonStoreTypeIds: const [],
      gramsPerUnit: gramsPerUnit,
    );

void main() {
  group('convertToGrams — universal units', () {
    test('grams pass through as-is regardless of ingredient', () {
      final grams = convertToGrams(ingredient: _ingredient(), quantity: 250, unit: 'g');
      expect(grams, 250);
    });

    test('kilograms convert to grams regardless of ingredient', () {
      final grams = convertToGrams(ingredient: _ingredient(), quantity: 1.5, unit: 'kg');
      expect(grams, 1500);
    });
  });

  group('convertToGrams — ingredient-specific units', () {
    test('uses the ingredient-specific gramsPerUnit value', () {
      final rice = _ingredient(gramsPerUnit: {'cup': 185});
      final oil = _ingredient(gramsPerUnit: {'cup': 218});

      expect(convertToGrams(ingredient: rice, quantity: 1, unit: 'cup'), 185);
      expect(convertToGrams(ingredient: oil, quantity: 1, unit: 'cup'), 218);
    });

    test('scales linearly with quantity', () {
      final rice = _ingredient(gramsPerUnit: {'cup': 185});
      expect(convertToGrams(ingredient: rice, quantity: 2, unit: 'cup'), 370);
    });
  });

  group('convertToGrams — missing conversions', () {
    test('returns null (never guesses) when the unit has no conversion on file', () {
      final ingredient = _ingredient(gramsPerUnit: const {});
      expect(convertToGrams(ingredient: ingredient, quantity: 1, unit: 'cup'), isNull);
    });

    test('a conversion known for one unit does not apply to a different unrequested unit', () {
      final ingredient = _ingredient(gramsPerUnit: {'cup': 185});
      expect(convertToGrams(ingredient: ingredient, quantity: 1, unit: 'tbsp'), isNull);
    });
  });
}
