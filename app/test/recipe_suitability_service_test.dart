import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/recipe_suitability_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';
import 'package:molokheya/data/models/suitability_result.dart';

Meal _meal({
  required IngredientTags tags,
  List<MealIngredientRef> ingredients = const [],
  RecipeNutritionPerServing? nutritionPerServing,
}) =>
    Meal(
      id: 'test_meal',
      nameAr: 'test',
      nameEn: 'test',
      category: MealCategory.mainDish,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 2,
      steps: const [],
      ingredients: ingredients,
      tags: tags,
      nutritionPerServing: nutritionPerServing,
    );

NutritionProfile _profile({
  Map<String, bool> allergies = const {},
  Map<String, bool> preferences = const {},
  Map<String, bool> religious = const {},
  List<String> excludedIngredientIds = const [],
  List<String> dislikedIngredientIds = const [],
}) =>
    NutritionProfile(
      age: 30,
      heightCm: 175,
      currentWeightKg: 75,
      sex: BiologicalSex.male,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: NutritionGoal.maintain,
      targetsAreManual: true,
      targets: const NutritionTargets(calories: 2000, proteinGrams: 100, carbsGrams: 250, fatGrams: 65, fiberGrams: 30),
      dietaryPreferences: DietaryPreferences(
        allergiesAndIntolerances: allergies,
        dietaryPreferenceKinds: preferences,
        religiousPreferences: religious,
        excludedIngredientIds: excludedIngredientIds,
        dislikedIngredientIds: dislikedIngredientIds,
      ),
      mealSlotShare: const {},
      lastUpdated: DateTime(2026, 1, 1),
    );

const _neutralNutrition = RecipeNutritionPerServing(
  calories: 500,
  proteinGrams: 20,
  carbsGrams: 60,
  fatGrams: 15,
  satFatGrams: 5,
  fiberGrams: 5,
  sugarGrams: 5,
  sodiumMg: 400,
  servingSizeGrams: 300,
);

void main() {
  group('strict exclusions', () {
    test('a strict milk allergy excludes a recipe that contains milk', () {
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: true});
      final meal = _meal(tags: const IngredientTags(containsMilk: true), nutritionPerServing: _neutralNutrition);

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isFalse);
      expect(
        result.violations.any((v) => v.kind == SuitabilityReasonKind.violatesStrictAllergy),
        isTrue,
      );
    });

    test('a non-strict (flexible) milk allergy selection does not exclude', () {
      final profile = _profile(allergies: {AllergyOrIntolerance.milkAllergy.name: false});
      final meal = _meal(tags: const IngredientTags(containsMilk: true), nutritionPerServing: _neutralNutrition);

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isTrue);
    });

    test('a strict vegan preference excludes a recipe with poultry', () {
      final profile = _profile(preferences: {DietaryPreferenceKind.vegan.name: true});
      final meal = _meal(
        tags: const IngredientTags(containsPoultry: true, isVegan: false, isVegetarian: false),
        nutritionPerServing: _neutralNutrition,
      );

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isFalse);
      expect(
        result.violations.any((v) => v.kind == SuitabilityReasonKind.violatesStrictPreference),
        isTrue,
      );
    });

    test('Syami (Coptic fasting) excludes a recipe that is not vegan', () {
      final profile = _profile(religious: {ReligiousOrIngredientPreference.syamiFasting.name: true});
      final meal = _meal(
        tags: const IngredientTags(containsMilk: true, isVegan: false),
        nutritionPerServing: _neutralNutrition,
      );

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isFalse);
      expect(result.violations.any((v) => v.kind == SuitabilityReasonKind.violatesStrictPreference), isTrue);
    });

    test('Syami (Coptic fasting) allows a fully vegan recipe', () {
      final profile = _profile(religious: {ReligiousOrIngredientPreference.syamiFasting.name: true});
      final meal = _meal(
        tags: const IngredientTags(isVegan: true, isVegetarian: true),
        nutritionPerServing: _neutralNutrition,
      );

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isTrue);
    });

    test('an excluded ingredient always excludes, with no strict flag needed', () {
      final profile = _profile(excludedIngredientIds: ['shrimp']);
      final meal = _meal(
        tags: const IngredientTags(),
        ingredients: const [MealIngredientRef(ingredientId: 'shrimp', quantity: 1, unit: 'piece')],
        nutritionPerServing: _neutralNutrition,
      );

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isFalse);
      expect(
        result.violations.any((v) => v.kind == SuitabilityReasonKind.violatesExcludedIngredient),
        isTrue,
      );
    });

    test('multiple simultaneous strict-allergy violations all appear in the result', () {
      final profile = _profile(allergies: {
        AllergyOrIntolerance.milkAllergy.name: true,
        AllergyOrIntolerance.eggAllergy.name: true,
      });
      final meal = _meal(
        tags: const IngredientTags(containsMilk: true, containsEgg: true),
        nutritionPerServing: _neutralNutrition,
      );

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isFalse);
      expect(result.violations.length, greaterThanOrEqualTo(2));
    });
  });

  group('flexible preferences', () {
    test('a matched flexible preference does not exclude and is recorded', () {
      final profile = _profile(preferences: {DietaryPreferenceKind.vegetarian.name: false});
      final meal = _meal(tags: const IngredientTags(isVegetarian: true), nutritionPerServing: _neutralNutrition);

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isTrue);
      expect(
        result.matchedFlexiblePreferences.any((r) => r.detail == DietaryPreferenceKind.vegetarian.name),
        isTrue,
      );
    });
  });

  group('disliked ingredients', () {
    test('a disliked ingredient always excludes, same as an excluded ingredient', () {
      final profile = _profile(dislikedIngredientIds: ['garlic']);
      final meal = _meal(
        tags: const IngredientTags(),
        ingredients: const [MealIngredientRef(ingredientId: 'garlic', quantity: 1, unit: 'clove')],
        nutritionPerServing: _neutralNutrition,
      );

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isFalse);
      expect(
        result.violations.any((v) => v.kind == SuitabilityReasonKind.violatesDislikedIngredient),
        isTrue,
      );
    });

    test('a meal without any disliked ingredient is unaffected', () {
      final profile = _profile(dislikedIngredientIds: ['garlic']);
      final meal = _meal(
        tags: const IngredientTags(),
        ingredients: const [MealIngredientRef(ingredientId: 'onion', quantity: 1, unit: 'piece')],
        nutritionPerServing: _neutralNutrition,
      );

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isTrue);
    });
  });

  group('determinism', () {
    test('the same meal and profile always produce the same result', () {
      final profile = _profile(preferences: {DietaryPreferenceKind.highProtein.name: false});
      final meal = _meal(tags: const IngredientTags(), nutritionPerServing: _neutralNutrition);

      final first = evaluateRecipeSuitability(meal: meal, profile: profile);
      final second = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(first.isAllowed, second.isAllowed);
      expect(first.suitabilityScore, second.suitabilityScore);
      expect(first.nutritionFitScore, second.nutritionFitScore);
      expect(first.suggestedServings, second.suggestedServings);
    });
  });

  group('missing nutrition data', () {
    test('a recipe with no nutritionPerServing is still allowed but flagged incomplete', () {
      final profile = _profile();
      final meal = _meal(tags: const IngredientTags(), nutritionPerServing: null);

      final result = evaluateRecipeSuitability(meal: meal, profile: profile);

      expect(result.isAllowed, isTrue);
      expect(
        result.positiveReasons.any((r) => r.kind == SuitabilityReasonKind.nutritionDataIncomplete),
        isTrue,
      );
    });
  });
}
