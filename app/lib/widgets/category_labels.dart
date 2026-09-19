import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/models/enums.dart';
import '../l10n/app_localizations.dart';

/// Each meal category gets its own accent color so the catalog reads with
/// some visual variety instead of one uniform block.
Color colorForMealCategory(MealCategory category) {
  switch (category) {
    case MealCategory.breakfast:
      return AppTheme.categoryBreakfast;
    case MealCategory.mainDish:
      return AppTheme.categoryMainDish;
    case MealCategory.side:
      return AppTheme.categorySide;
    case MealCategory.soupStew:
      return AppTheme.categorySoupStew;
    case MealCategory.dessert:
      return AppTheme.categoryDessert;
  }
}

IconData iconForMealCategory(MealCategory category) {
  switch (category) {
    case MealCategory.breakfast:
      return Icons.free_breakfast_outlined;
    case MealCategory.mainDish:
      return Icons.dinner_dining_outlined;
    case MealCategory.side:
      return Icons.rice_bowl_outlined;
    case MealCategory.soupStew:
      return Icons.soup_kitchen_outlined;
    case MealCategory.dessert:
      return Icons.icecream_outlined;
  }
}

String labelForMealCategory(AppLocalizations l10n, MealCategory category) {
  switch (category) {
    case MealCategory.breakfast:
      return l10n.categoryBreakfast;
    case MealCategory.mainDish:
      return l10n.categoryMainDish;
    case MealCategory.side:
      return l10n.categorySide;
    case MealCategory.soupStew:
      return l10n.categorySoupStew;
    case MealCategory.dessert:
      return l10n.categoryDessert;
  }
}

IconData iconForIngredientCategory(IngredientCategory category) {
  switch (category) {
    case IngredientCategory.produce:
      return Icons.eco;
    case IngredientCategory.meatPoultry:
      return Icons.kebab_dining;
    case IngredientCategory.fish:
      return Icons.set_meal;
    case IngredientCategory.dairy:
      return Icons.icecream_outlined;
    case IngredientCategory.pantry:
      return Icons.kitchen;
    case IngredientCategory.spice:
      return Icons.spa;
    case IngredientCategory.legume:
      return Icons.grain;
    case IngredientCategory.breadGrain:
      return Icons.bakery_dining;
  }
}

String labelForIngredientCategory(AppLocalizations l10n, IngredientCategory category) {
  switch (category) {
    case IngredientCategory.produce:
      return l10n.sectionProduce;
    case IngredientCategory.meatPoultry:
      return l10n.sectionMeatPoultry;
    case IngredientCategory.fish:
      return l10n.sectionFish;
    case IngredientCategory.dairy:
      return l10n.sectionDairy;
    case IngredientCategory.pantry:
      return l10n.sectionPantry;
    case IngredientCategory.spice:
      return l10n.sectionSpice;
    case IngredientCategory.legume:
      return l10n.sectionLegume;
    case IngredientCategory.breadGrain:
      return l10n.sectionBreadGrain;
  }
}

IconData iconForStoreCategory(StoreCategory category) {
  switch (category) {
    case StoreCategory.supermarket:
      return Icons.local_grocery_store;
    case StoreCategory.souk:
      return Icons.storefront;
    case StoreCategory.butcher:
      return Icons.kebab_dining;
    case StoreCategory.spiceShop:
      return Icons.spa;
    case StoreCategory.bakery:
      return Icons.bakery_dining;
    case StoreCategory.fishmonger:
      return Icons.set_meal;
  }
}

String labelForStoreCategory(AppLocalizations l10n, StoreCategory category) {
  switch (category) {
    case StoreCategory.supermarket:
      return l10n.storeCategorySupermarket;
    case StoreCategory.souk:
      return l10n.storeCategorySouk;
    case StoreCategory.butcher:
      return l10n.storeCategoryButcher;
    case StoreCategory.spiceShop:
      return l10n.storeCategorySpiceShop;
    case StoreCategory.bakery:
      return l10n.storeCategoryBakery;
    case StoreCategory.fishmonger:
      return l10n.storeCategoryFishmonger;
  }
}
