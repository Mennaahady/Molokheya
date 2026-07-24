import '../../data/models/ingredient.dart';

/// Derives a recipe's allergen/dietary tags purely from its own ingredients'
/// tags — never from the recipe's title or category, per the rule that
/// allergy safety can't be guessed from a dish name. "Contains X" is a
/// union (true the moment any one ingredient has it); `isVegan` /
/// `isVegetarian` / `isHalal` are true only when *every* ingredient
/// qualifies — one non-vegan ingredient makes the whole recipe non-vegan.
IngredientTags deriveRecipeTags(List<Ingredient> ingredients) {
  if (ingredients.isEmpty) return const IngredientTags();

  bool anyHas(bool Function(IngredientTags) selector) => ingredients.any((i) => selector(i.tags));
  bool allHave(bool Function(IngredientTags) selector) => ingredients.every((i) => selector(i.tags));

  return IngredientTags(
    containsMilk: anyHas((t) => t.containsMilk),
    containsLactose: anyHas((t) => t.containsLactose),
    containsGluten: anyHas((t) => t.containsGluten),
    containsWheat: anyHas((t) => t.containsWheat),
    containsEgg: anyHas((t) => t.containsEgg),
    containsSesame: anyHas((t) => t.containsSesame),
    containsPeanuts: anyHas((t) => t.containsPeanuts),
    containsTreeNuts: anyHas((t) => t.containsTreeNuts),
    containsSoy: anyHas((t) => t.containsSoy),
    containsFish: anyHas((t) => t.containsFish),
    containsShellfish: anyHas((t) => t.containsShellfish),
    containsRedMeat: anyHas((t) => t.containsRedMeat),
    containsPoultry: anyHas((t) => t.containsPoultry),
    containsAlcohol: anyHas((t) => t.containsAlcohol),
    containsPork: anyHas((t) => t.containsPork),
    isVegan: allHave((t) => t.isVegan),
    isVegetarian: allHave((t) => t.isVegetarian),
    isHalal: allHave((t) => t.isHalal),
  );
}
