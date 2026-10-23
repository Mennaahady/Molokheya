enum MealCategory { breakfast, mainDish, side, soupStew, dessert }

/// Which kitchen a dish belongs to. The Egyptian catalogue is [egyptian] by
/// definition, and the 40 International Kitchens dishes carry one of the
/// other four. A dish that arrives with no cuisine (every record in the
/// original `meals` collection) is Egyptian, so old data needs no migration.
enum Cuisine { egyptian, italian, mexican, asian, lebanese }

Cuisine cuisineFromId(String? id) => Cuisine.values.firstWhere(
      (c) => c.name == id,
      orElse: () => Cuisine.egyptian,
    );

enum IngredientCategory {
  produce,
  meatPoultry,
  fish,
  dairy,
  pantry,
  spice,
  legume,
  breadGrain,
}

enum StoreCategory { supermarket, souk, butcher, spiceShop, bakery, fishmonger }

enum UnitType { count, weight, volume }

/// PAL (physical activity level) multiplier tiers used to scale resting
/// metabolic rate into total daily energy expenditure — see
/// `NutritionConstants.activityFactors` for the actual multiplier values.
enum ActivityLevel { sedentary, lightlyActive, moderatelyActive, veryActive, extremelyActive }

/// Only ever used to select which Mifflin–St Jeor formula variant applies —
/// never surfaced as a health/identity attribute anywhere else.
enum BiologicalSex { male, female }

/// A user's single selected goal. `custom` means "I'll set my own daily
/// targets" — see [NutritionProfile.manualTargets].
enum NutritionGoal { maintain, loseGradually, gainGradually, custom }

/// How confident the app is in a piece of nutrition data — surfaced to
/// users as "awaiting review" rather than silently presented as fact.
/// `draft` → `calculated` → `reviewed` → `verified`, in increasing
/// confidence; nothing in this codebase is auto-promoted past `calculated`.
enum NutritionReviewStatus { draft, calculated, reviewed, verified }

/// Kept as separate options from allergies (below) intentionally: lactose
/// intolerance and a true milk allergy are medically different things and
/// shouldn't be merged into one checkbox.
enum AllergyOrIntolerance {
  lactoseIntolerance,
  milkAllergy,
  eggAllergy,
  glutenAvoidance,
  wheatAllergy,
  peanutAllergy,
  treeNutAllergy,
  sesameAllergy,
  soyAllergy,
  fishAllergy,
  shellfishAllergy,
}

enum DietaryPreferenceKind {
  vegetarian,
  vegan,
  pescatarian,
  noRedMeat,
  noPoultry,
  noSeafood,
  lowFat,
  lowSatFat,
  lowSodium,
  lowSugar,
  highProtein,
  highFiber,
  lowerCarb,
}

/// [syamiFasting] is the Coptic Orthodox fasting diet observed by many
/// Egyptian Christians during fasting periods (over half the calendar
/// year) — no meat, poultry, fish, dairy, or eggs. Functionally the same
/// hard constraint as a strict vegan preference, so it's checked against
/// the same [IngredientTags.isVegan] flag rather than duplicating that
/// logic under a new tag.
enum ReligiousOrIngredientPreference { halalOnly, noPork, syamiFasting }

/// The period a user's optional budget amount applies to — converted to a
/// per-day EGP ceiling for plan generation (see weekly_plan_budget_service.dart).
enum BudgetPeriod { perMeal, perDay, perWeek, perMonth }

MealCategory mealCategoryFromId(String id) => MealCategory.values.firstWhere(
      (c) => c.name == id,
      orElse: () => MealCategory.mainDish,
    );

IngredientCategory ingredientCategoryFromId(String id) =>
    IngredientCategory.values.firstWhere(
      (c) => c.name == id,
      orElse: () => IngredientCategory.pantry,
    );

StoreCategory storeCategoryFromId(String id) => StoreCategory.values.firstWhere(
      (c) => c.name == id,
      orElse: () => StoreCategory.supermarket,
    );

UnitType unitTypeFromId(String id) => UnitType.values.firstWhere(
      (c) => c.name == id,
      orElse: () => UnitType.count,
    );

ActivityLevel activityLevelFromId(String id) => ActivityLevel.values.firstWhere(
      (c) => c.name == id,
      orElse: () => ActivityLevel.sedentary,
    );

BiologicalSex biologicalSexFromId(String id) => BiologicalSex.values.firstWhere(
      (c) => c.name == id,
      orElse: () => BiologicalSex.female,
    );

NutritionGoal nutritionGoalFromId(String id) => NutritionGoal.values.firstWhere(
      (c) => c.name == id,
      orElse: () => NutritionGoal.maintain,
    );

NutritionReviewStatus nutritionReviewStatusFromId(String id) => NutritionReviewStatus.values.firstWhere(
      (c) => c.name == id,
      orElse: () => NutritionReviewStatus.draft,
    );

BudgetPeriod budgetPeriodFromId(String id) => BudgetPeriod.values.firstWhere(
      (p) => p.name == id,
      orElse: () => BudgetPeriod.perDay,
    );
