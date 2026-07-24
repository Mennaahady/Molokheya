import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/allergen_derivation_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';

Ingredient _ingredient(String id, IngredientTags tags) => Ingredient(
      id: id,
      nameAr: id,
      nameEn: id,
      category: IngredientCategory.produce,
      defaultUnit: 'g',
      unitType: UnitType.weight,
      commonStoreTypeIds: const [],
      tags: tags,
    );

void main() {
  test('empty ingredient list yields the all-default IngredientTags', () {
    final tags = deriveRecipeTags(const []);
    expect(tags.containsMilk, isFalse);
    expect(tags.isVegan, isTrue);
  });

  test('"contains X" is a union: one ingredient having it is enough', () {
    final milk = _ingredient('milk', const IngredientTags(containsMilk: true, isVegan: false, isVegetarian: true));
    final rice = _ingredient('rice', const IngredientTags());

    final tags = deriveRecipeTags([milk, rice]);
    expect(tags.containsMilk, isTrue);
  });

  test('isVegan/isVegetarian/isHalal require every ingredient to qualify', () {
    final chicken = _ingredient(
      'chicken',
      const IngredientTags(containsPoultry: true, isVegan: false, isVegetarian: false, isHalal: true),
    );
    final rice = _ingredient('rice', const IngredientTags());

    final tags = deriveRecipeTags([chicken, rice]);
    expect(tags.isVegan, isFalse);
    expect(tags.isVegetarian, isFalse);
    expect(tags.isHalal, isTrue);
  });

  test('all-plant recipe stays vegan/vegetarian/halal', () {
    final rice = _ingredient('rice', const IngredientTags());
    final vegetables = _ingredient('vegetables', const IngredientTags());

    final tags = deriveRecipeTags([rice, vegetables]);
    expect(tags.isVegan, isTrue);
    expect(tags.isVegetarian, isTrue);
    expect(tags.isHalal, isTrue);
  });

  test('a single non-halal ingredient makes the whole recipe non-halal', () {
    final wine = _ingredient('wine', const IngredientTags(containsAlcohol: true, isHalal: false));
    final rice = _ingredient('rice', const IngredientTags());

    final tags = deriveRecipeTags([wine, rice]);
    expect(tags.isHalal, isFalse);
    expect(tags.containsAlcohol, isTrue);
  });
}
