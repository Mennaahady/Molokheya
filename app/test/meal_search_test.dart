import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/search/meal_search.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';

Meal _meal(
  String id,
  String en,
  String ar, {
  MealCategory category = MealCategory.mainDish,
  Cuisine cuisine = Cuisine.egyptian,
  List<String> ingredients = const [],
  String descEn = '',
}) =>
    Meal.fromJson(id, {
      'name_en': en,
      'name_ar': ar,
      'description_en': descEn,
      'description_ar': '',
      'category': category.name,
      'cuisine': cuisine.name,
      'prep_time_min': 10,
      'cook_time_min': 10,
      'servings_default': 4,
      'ingredients': [
        for (final i in ingredients) {'ingredient_id': i, 'quantity': 1, 'unit': 'piece'},
      ],
      'steps': <Map<String, dynamic>>[],
    });

Ingredient _ing(String id, String en, String ar) => Ingredient.fromJson(id, {
      'name_en': en,
      'name_ar': ar,
      'category': 'pantry',
      'default_unit': 'g',
      'unit_type': 'weight',
    });

void main() {
  final meals = [
    _meal('koshari', 'Koshari', 'كشري', ingredients: ['lentils', 'rice']),
    _meal('ful', 'Ful Medames', 'فول مدمس', category: MealCategory.breakfast, ingredients: ['fava']),
    _meal('pasta', 'Spaghetti Aglio e Olio', 'سباجتي بالثوم', cuisine: Cuisine.italian, ingredients: ['garlic']),
    _meal('shorba', 'Lentil Soup', 'شوربة عدس', category: MealCategory.soupStew, ingredients: ['lentils']),
    _meal('omali', 'Om Ali', 'أم علي', category: MealCategory.dessert),
  ];
  final ingredients = {
    'lentils': _ing('lentils', 'Brown Lentils', 'عدس'),
    'rice': _ing('rice', 'Rice', 'رز'),
    'fava': _ing('fava', 'Fava Beans', 'فول'),
    'garlic': _ing('garlic', 'Garlic', 'ثوم'),
  };

  List<String> ids(String q) =>
      [for (final m in searchMeals(query: q, meals: meals, ingredientsById: ingredients)) m.id];

  test('finds a dish by its name, in either language', () {
    expect(ids('koshari'), ['koshari']);
    expect(ids('كشري'), ['koshari']);
  });

  test('finds dishes by an ingredient, with a name match first', () {
    expect(ids('lentil'), ['shorba', 'koshari'], reason: 'the soup has it in its name, the koshari only inside');
    expect(ids('رز'), ['koshari']);
  });

  test('finds dishes by type and by kitchen', () {
    expect(ids('breakfast'), ['ful']);
    expect(ids('فطار'), ['ful']);
    expect(ids('italian'), ['pasta']);
    expect(ids('ايطالي'), ['pasta'], reason: 'ا and أ fold together');
    expect(ids('dessert'), ['omali']);
  });

  test('every word has to match, so more words narrow the search', () {
    expect(ids('soup lentils'), ['shorba']);
    expect(ids('italian rice'), isEmpty);
  });

  test('ignores diacritics, case and extra spaces', () {
    expect(ids('  KOSHARI  '), ['koshari']);
    expect(ids('أم علي'), ['omali']);
    expect(ids('ام علي'), ['omali']);
    expect(ids('فُول'), ['ful'], reason: 'matches the name and the ingredient');
  });

  test('an empty or unmatched query returns nothing', () {
    expect(ids(''), isEmpty);
    expect(ids('   '), isEmpty);
    expect(ids('zzzz'), isEmpty);
  });
}
