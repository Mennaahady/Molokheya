import '../../data/models/enums.dart';
import '../../data/models/ingredient.dart';
import '../../data/models/meal.dart';

/// What the Home search looks through: a dish's name and description (in both
/// languages, whatever language the app is in), its ingredients, its type
/// (breakfast, soup, dessert...) and its kitchen (Egyptian, Italian...). A
/// person can type "lentils", "فطار", "italian" or "soup chicken" and get
/// dishes, which is what the field's "Search anything" promises.
///
/// Every word typed has to match somewhere in the dish, so adding a word
/// narrows the results. Names rank first, then ingredients, then type and
/// kitchen, then the description.
List<Meal> searchMeals({
  required String query,
  required List<Meal> meals,
  required Map<String, Ingredient> ingredientsById,
  int limit = 40,
}) {
  final terms = _normalize(query).split(' ').where((t) => t.isNotEmpty).toList();
  if (terms.isEmpty) return const [];

  final scored = <_Scored>[];
  for (final meal in meals) {
    final name = _normalize('${meal.nameEn} ${meal.nameAr}');
    final ingredients = _normalize([
      for (final ref in meal.ingredients)
        if (ingredientsById[ref.ingredientId] != null)
          '${ingredientsById[ref.ingredientId]!.nameEn} ${ingredientsById[ref.ingredientId]!.nameAr}',
    ].join(' '));
    final kind = _normalize('${_categoryWords[meal.category] ?? ''} ${_cuisineWords[meal.cuisine] ?? ''}');
    final description = _normalize('${meal.descriptionEn} ${meal.descriptionAr}');

    var score = 0.0;
    var matchedAll = true;
    for (final term in terms) {
      if (name.contains(term)) {
        score += 3;
      } else if (ingredients.contains(term)) {
        score += 2;
      } else if (kind.contains(term)) {
        score += 1;
      } else if (description.contains(term)) {
        score += 0.5;
      } else {
        matchedAll = false;
        break;
      }
    }
    if (matchedAll) scored.add(_Scored(meal, score));
  }

  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.meal.nameEn.compareTo(b.meal.nameEn);
  });
  return [for (final s in scored.take(limit)) s.meal];
}

class _Scored {
  final Meal meal;
  final double score;
  const _Scored(this.meal, this.score);
}

/// Lowercase, no Arabic diacritics or tatweel, and the spellings people mix
/// up folded together (alef forms, ya, ta marbuta), so "ايطالي" finds "إيطالي".
String _normalize(String text) {
  var s = text.toLowerCase();
  s = s.replaceAll(RegExp('[ً-ٰٟـ]'), '');
  s = s.replaceAll(RegExp('[أإآ]'), 'ا');
  s = s.replaceAll('ى', 'ي');
  s = s.replaceAll('ة', 'ه');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

const Map<MealCategory, String> _categoryWords = {
  MealCategory.breakfast: 'breakfast فطار فطور',
  MealCategory.mainDish: 'main dish dinner lunch طبق رئيسي غدا عشا',
  MealCategory.side: 'side salad appetizer جانبي سلطه مقبلات',
  MealCategory.soupStew: 'soup stew شوربه يخني',
  MealCategory.dessert: 'dessert sweet حلو حلويات',
};

const Map<Cuisine, String> _cuisineWords = {
  Cuisine.egyptian: 'egyptian egypt مصري مصر',
  Cuisine.italian: 'italian italy pasta pizza ايطالي ايطاليا',
  Cuisine.mexican: 'mexican mexico مكسيكي المكسيك',
  Cuisine.asian: 'asian asia chinese آسيوي اسيوي صيني',
  Cuisine.lebanese: 'lebanese lebanon لبناني لبنان',
};
