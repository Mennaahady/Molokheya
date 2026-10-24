import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';
import 'ingredient.dart';

class MealStep {
  final int order;
  final String textAr;
  final String textEn;

  const MealStep({required this.order, required this.textAr, required this.textEn});

  String text(String languageCode) => languageCode == 'ar' ? textAr : textEn;

  factory MealStep.fromJson(Map<String, dynamic> json) => MealStep(
        order: (json['order'] as num).toInt(),
        textAr: json['text_ar'] as String,
        textEn: json['text_en'] as String,
      );

  Map<String, dynamic> toJson() => {
        'order': order,
        'text_ar': textAr,
        'text_en': textEn,
      };
}

class MealIngredientRef {
  final String ingredientId;

  /// How much of this ingredient the recipe calls for — the amount the cook
  /// buys and puts in the kitchen, which is what the shopping list and the
  /// cost calculation use. Not necessarily the amount that ends up eaten:
  /// see [consumedFraction].
  final num quantity;
  final String unit;

  /// The fraction of [quantity] that actually ends up in the finished dish,
  /// in the range 0 < f <= 1. Defaults to 1.0, which is right for almost
  /// every ingredient — you eat all of the rice.
  ///
  /// It exists for cooking *media*: a deep-frying bath, where the recipe
  /// needs two cups of oil in the pot but the food only absorbs a fraction
  /// of it and the rest is poured off. Counting the whole bath as eaten
  /// inflated Ta'meya to 1304 kcal/serving, 74% of it from oil the diner
  /// never touches.
  ///
  /// Only nutrition honours this. Cost, the shopping list, and the recipe
  /// text all deliberately use the full [quantity] — you buy and pour the
  /// whole two cups regardless of how much of it you swallow. That
  /// asymmetry is the point of having a separate field rather than just
  /// writing a smaller [quantity].
  final double consumedFraction;

  /// Which of the ingredient's [Ingredient.nutritionVariants] to count, for a
  /// recipe that eats a different part of the ingredient than its base figures
  /// describe: a whole chicken's base figures are meat and skin, but a boiled
  /// recipe takes the skin off, so it asks for `skinless`. Null (almost
  /// always) uses the ingredient's own per-100g figures. Nutrition only: the
  /// ingredient id, so pantry matching, exclusions and the shopping list, is
  /// unchanged.
  final String? nutritionVariant;

  const MealIngredientRef({
    required this.ingredientId,
    required this.quantity,
    required this.unit,
    this.consumedFraction = 1.0,
    this.nutritionVariant,
  });

  factory MealIngredientRef.fromJson(Map<String, dynamic> json) => MealIngredientRef(
        ingredientId: json['ingredient_id'] as String,
        quantity: json['quantity'] as num,
        unit: json['unit'] as String,
        consumedFraction: (json['consumed_fraction'] as num?)?.toDouble() ?? 1.0,
        nutritionVariant: json['nutrition_variant'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'ingredient_id': ingredientId,
        'quantity': quantity,
        'unit': unit,
        if (consumedFraction != 1.0) 'consumed_fraction': consumedFraction,
        if (nutritionVariant != null) 'nutrition_variant': nutritionVariant,
      };
}

/// A recipe's nutrition, already divided down to one serving — the form
/// every UI (recipe screen, suitability scoring, planner totals) actually
/// wants. [RecipeNutritionCalculator] is what produces this from ingredient
/// data; nothing here is hand-entered per recipe.
class RecipeNutritionPerServing {
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double satFatGrams;
  final double fiberGrams;
  final double sugarGrams;
  final double sodiumMg;

  /// Approximate total serving weight in grams — informational context
  /// alongside the macro breakdown, not used in any calculation.
  final double servingSizeGrams;

  const RecipeNutritionPerServing({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.satFatGrams,
    required this.fiberGrams,
    required this.sugarGrams,
    required this.sodiumMg,
    required this.servingSizeGrams,
  });

  /// Scales every value by [servings] — e.g. 1.5 for a serving-and-a-half.
  /// Never mutates stored recipe data; this only ever produces a new,
  /// throwaway view of it for display.
  RecipeNutritionPerServing scaledBy(num servings) => RecipeNutritionPerServing(
        calories: calories * servings,
        proteinGrams: proteinGrams * servings,
        carbsGrams: carbsGrams * servings,
        fatGrams: fatGrams * servings,
        satFatGrams: satFatGrams * servings,
        fiberGrams: fiberGrams * servings,
        sugarGrams: sugarGrams * servings,
        sodiumMg: sodiumMg * servings,
        servingSizeGrams: servingSizeGrams * servings,
      );

  factory RecipeNutritionPerServing.fromJson(Map<String, dynamic> json) => RecipeNutritionPerServing(
        calories: (json['calories'] as num).toDouble(),
        proteinGrams: (json['protein_g'] as num).toDouble(),
        carbsGrams: (json['carbs_g'] as num).toDouble(),
        fatGrams: (json['fat_g'] as num).toDouble(),
        satFatGrams: (json['sat_fat_g'] as num).toDouble(),
        fiberGrams: (json['fiber_g'] as num).toDouble(),
        sugarGrams: (json['sugar_g'] as num).toDouble(),
        sodiumMg: (json['sodium_mg'] as num).toDouble(),
        servingSizeGrams: (json['serving_size_g'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein_g': proteinGrams,
        'carbs_g': carbsGrams,
        'fat_g': fatGrams,
        'sat_fat_g': satFatGrams,
        'fiber_g': fiberGrams,
        'sugar_g': sugarGrams,
        'sodium_mg': sodiumMg,
        'serving_size_g': servingSizeGrams,
      };
}

/// Estimated cost of one serving of a recipe, in EGP — derived from
/// ingredient prices by [calculateRecipeCost] the same way
/// [RecipeNutritionPerServing] is derived from ingredient nutrition (see
/// test/tool_compute_cost.dart for how the seed data gets this baked in).
class RecipeCostPerServing {
  final double egp;

  const RecipeCostPerServing({required this.egp});

  /// Scales by [servings] directly (e.g. 1.5 for a serving-and-a-half) —
  /// [egp] is already the cost of ONE serving, same convention as
  /// [RecipeNutritionPerServing.scaledBy].
  RecipeCostPerServing scaledBy(num servings) => RecipeCostPerServing(egp: egp * servings);

  factory RecipeCostPerServing.fromJson(Map<String, dynamic> json) =>
      RecipeCostPerServing(egp: (json['egp'] as num).toDouble());

  Map<String, dynamic> toJson() => {'egp': egp};
}

class Meal {
  final String id;
  final String nameAr;
  final String nameEn;
  final MealCategory category;

  /// The kitchen this dish comes from. [Cuisine.egyptian] unless the record
  /// says otherwise, which is what lets the original catalogue, saved plans
  /// and old caches keep working untouched.
  final Cuisine cuisine;
  final int prepTimeMin;
  final int cookTimeMin;
  final int servingsDefault;
  final List<MealStep> steps;
  final List<MealIngredientRef> ingredients;

  /// A one- or two-sentence hook shown in hover previews and at the top of
  /// the meal detail page. Defaults to '' for older cached data / test
  /// fixtures that predate this field — callers should fall back to the
  /// first step when empty rather than showing a blank line.
  final String descriptionAr;
  final String descriptionEn;

  /// Per-serving nutrition, derived from ingredient data by
  /// [RecipeNutritionCalculator] (see test/tool_compute_nutrition.dart for
  /// how the seed data gets this baked in) — null means never computed
  /// (older data / brand-new recipe pending a nutrition pass).
  final RecipeNutritionPerServing? nutritionPerServing;

  /// Allergen/dietary tags derived from this recipe's own ingredients —
  /// "contains X" is a union across ingredients, `isVegan`/`isVegetarian`
  /// are true only when *every* ingredient qualifies. See
  /// AllergenDerivationService — never hand-set from the recipe title or
  /// category.
  final IngredientTags tags;

  final String? nutritionSource;
  final NutritionReviewStatus nutritionStatus;
  final DateTime? nutritionReviewedDate;

  /// False when at least one ingredient lacked a unit conversion or
  /// nutrition value at calculation time — [nutritionPerServing] in that
  /// case is a partial sum, not a complete one, and the UI must say so
  /// rather than presenting it as final.
  final bool nutritionDataComplete;
  final List<String> nutritionMissingIngredientIds;

  /// Per-serving cost in EGP, derived from ingredient prices by
  /// [calculateRecipeCost] — null means never computed. Same
  /// completeness/provenance shape as the nutrition fields above, kept as
  /// its own axis rather than folded into them since cost and nutrition
  /// are independently sourced.
  final RecipeCostPerServing? costPerServing;
  final String? costSource;
  final NutritionReviewStatus costStatus;
  final bool costDataComplete;
  final List<String> costMissingIngredientIds;

  const Meal({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    this.cuisine = Cuisine.egyptian,
    required this.prepTimeMin,
    required this.cookTimeMin,
    required this.servingsDefault,
    required this.steps,
    required this.ingredients,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.nutritionPerServing,
    this.tags = const IngredientTags(),
    this.nutritionSource,
    this.nutritionStatus = NutritionReviewStatus.draft,
    this.nutritionReviewedDate,
    this.nutritionDataComplete = false,
    this.nutritionMissingIngredientIds = const [],
    this.costPerServing,
    this.costSource,
    this.costStatus = NutritionReviewStatus.draft,
    this.costDataComplete = false,
    this.costMissingIngredientIds = const [],
  });

  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;

  String description(String languageCode) => languageCode == 'ar' ? descriptionAr : descriptionEn;

  /// A copy with a different ingredient list and recalculated
  /// nutrition/tags — used only for client-side substitution previews
  /// (never persisted; stored recipe data is untouched). Every other field
  /// stays exactly as authored.
  Meal withIngredients(
    List<MealIngredientRef> ingredients, {
    RecipeNutritionPerServing? nutritionPerServing,
    bool? nutritionDataComplete,
    IngredientTags? tags,
    RecipeCostPerServing? costPerServing,
    bool? costDataComplete,
  }) =>
      Meal(
        id: id,
        nameAr: nameAr,
        nameEn: nameEn,
        category: category,
        cuisine: cuisine,
        prepTimeMin: prepTimeMin,
        cookTimeMin: cookTimeMin,
        servingsDefault: servingsDefault,
        steps: steps,
        ingredients: ingredients,
        descriptionAr: descriptionAr,
        descriptionEn: descriptionEn,
        nutritionPerServing: nutritionPerServing ?? this.nutritionPerServing,
        tags: tags ?? this.tags,
        nutritionSource: nutritionSource,
        nutritionStatus: nutritionStatus,
        nutritionReviewedDate: nutritionReviewedDate,
        nutritionDataComplete: nutritionDataComplete ?? this.nutritionDataComplete,
        nutritionMissingIngredientIds: nutritionMissingIngredientIds,
        costPerServing: costPerServing ?? this.costPerServing,
        costSource: costSource,
        costStatus: costStatus,
        costDataComplete: costDataComplete ?? this.costDataComplete,
        costMissingIngredientIds: costMissingIngredientIds,
      );

  factory Meal.fromJson(String id, Map<String, dynamic> json) => Meal(
        id: id,
        nameAr: json['name_ar'] as String,
        nameEn: json['name_en'] as String,
        category: mealCategoryFromId(json['category'] as String),
        cuisine: cuisineFromId(json['cuisine'] as String?),
        prepTimeMin: (json['prep_time_min'] as num).toInt(),
        cookTimeMin: (json['cook_time_min'] as num).toInt(),
        servingsDefault: (json['servings_default'] as num).toInt(),
        steps: ((json['steps'] as List<dynamic>? ?? const [])
                .map((e) => MealStep.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList()
              ..sort((a, b) => a.order.compareTo(b.order))),
        ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
            .map((e) => MealIngredientRef.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        descriptionAr: json['description_ar'] as String? ?? '',
        descriptionEn: json['description_en'] as String? ?? '',
        nutritionPerServing: json['nutrition_per_serving'] != null
            ? RecipeNutritionPerServing.fromJson(
                Map<String, dynamic>.from(json['nutrition_per_serving'] as Map),
              )
            : null,
        tags: IngredientTags.fromJson(
          json['tags'] != null ? Map<String, dynamic>.from(json['tags'] as Map) : null,
        ),
        nutritionSource: json['nutrition_source'] as String?,
        nutritionStatus: json['nutrition_status'] != null
            ? nutritionReviewStatusFromId(json['nutrition_status'] as String)
            : NutritionReviewStatus.draft,
        nutritionReviewedDate: json['nutrition_reviewed_date'] != null
            ? DateTime.tryParse(json['nutrition_reviewed_date'] as String)
            : null,
        nutritionDataComplete: json['nutrition_data_complete'] as bool? ?? false,
        nutritionMissingIngredientIds: (json['nutrition_missing_ingredient_ids'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(),
        costPerServing: json['cost_per_serving'] != null
            ? RecipeCostPerServing.fromJson(Map<String, dynamic>.from(json['cost_per_serving'] as Map))
            : null,
        costSource: json['cost_source'] as String?,
        costStatus: json['cost_status'] != null
            ? nutritionReviewStatusFromId(json['cost_status'] as String)
            : NutritionReviewStatus.draft,
        costDataComplete: json['cost_data_complete'] as bool? ?? false,
        costMissingIngredientIds: (json['cost_missing_ingredient_ids'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'name_ar': nameAr,
        'name_en': nameEn,
        'category': category.name,
        'cuisine': cuisine.name,
        'prep_time_min': prepTimeMin,
        'cook_time_min': cookTimeMin,
        'servings_default': servingsDefault,
        'steps': steps.map((s) => s.toJson()).toList(),
        'ingredients': ingredients.map((i) => i.toJson()).toList(),
        'description_ar': descriptionAr,
        'description_en': descriptionEn,
        if (nutritionPerServing != null) 'nutrition_per_serving': nutritionPerServing!.toJson(),
        'tags': tags.toJson(),
        'nutrition_source': nutritionSource,
        'nutrition_status': nutritionStatus.name,
        'nutrition_reviewed_date': nutritionReviewedDate?.toIso8601String(),
        'nutrition_data_complete': nutritionDataComplete,
        'nutrition_missing_ingredient_ids': nutritionMissingIngredientIds,
        if (costPerServing != null) 'cost_per_serving': costPerServing!.toJson(),
        'cost_source': costSource,
        'cost_status': costStatus.name,
        'cost_data_complete': costDataComplete,
        'cost_missing_ingredient_ids': costMissingIngredientIds,
      };

  static Meal fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) =>
      Meal.fromJson(snapshot.id, snapshot.data()!);

  static Map<String, dynamic> toFirestore(Meal meal, SetOptions? options) => meal.toJson();
}
