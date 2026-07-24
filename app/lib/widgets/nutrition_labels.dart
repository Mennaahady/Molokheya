import '../data/models/enums.dart';
import '../l10n/app_localizations.dart';

/// Enum-to-localized-label mapping for nutrition/dietary restrictions,
/// shared between the profile editor and anywhere else (e.g. "why this
/// meal fits you") that needs to display the same names.
String allergyLabel(AppLocalizations l10n, AllergyOrIntolerance a) => switch (a) {
      AllergyOrIntolerance.lactoseIntolerance => l10n.allergyLactoseIntolerance,
      AllergyOrIntolerance.milkAllergy => l10n.allergyMilkAllergy,
      AllergyOrIntolerance.eggAllergy => l10n.allergyEggAllergy,
      AllergyOrIntolerance.glutenAvoidance => l10n.allergyGlutenAvoidance,
      AllergyOrIntolerance.wheatAllergy => l10n.allergyWheatAllergy,
      AllergyOrIntolerance.peanutAllergy => l10n.allergyPeanutAllergy,
      AllergyOrIntolerance.treeNutAllergy => l10n.allergyTreeNutAllergy,
      AllergyOrIntolerance.sesameAllergy => l10n.allergySesameAllergy,
      AllergyOrIntolerance.soyAllergy => l10n.allergySoyAllergy,
      AllergyOrIntolerance.fishAllergy => l10n.allergyFishAllergy,
      AllergyOrIntolerance.shellfishAllergy => l10n.allergyShellfishAllergy,
    };

String preferenceLabel(AppLocalizations l10n, DietaryPreferenceKind k) => switch (k) {
      DietaryPreferenceKind.vegetarian => l10n.prefVegetarian,
      DietaryPreferenceKind.vegan => l10n.prefVegan,
      DietaryPreferenceKind.pescatarian => l10n.prefPescatarian,
      DietaryPreferenceKind.noRedMeat => l10n.prefNoRedMeat,
      DietaryPreferenceKind.noPoultry => l10n.prefNoPoultry,
      DietaryPreferenceKind.noSeafood => l10n.prefNoSeafood,
      DietaryPreferenceKind.lowFat => l10n.prefLowFat,
      DietaryPreferenceKind.lowSatFat => l10n.prefLowSatFat,
      DietaryPreferenceKind.lowSodium => l10n.prefLowSodium,
      DietaryPreferenceKind.lowSugar => l10n.prefLowSugar,
      DietaryPreferenceKind.highProtein => l10n.prefHighProtein,
      DietaryPreferenceKind.highFiber => l10n.prefHighFiber,
      DietaryPreferenceKind.lowerCarb => l10n.prefLowerCarb,
    };

String religiousLabel(AppLocalizations l10n, ReligiousOrIngredientPreference p) => switch (p) {
      ReligiousOrIngredientPreference.halalOnly => l10n.religHalalOnly,
      ReligiousOrIngredientPreference.noPork => l10n.religNoPork,
      ReligiousOrIngredientPreference.syamiFasting => l10n.religSyamiFasting,
    };

String activityLevelLabel(AppLocalizations l10n, ActivityLevel level) => switch (level) {
      ActivityLevel.sedentary => l10n.activitySedentary,
      ActivityLevel.lightlyActive => l10n.activityLightlyActive,
      ActivityLevel.moderatelyActive => l10n.activityModeratelyActive,
      ActivityLevel.veryActive => l10n.activityVeryActive,
      ActivityLevel.extremelyActive => l10n.activityExtremelyActive,
    };

String activityLevelDescription(AppLocalizations l10n, ActivityLevel level) => switch (level) {
      ActivityLevel.sedentary => l10n.activitySedentaryDesc,
      ActivityLevel.lightlyActive => l10n.activityLightlyActiveDesc,
      ActivityLevel.moderatelyActive => l10n.activityModeratelyActiveDesc,
      ActivityLevel.veryActive => l10n.activityVeryActiveDesc,
      ActivityLevel.extremelyActive => l10n.activityExtremelyActiveDesc,
    };

String nutritionGoalLabel(AppLocalizations l10n, NutritionGoal goal) => switch (goal) {
      NutritionGoal.maintain => l10n.goalMaintain,
      NutritionGoal.loseGradually => l10n.goalLoseGradually,
      NutritionGoal.gainGradually => l10n.goalGainGradually,
      NutritionGoal.custom => l10n.goalCustom,
    };
