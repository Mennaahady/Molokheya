import 'package:cloud_firestore/cloud_firestore.dart';

import 'enums.dart';

/// Nutrition per 100g of the ingredient in its typical recipe form (e.g.
/// raw/dried, matching how recipes measure it) — the base unit every
/// recipe-level nutrition total is derived from. All fields are plain
/// numbers, never formatted strings, so they can be summed/scaled safely.
class IngredientNutritionPer100g {
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double satFatGrams;
  final double fiberGrams;
  final double sugarGrams;
  final double sodiumMg;

  const IngredientNutritionPer100g({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.satFatGrams,
    required this.fiberGrams,
    required this.sugarGrams,
    required this.sodiumMg,
  });

  factory IngredientNutritionPer100g.fromJson(Map<String, dynamic> json) => IngredientNutritionPer100g(
        calories: (json['calories'] as num).toDouble(),
        proteinGrams: (json['protein_g'] as num).toDouble(),
        carbsGrams: (json['carbs_g'] as num).toDouble(),
        fatGrams: (json['fat_g'] as num).toDouble(),
        satFatGrams: (json['sat_fat_g'] as num).toDouble(),
        fiberGrams: (json['fiber_g'] as num).toDouble(),
        sugarGrams: (json['sugar_g'] as num).toDouble(),
        sodiumMg: (json['sodium_mg'] as num).toDouble(),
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
      };
}

/// Explicit allergen/dietary flags for one ingredient. Every field defaults
/// to the *safe-to-assume* value when data is missing (allergen flags
/// default false only because [Ingredient.tags] itself defaults to "not yet
/// reviewed" status — see [Ingredient.nutritionStatus] — so the UI never
/// presents an unreviewed ingredient's tags as a settled allergen-free
/// claim). `isVegan`/`isVegetarian`/`isHalal` default true since most plain
/// Egyptian pantry/produce ingredients are; meat, dairy, egg, and honey
/// entries explicitly set them false in the seed data.
class IngredientTags {
  final bool containsMilk;
  final bool containsLactose;
  final bool containsGluten;
  final bool containsWheat;
  final bool containsEgg;
  final bool containsSesame;
  final bool containsPeanuts;
  final bool containsTreeNuts;
  final bool containsSoy;
  final bool containsFish;
  final bool containsShellfish;
  final bool containsRedMeat;
  final bool containsPoultry;
  final bool containsAlcohol;
  final bool containsPork;
  final bool isVegan;
  final bool isVegetarian;
  final bool isHalal;

  const IngredientTags({
    this.containsMilk = false,
    this.containsLactose = false,
    this.containsGluten = false,
    this.containsWheat = false,
    this.containsEgg = false,
    this.containsSesame = false,
    this.containsPeanuts = false,
    this.containsTreeNuts = false,
    this.containsSoy = false,
    this.containsFish = false,
    this.containsShellfish = false,
    this.containsRedMeat = false,
    this.containsPoultry = false,
    this.containsAlcohol = false,
    this.containsPork = false,
    this.isVegan = true,
    this.isVegetarian = true,
    this.isHalal = true,
  });

  factory IngredientTags.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const IngredientTags();
    return IngredientTags(
      containsMilk: json['contains_milk'] as bool? ?? false,
      containsLactose: json['contains_lactose'] as bool? ?? false,
      containsGluten: json['contains_gluten'] as bool? ?? false,
      containsWheat: json['contains_wheat'] as bool? ?? false,
      containsEgg: json['contains_egg'] as bool? ?? false,
      containsSesame: json['contains_sesame'] as bool? ?? false,
      containsPeanuts: json['contains_peanuts'] as bool? ?? false,
      containsTreeNuts: json['contains_tree_nuts'] as bool? ?? false,
      containsSoy: json['contains_soy'] as bool? ?? false,
      containsFish: json['contains_fish'] as bool? ?? false,
      containsShellfish: json['contains_shellfish'] as bool? ?? false,
      containsRedMeat: json['contains_red_meat'] as bool? ?? false,
      containsPoultry: json['contains_poultry'] as bool? ?? false,
      containsAlcohol: json['contains_alcohol'] as bool? ?? false,
      containsPork: json['contains_pork'] as bool? ?? false,
      isVegan: json['is_vegan'] as bool? ?? true,
      isVegetarian: json['is_vegetarian'] as bool? ?? true,
      isHalal: json['is_halal'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'contains_milk': containsMilk,
        'contains_lactose': containsLactose,
        'contains_gluten': containsGluten,
        'contains_wheat': containsWheat,
        'contains_egg': containsEgg,
        'contains_sesame': containsSesame,
        'contains_peanuts': containsPeanuts,
        'contains_tree_nuts': containsTreeNuts,
        'contains_soy': containsSoy,
        'contains_fish': containsFish,
        'contains_shellfish': containsShellfish,
        'contains_red_meat': containsRedMeat,
        'contains_poultry': containsPoultry,
        'contains_alcohol': containsAlcohol,
        'contains_pork': containsPork,
        'is_vegan': isVegan,
        'is_vegetarian': isVegetarian,
        'is_halal': isHalal,
      };
}

class Ingredient {
  final String id;
  final String nameAr;
  final String nameEn;
  final IngredientCategory category;
  final String defaultUnit;
  final UnitType unitType;
  final List<String> commonStoreTypeIds;

  /// Grams for ONE of the given unit, specific to this ingredient (e.g.
  /// `{'cup': 195}` for rice vs `{'cup': 218}` for oil) — never a universal
  /// per-unit constant. Only populated for units that are genuinely
  /// ingredient-dependent; `g`/`kg` never need an entry here (see
  /// UnitConversionService, which handles those generically). Missing from
  /// this map means "no conversion on file", not "zero".
  final Map<String, double> gramsPerUnit;

  final IngredientNutritionPer100g? nutritionPer100g;

  /// Other per-100g figures for the same ingredient, picked by a recipe line's
  /// [MealIngredientRef.nutritionVariant] (e.g. `skinless` for a whole chicken
  /// whose base figures include the skin). Empty for nearly every ingredient.
  final Map<String, IngredientNutritionPer100g> nutritionVariants;
  final IngredientTags tags;

  /// Free-text provenance (e.g. "standard_reference_estimate",
  /// "usda_fooddata_central") — always present once [nutritionPer100g] is,
  /// so every value can be traced back to where it came from.
  final String? nutritionSource;
  final NutritionReviewStatus nutritionStatus;
  final DateTime? nutritionReviewedDate;

  /// EGP per 100g in the same recipe-usable form [nutritionPer100g] uses.
  /// Currently hand-estimated retail prices (see [priceSource]), not live
  /// or scraped — editable later without touching any calculation code.
  final double? priceEgpPer100g;
  final String? priceSource;
  final NutritionReviewStatus priceStatus;
  final DateTime? priceReviewedDate;

  const Ingredient({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.defaultUnit,
    required this.unitType,
    required this.commonStoreTypeIds,
    this.gramsPerUnit = const {},
    this.nutritionPer100g,
    this.nutritionVariants = const {},
    this.tags = const IngredientTags(),
    this.nutritionSource,
    this.nutritionStatus = NutritionReviewStatus.draft,
    this.nutritionReviewedDate,
    this.priceEgpPer100g,
    this.priceSource,
    this.priceStatus = NutritionReviewStatus.draft,
    this.priceReviewedDate,
  });

  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;

  factory Ingredient.fromJson(String id, Map<String, dynamic> json) => Ingredient(
        id: id,
        nameAr: json['name_ar'] as String,
        nameEn: json['name_en'] as String,
        category: ingredientCategoryFromId(json['category'] as String),
        defaultUnit: json['default_unit'] as String,
        unitType: unitTypeFromId(json['unit_type'] as String),
        commonStoreTypeIds: (json['common_store_type_ids'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(),
        gramsPerUnit: (json['grams_per_unit'] as Map<String, dynamic>? ?? const {})
            .map((unit, grams) => MapEntry(unit, (grams as num).toDouble())),
        nutritionPer100g: json['nutrition_per_100g'] != null
            ? IngredientNutritionPer100g.fromJson(
                Map<String, dynamic>.from(json['nutrition_per_100g'] as Map),
              )
            : null,
        nutritionVariants: (json['nutrition_variants'] as Map<String, dynamic>? ?? const {}).map(
          (name, values) => MapEntry(
            name,
            IngredientNutritionPer100g.fromJson(Map<String, dynamic>.from(values as Map)),
          ),
        ),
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
        priceEgpPer100g: (json['price_egp_per_100g'] as num?)?.toDouble(),
        priceSource: json['price_source'] as String?,
        priceStatus: json['price_status'] != null
            ? nutritionReviewStatusFromId(json['price_status'] as String)
            : NutritionReviewStatus.draft,
        priceReviewedDate: json['price_reviewed_date'] != null
            ? DateTime.tryParse(json['price_reviewed_date'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'name_ar': nameAr,
        'name_en': nameEn,
        'category': category.name,
        'default_unit': defaultUnit,
        'unit_type': unitType.name,
        'common_store_type_ids': commonStoreTypeIds,
        'grams_per_unit': gramsPerUnit,
        if (nutritionPer100g != null) 'nutrition_per_100g': nutritionPer100g!.toJson(),
        if (nutritionVariants.isNotEmpty)
          'nutrition_variants': nutritionVariants.map((name, values) => MapEntry(name, values.toJson())),
        'tags': tags.toJson(),
        'nutrition_source': nutritionSource,
        'nutrition_status': nutritionStatus.name,
        'nutrition_reviewed_date': nutritionReviewedDate?.toIso8601String(),
        if (priceEgpPer100g != null) 'price_egp_per_100g': priceEgpPer100g,
        'price_source': priceSource,
        'price_status': priceStatus.name,
        'price_reviewed_date': priceReviewedDate?.toIso8601String(),
      };

  static Ingredient fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) =>
      Ingredient.fromJson(snapshot.id, snapshot.data()!);

  static Map<String, dynamic> toFirestore(Ingredient ingredient, SetOptions? options) =>
      ingredient.toJson();
}
