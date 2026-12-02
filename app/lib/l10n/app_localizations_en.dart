// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Molokheya';

  @override
  String get tabHome => 'Meals';

  @override
  String get tabPlanner => 'Planner';

  @override
  String get tabShoppingList => 'Shopping';

  @override
  String get tabFind => 'Find';

  @override
  String get tabNutrition => 'Profile';

  @override
  String get nutritionHubTitle => 'My Nutrition';

  @override
  String get tabMolokheyaPlus => 'Molokheya+';

  @override
  String get favoriteCta => 'Favorite';

  @override
  String get unfavoriteCta => 'Remove from favorites';

  @override
  String get favoritesTitle => 'My Favorites';

  @override
  String get emptyFavoritesMessage =>
      'No favorites yet. Tap the heart on any meal to save it here.';

  @override
  String get onboardingHeadline => 'Molokheya';

  @override
  String get onboardingSubtitle =>
      'Plan your week with classic Egyptian meals.';

  @override
  String get featuredMealsTitle => 'Can\'t decide?';

  @override
  String get featuredMealsSubtitle => 'We\'ll pick a dish that fits you.';

  @override
  String get browseByCategoryTitle => 'Browse by Category';

  @override
  String get searchMealsHint => 'Search anything…';

  @override
  String get noMealSearchResults => 'No meals match your search.';

  @override
  String get noAnythingSearchResults =>
      'Nothing matches your search. Try a dish, an ingredient or a kitchen.';

  @override
  String get heroSubtitle => 'Plan it. Cook it. Find what you\'re missing.';

  @override
  String get heroPhrase1 => 'What are we cooking today?';

  @override
  String get heroPhrase2 => 'Hungry? We have a plan.';

  @override
  String get heroPhrase3 => 'Your week, deliciously planned.';

  @override
  String get heroPhrase4 => 'Good food doesn\'t need to be complicated.';

  @override
  String get heroPhrase5 => 'From our kitchen to yours.';

  @override
  String get heroPhrase6 => 'Cook Egyptian. Eat happy.';

  @override
  String get heroPhrase7 => 'Not sure what to cook? We are.';

  @override
  String get heroPhrase8 => 'Less thinking. More eating.';

  @override
  String get heroPhrase9 => 'Your next favorite meal is right here.';

  @override
  String get heroPhrase10 => 'Open the fridge. We\'ll handle the rest.';

  @override
  String get forYouTodayTitle => 'For You Today';

  @override
  String suggestionMissingIngredientsTitle(String meal, String day) {
    return 'You planned $meal for $day.';
  }

  @override
  String suggestionMissingIngredientsSubtitleOne(String first) {
    return 'You\'re missing $first.';
  }

  @override
  String suggestionMissingIngredientsSubtitleTwo(String first, String second) {
    return 'You\'re missing $first and $second.';
  }

  @override
  String suggestionMissingIngredientsSubtitleMany(int count) {
    return 'You\'re missing $count ingredients.';
  }

  @override
  String get suggestionFindIngredientsCta => 'Find ingredients';

  @override
  String suggestionNearRecipeTitle(int count, String meal) {
    return 'You\'re only $count ingredients away from $meal.';
  }

  @override
  String get suggestionNearRecipeSubtitle =>
      'Find what you\'re missing and start cooking.';

  @override
  String get suggestionFridayTitle => 'Friday calls for something special';

  @override
  String get suggestionFridaySubtitle => 'A meal made for the whole family.';

  @override
  String get suggestionFridayCta => 'See Friday favorites';

  @override
  String get suggestionEveningTitle =>
      'It\'s getting late. Dinner in 20 minutes?';

  @override
  String get suggestionEveningSubtitle => 'Let\'s find you something quick.';

  @override
  String get suggestionEveningCta => 'Show me';

  @override
  String get suggestionPantryTitle =>
      'Got eggs, basterma and bread? Dinner solved.';

  @override
  String get suggestionPantrySubtitle => 'Turn what you have into a meal.';

  @override
  String get suggestionPantryCta => 'Start cooking';

  @override
  String get suggestionWeatherTitle =>
      'It\'s hot today. Let\'s keep cooking light.';

  @override
  String get suggestionWeatherSubtitle => 'Try something fresh and quick.';

  @override
  String get suggestionWeatherCta => 'See light meals';

  @override
  String get suggestionDiscoveryTitle => 'Not sure what to cook today?';

  @override
  String get suggestionDiscoverySubtitle =>
      'Here\'s something delicious to try.';

  @override
  String get suggestionDiscoveryCta => 'Explore';

  @override
  String get yourWeekTitle => 'Your Week';

  @override
  String get yourWeekEmptyTitle => 'Your week is looking a little hungry';

  @override
  String get yourWeekEmptySubtitle =>
      'Plan your meals and let Molokheya do the thinking.';

  @override
  String get yourWeekPlanCta => 'Plan my week';

  @override
  String get yourWeekViewPlannerCta => 'View Planner';

  @override
  String get whatCanICookTitle => 'What can I cook?';

  @override
  String get whatCanICookSubtitle =>
      'Tell us what you have. We\'ll find the meal.';

  @override
  String get whatCanICookCta => 'Choose ingredients';

  @override
  String get whatCanICookInstructions =>
      'Select what you have, and we\'ll show meals you can make.';

  @override
  String get whatCanICookEmptyResults =>
      'No matching meals yet. Try selecting a few more ingredients.';

  @override
  String get whatCanICookNoSelection =>
      'Pick some ingredients to see meals you can make.';

  @override
  String get surpriseRevealTitle => 'Tonight\'s pick';

  @override
  String get surpriseViewMealCta => 'Let\'s cook it';

  @override
  String get surpriseNoMatchMessage =>
      'Nothing here fits your profile. Try another category.';

  @override
  String get rouletteSpinCta => 'Surprise me';

  @override
  String get rouletteSpinningLabel => 'Picking';

  @override
  String get rouletteSpinAgainCta => 'Spin again';

  @override
  String get rouletteAnyCategory => 'Anything';

  @override
  String get rouletteAnyPrice => 'Any price';

  @override
  String rouletteUnderPrice(String amount) {
    return 'Under $amount a serving';
  }

  @override
  String get rouletteBudgetTooltip => 'Cap the price per serving';

  @override
  String get rouletteReasonNeverCooked => 'You haven\'t made this one yet';

  @override
  String rouletteReasonNotCookedInAWhile(int weeks) {
    return 'You haven\'t made this in $weeks weeks';
  }

  @override
  String rouletteReasonRatedHighly(int stars) {
    return 'You rated this $stars stars';
  }

  @override
  String get rouletteReasonFavorite => 'One of your favorites';

  @override
  String rouletteReasonCheap(String cost) {
    return '$cost a serving';
  }

  @override
  String rouletteNoMatchForBudget(String amount) {
    return 'Nothing here under $amount. Try a higher cap.';
  }

  @override
  String get whatCanICookReadyBadge => 'Ready to cook';

  @override
  String whatCanICookMissingBadge(int count) {
    return '$count missing';
  }

  @override
  String get chooseLanguage => 'Choose your language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get continueButton => 'Continue';

  @override
  String get searchTooltip => 'Search ingredients';

  @override
  String get authSignInTitle => 'Sign In';

  @override
  String get authSignUpTitle => 'Create Account';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authConfirmPasswordLabel => 'Confirm password';

  @override
  String get authSignInButton => 'Sign In';

  @override
  String get authSignUpButton => 'Create Account';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authContinueWithApple => 'Continue with Apple';

  @override
  String get authOrDivider => 'or';

  @override
  String get authNoAccountPrompt => 'Don\'t have an account? Sign up';

  @override
  String get authHaveAccountPrompt => 'Already have an account? Sign in';

  @override
  String get authPasswordMismatch => 'Passwords don\'t match';

  @override
  String get authInvalidEmail => 'Please enter a valid email address';

  @override
  String get authPasswordTooShort => 'Password must be at least 8 characters';

  @override
  String get authPasswordNeedsLetterAndNumber =>
      'Password must include a letter and a number';

  @override
  String get authAcceptTermsLead => 'I agree to the';

  @override
  String get authTermsLink => 'Terms of Service';

  @override
  String get authAcceptTermsAnd => 'and the';

  @override
  String get authPrivacyLink => 'Privacy Policy';

  @override
  String get authMustAcceptTerms =>
      'Please accept the Terms and the Privacy Policy to create an account';

  @override
  String get settingsDeleteAccount => 'Delete my account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This erases your plan, shopping list, favourites, cooked log, nutrition profile and progress, along with the account itself. It cannot be undone, and an active Molokheya+ subscription is not cancelled by it: cancel that in Google Play or the App Store first, or you will keep being charged.';

  @override
  String get deleteAccountConfirmHint => 'Type DELETE to confirm';

  @override
  String get deleteAccountConfirmWord => 'DELETE';

  @override
  String get deleteAccountCta => 'Delete account';

  @override
  String get deleteAccountNeedsRecentLogin =>
      'For your security, sign out and sign back in, then try again.';

  @override
  String deleteAccountFailed(Object message) {
    return 'Could not delete the account: $message';
  }

  @override
  String get portionsSaveThisMeal => 'Save for this meal';

  @override
  String get portionsSaveAllMeals => 'Save for all meals';

  @override
  String portionsSavedThisMeal(Object count) {
    return 'This recipe will open at $count from now on.';
  }

  @override
  String portionsSavedAllMeals(Object count) {
    return 'Recipes will open at $count from now on.';
  }

  @override
  String waitlistRewardGranted(Object count) {
    return 'You joined the waitlist, so $count days of Molokheya+ are on your account.';
  }

  @override
  String get legalContactCta => 'Contact us';

  @override
  String get authMarketingOptIn =>
      'Send me occasional emails about new recipes and features. Optional, and you can stop any time.';

  @override
  String authGenericError(String message) {
    return 'Something went wrong: $message';
  }

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String settingsSignedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get emptyMealsMessage =>
      'No meals yet. Once the catalog is seeded, they\'ll show up here.';

  @override
  String get seeMore => 'See more';

  @override
  String get seeLess => 'See less';

  @override
  String get categoryBreakfast => 'Breakfast';

  @override
  String get categoryMainDish => 'Main Dish';

  @override
  String get categorySide => 'Side';

  @override
  String get categorySoupStew => 'Soup & Stew';

  @override
  String get categoryDessert => 'Dessert';

  @override
  String prepTimeMinutes(int minutes) {
    return '$minutes min prep';
  }

  @override
  String cookTimeMinutes(int minutes) {
    return '$minutes min cook';
  }

  @override
  String get servingsLabel => 'Servings';

  @override
  String get ingredientsHeading => 'Ingredients';

  @override
  String get stepsHeading => 'Steps';

  @override
  String get viewFullRecipeCta => 'View full recipe';

  @override
  String get addToPlanButton => 'Add to weekly plan';

  @override
  String get chooseDayTitle => 'Add to which day?';

  @override
  String get clearDay => 'Clear this day';

  @override
  String mealAddedToDay(String day) {
    return 'Added to $day';
  }

  @override
  String get planTitle => 'This Week';

  @override
  String get tapToChoose => 'Tap to choose a meal';

  @override
  String get addMealToDay => 'Add a meal';

  @override
  String get chooseCategoryPrompt => 'Pick a category';

  @override
  String get generateShoppingListButton => 'Generate shopping list';

  @override
  String get selectAllDaysLabel => 'All days';

  @override
  String get selectAllDaysHint =>
      'Uncheck a day to leave it out of the shopping list.';

  @override
  String get emptyPlanMessage => 'No meals planned yet. Tap a day to add one.';

  @override
  String get autoManagedPlanBanner =>
      'Auto-planned for you every week from your Egyptian Diet profile. Edit your profile to change what shows up.';

  @override
  String get premiumNoPlanYetMessage =>
      'Create your Egyptian Diet profile to get a personalized weekly plan, automatically.';

  @override
  String get regeneratePlanTooltip => 'Regenerate this week\'s plan';

  @override
  String get noSuitableMealForDayMessage =>
      'No meal matched your profile for this day.';

  @override
  String get rerollMealTooltip => 'Pick something different';

  @override
  String get changeMealCta => 'Change';

  @override
  String get noAlternativeMealMessage =>
      'No other meal fits your profile here right now.';

  @override
  String get shoppingListTitle => 'Shopping List';

  @override
  String get addItemButton => 'Add item';

  @override
  String get addItemDialogTitle => 'Add an item';

  @override
  String get addItemHint => 'e.g. Paper towels';

  @override
  String get shareListButton => 'Share';

  @override
  String get emptyShoppingListMessage =>
      'Your shopping list is empty. Generate it from your weekly plan.';

  @override
  String get removeItem => 'Remove';

  @override
  String get shoppingListEstimatedTotalLabel => 'Estimated total';

  @override
  String get shoppingListTotalCaption =>
      'ingredients on this list, at the servings set per dish';

  @override
  String get shoppingListCostIncomplete =>
      'Some items don\'t have a price yet, so this total is a partial estimate.';

  @override
  String get searchIngredientTitle => 'Find an ingredient';

  @override
  String get searchIngredientHint => 'Search for an ingredient…';

  @override
  String get usuallyAvailableAt => 'Usually available at';

  @override
  String get noIngredientResults => 'No ingredients found.';

  @override
  String get searchStartPrompt =>
      'Start typing to find an ingredient and where to buy it.';

  @override
  String get openInMaps => 'Open in Maps';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSectionTitle => 'Language';

  @override
  String get aboutSectionTitle => 'About';

  @override
  String get aboutBody =>
      'Molokheya helps you plan a week of classic Egyptian meals and turns your plan into a shopping list automatically, so you\'re never standing in the kitchen wondering what\'s for dinner or what you\'re missing.';

  @override
  String get aboutBodyPremium =>
      'With Molokheya+, it goes further: tell us your goals and we build a personalized weekly nutrition plan with exact calories, macros, and portions for every meal, and keep it up to date as your needs change.';

  @override
  String get aboutBodyPrivacy =>
      'Every recipe is real home-style Egyptian cooking, never AI-generated. Your profile and progress data stay private to your account. The optional assistant is the one exception: see the Privacy Policy.';

  @override
  String get daySat => 'Saturday';

  @override
  String get daySun => 'Sunday';

  @override
  String get dayMon => 'Monday';

  @override
  String get dayTue => 'Tuesday';

  @override
  String get dayWed => 'Wednesday';

  @override
  String get dayThu => 'Thursday';

  @override
  String get dayFri => 'Friday';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get doneButton => 'Done';

  @override
  String get storeCategorySupermarket => 'Supermarket';

  @override
  String get storeCategorySouk => 'Local Souk / Greengrocer';

  @override
  String get storeCategoryButcher => 'Butcher';

  @override
  String get storeCategorySpiceShop => 'Spice Shop';

  @override
  String get storeCategoryBakery => 'Bakery';

  @override
  String get storeCategoryFishmonger => 'Fishmonger';

  @override
  String get sectionProduce => 'Produce';

  @override
  String get sectionMeatPoultry => 'Meat & Poultry';

  @override
  String get sectionFish => 'Fish';

  @override
  String get sectionDairy => 'Dairy';

  @override
  String get sectionPantry => 'Pantry';

  @override
  String get sectionSpice => 'Spices';

  @override
  String get sectionLegume => 'Legumes & Dried Beans';

  @override
  String get sectionBreadGrain => 'Bread & Grains';

  @override
  String get sectionOther => 'Other';

  @override
  String get addSheetHiddenNote =>
      'Meals that clash with your profile are hidden.';

  @override
  String get addSheetFitsDay => 'fits today\'s target';

  @override
  String get addSheetOverDay => 'over today\'s target';

  @override
  String addSheetRemainingCalories(String amount) {
    return '$amount left for today';
  }

  @override
  String addSheetOverCalories(String amount) {
    return '$amount over today\'s target';
  }

  @override
  String get shoppingListViewByMeal => 'By meal';

  @override
  String get shoppingListViewCombined => 'Combined';

  @override
  String shoppingListUsedInMeals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'for $count meals',
      one: 'for 1 meal',
    );
    return '$_temp0';
  }

  @override
  String get progressSaveFailed =>
      'Couldn\'t save this entry. Please try again.';

  @override
  String progressWaistRangeError(int min, int max) {
    return 'Enter a waist between $min and $max cm';
  }

  @override
  String progressBodyFatRangeError(int min, int max) {
    return 'Enter body fat between $min% and $max%';
  }

  @override
  String get nutritionProfileTitle => 'My Nutrition Profile';

  @override
  String get nutritionCreateCta => 'Create My Nutrition Profile';

  @override
  String get nutritionEditCta => 'Edit Profile';

  @override
  String get viewProgressTooltip => 'View progress';

  @override
  String get nutritionResetCta => 'Reset Profile';

  @override
  String get nutritionDeleteCta => 'Delete Nutrition Profile';

  @override
  String get nutritionDeleteConfirmMessage =>
      'This will delete your nutrition profile. Your saved recipes and weekly plan will not be affected.';

  @override
  String get nutritionSaveCta => 'Save Profile';

  @override
  String get nutritionSectionBasicInfo => 'Basic Information';

  @override
  String get nutritionAge => 'Age';

  @override
  String get nutritionHeightCm => 'Height (cm)';

  @override
  String get nutritionCurrentWeightKg => 'Current weight (kg)';

  @override
  String get nutritionTargetWeightKg => 'Target weight (kg, optional)';

  @override
  String get nutritionFieldRequired => 'Required';

  @override
  String nutritionAgeRangeError(int min, int max) {
    return 'Enter an age between $min and $max';
  }

  @override
  String nutritionHeightRangeError(int min, int max) {
    return 'Enter a height between $min and $max cm';
  }

  @override
  String nutritionWeightRangeError(int min, int max) {
    return 'Enter a weight between $min and $max kg';
  }

  @override
  String get nutritionSex => 'Biological sex';

  @override
  String get nutritionSexNote => 'Used only for calorie calculations';

  @override
  String get nutritionSexMale => 'Male';

  @override
  String get nutritionSexFemale => 'Female';

  @override
  String get nutritionActivityLevelTitle => 'Activity Level';

  @override
  String get activitySedentary => 'Sedentary';

  @override
  String get activitySedentaryDesc => 'Little or no exercise, a desk job';

  @override
  String get activityLightlyActive => 'Lightly active';

  @override
  String get activityLightlyActiveDesc => 'Light exercise 1-3 days a week';

  @override
  String get activityModeratelyActive => 'Moderately active';

  @override
  String get activityModeratelyActiveDesc =>
      'Moderate exercise 3-5 days a week';

  @override
  String get activityVeryActive => 'Very active';

  @override
  String get activityVeryActiveDesc => 'Hard exercise 6-7 days a week';

  @override
  String get activityExtremelyActive => 'Extremely active';

  @override
  String get activityExtremelyActiveDesc =>
      'Very hard training or a physical job, sometimes twice a day';

  @override
  String get nutritionGoalTitle => 'Your Goal';

  @override
  String get goalMaintain => 'Maintain weight';

  @override
  String get goalLoseGradually => 'Lose weight gradually';

  @override
  String get goalGainGradually => 'Gain weight gradually';

  @override
  String get goalCustom => 'Use custom nutrition targets';

  @override
  String get nutritionCalculatedTargetTitle => 'Estimated Daily Target';

  @override
  String get nutritionCalculationExplanationTitle => 'Calorie breakdown';

  @override
  String get nutritionSeeCalculationSubtitle =>
      'See the numbers behind your estimate';

  @override
  String get nutritionAdvancedLimitsTitle => 'More limits (optional)';

  @override
  String get nutritionRestingCalories => 'Estimated resting calorie needs';

  @override
  String get nutritionActivityAdjustment => 'Activity-adjusted estimate';

  @override
  String get nutritionGoalAdjustment => 'Goal adjustment';

  @override
  String get nutritionFinalEstimate => 'Estimated daily calorie target';

  @override
  String get nutritionBelowSafetyFloorWarning =>
      'This calculated value is quite low, so we\'ve suggested a safer minimum instead. Consider using a manual target or speaking with a qualified dietitian or doctor.';

  @override
  String get nutritionEstimateNotPrescription =>
      'These are estimates for general informational purposes, not a medical prescription.';

  @override
  String get nutritionManualModeToggle => 'Set my own targets manually';

  @override
  String get nutritionDailyCalories => 'Daily calories (kcal)';

  @override
  String get nutritionDailyProtein => 'Daily protein (g)';

  @override
  String get nutritionDailyCarbs => 'Daily carbohydrates (g)';

  @override
  String get nutritionDailyFat => 'Daily fat (g)';

  @override
  String get nutritionDailyFiber => 'Daily fiber (g)';

  @override
  String get nutritionSodiumLimit => 'Sodium limit (mg, optional)';

  @override
  String get nutritionSugarLimit => 'Sugar limit (g, optional)';

  @override
  String get nutritionSatFatLimit => 'Saturated fat limit (g, optional)';

  @override
  String get nutritionAllergiesTitle => 'Allergies & Intolerances';

  @override
  String get nutritionAllergiesSubtitle =>
      'Tap anything you need to avoid. Skip this if none apply.';

  @override
  String get nutritionPreferencesTitle => 'Dietary Preferences';

  @override
  String get nutritionPreferencesSubtitle =>
      'Optional: pick any that match how you like to eat.';

  @override
  String get nutritionReligiousTitle => 'Religious & Ingredient Preferences';

  @override
  String get nutritionReligiousSubtitle =>
      'Optional dietary rules some people follow.';

  @override
  String get nutritionNoneSelected => 'None selected';

  @override
  String nutritionSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get allergyLactoseIntolerance => 'Lactose intolerance';

  @override
  String get allergyMilkAllergy => 'Milk allergy';

  @override
  String get allergyEggAllergy => 'Egg allergy';

  @override
  String get allergyGlutenAvoidance => 'Gluten intolerance or avoidance';

  @override
  String get allergyWheatAllergy => 'Wheat allergy';

  @override
  String get allergyPeanutAllergy => 'Peanut allergy';

  @override
  String get allergyTreeNutAllergy => 'Tree-nut allergy';

  @override
  String get allergySesameAllergy => 'Sesame allergy';

  @override
  String get allergySoyAllergy => 'Soy allergy';

  @override
  String get allergyFishAllergy => 'Fish allergy';

  @override
  String get allergyShellfishAllergy => 'Shellfish allergy';

  @override
  String get prefVegetarian => 'Vegetarian';

  @override
  String get prefVegan => 'Vegan';

  @override
  String get prefPescatarian => 'Pescatarian';

  @override
  String get prefNoRedMeat => 'No red meat';

  @override
  String get prefNoPoultry => 'No poultry';

  @override
  String get prefNoSeafood => 'No seafood';

  @override
  String get prefLowFat => 'Low fat';

  @override
  String get prefLowSatFat => 'Low saturated fat';

  @override
  String get prefLowSodium => 'Low sodium';

  @override
  String get prefLowSugar => 'Low sugar';

  @override
  String get prefHighProtein => 'High protein';

  @override
  String get prefHighFiber => 'High fiber';

  @override
  String get prefLowerCarb => 'Lower carbohydrate';

  @override
  String get religHalalOnly => 'Halal ingredients only';

  @override
  String get religNoPork => 'No pork-derived ingredients';

  @override
  String get religSyamiFasting => 'Syami (Coptic Christian fasting)';

  @override
  String get nutritionExcludedIngredientsTitle => 'Excluded Ingredients';

  @override
  String get nutritionExcludedIngredientsSubtitle =>
      'We\'ll never include these in your plan.';

  @override
  String get nutritionDislikedIngredientsTitle => 'Ingredients You Dislike';

  @override
  String get nutritionDislikedIngredientsSubtitle =>
      'Also kept out of your plan, as a separate list for things you\'d simply rather not eat.';

  @override
  String get nutritionAddIngredient => 'Add ingredient';

  @override
  String get nutritionDisclaimerTitle => 'Please note';

  @override
  String get nutritionDisclaimerBody =>
      'Nutrition values and daily targets are estimates for general informational purposes. They are not medical advice. People with medical conditions, allergies, pregnancy, eating disorders, or specialized nutritional needs should consult a qualified healthcare professional.';

  @override
  String get nutritionUnder18Label => 'I am under 18';

  @override
  String get nutritionPregnantLabel => 'I am pregnant or breastfeeding';

  @override
  String get nutritionMedicalDietLabel =>
      'I follow a medically prescribed diet';

  @override
  String get nutritionSafetyRedirectMessage =>
      'Based on what you\'ve told us, we recommend manual targets and a conversation with a qualified professional instead of an automatic calculation.';

  @override
  String get nutritionNoProfileTitle => 'Let\'s build your plan';

  @override
  String get nutritionNoProfileBody =>
      'Tell us your goals, activity level, and any dietary needs, and we\'ll turn it into a personalized weekly meal plan with exact calories, macros, and portions, ready in a couple of minutes.';

  @override
  String get nutritionSectionTitle => 'Nutrition';

  @override
  String get nutritionServingSize => 'Serving size';

  @override
  String get nutritionServings => 'Servings';

  @override
  String get nutritionCalories => 'Calories';

  @override
  String get nutritionProtein => 'Protein';

  @override
  String get nutritionCarbs => 'Carbohydrates';

  @override
  String get nutritionFat => 'Fat';

  @override
  String get nutritionSatFat => 'Saturated fat';

  @override
  String get nutritionFiber => 'Fiber';

  @override
  String get nutritionSugar => 'Sugar';

  @override
  String get nutritionSodium => 'Sodium';

  @override
  String get nutritionDataIncomplete =>
      'Nutrition information is awaiting review.';

  @override
  String get nutritionPerServing => 'Per serving';

  @override
  String get nutritionForYourServing => 'For your serving';

  @override
  String get costLabel => 'Cost';

  @override
  String get costSectionTitle => 'Estimated Cost';

  @override
  String get costForYourServing => 'For your serving';

  @override
  String get costDataIncomplete =>
      'Cost estimate not yet available for this recipe.';

  @override
  String get costPerServingCaption => 'per serving, estimated';

  @override
  String get costPerServingShortCaption => 'per serving';

  @override
  String costAmountEgp(String amount) {
    return '$amount EGP';
  }

  @override
  String get weekCostTitle => 'This week\'s plan';

  @override
  String get weekCostCaption => 'estimated, whole dishes';

  @override
  String weekCostPartialNote(int priced, int planned) {
    return '$priced of $planned planned meals have a price so far, so this is a partial estimate.';
  }

  @override
  String get weekCostNonePriced =>
      'None of this week\'s meals have a cost estimate yet.';

  @override
  String homeWeekCostLine(String amount) {
    return 'This week\'s dishes: about $amount';
  }

  @override
  String homeWeekCostPartial(String amount) {
    return 'This week\'s dishes: about $amount so far';
  }

  @override
  String get budgetMealFinderTitle => 'Meals within your budget';

  @override
  String get budgetMealFinderSubtitle =>
      'Tell us what you have to spend, and we\'ll find meals that fit.';

  @override
  String get budgetMealFinderCta => 'Find meals';

  @override
  String get budgetMealFinderAmountLabel => 'How much do you have? (EGP)';

  @override
  String get budgetMealFinderCategoryLabel => 'Meal type';

  @override
  String get budgetMealFinderCategoryAny => 'Any';

  @override
  String get budgetMealFinderEmptyResults =>
      'No meals fit that budget yet. Try a higher amount.';

  @override
  String get budgetMealFinderNoInput =>
      'Enter an amount to see meals you can afford.';

  @override
  String get budgetMealFinderCostNote =>
      'Every recipe shows its estimated cost per serving, free to start.';

  @override
  String get nutritionBudgetSectionTitle => 'Budget (optional)';

  @override
  String get nutritionBudgetSubtitle =>
      'Set a spending limit and we\'ll keep your plan within it.';

  @override
  String get nutritionBudgetAmountLabel => 'Amount (EGP)';

  @override
  String get nutritionBudgetPeriodLabel => 'Per';

  @override
  String get nutritionBudgetPeriodMeal => 'Meal';

  @override
  String get nutritionBudgetPeriodDay => 'Day';

  @override
  String get nutritionBudgetPeriodWeek => 'Week';

  @override
  String get nutritionBudgetPeriodMonth => 'Month';

  @override
  String get allergenBannerTitle => 'Allergen information';

  @override
  String get allergenBannerCrossContamination =>
      'This kitchen may prepare other dishes containing allergens not listed here.';

  @override
  String get whyThisFitsYouTitle => 'Why this meal fits you';

  @override
  String get doesNotFitProfileTitle => 'Doesn\'t fit your profile';

  @override
  String get reasonFitsCalorieTarget => 'Fits your calorie target';

  @override
  String get reasonHighProtein => 'High in protein';

  @override
  String get reasonGoodFiber => 'Good source of fiber';

  @override
  String get reasonWithinFatLimit => 'Within your selected fat limit';

  @override
  String get reasonWithinSatFatLimit => 'Within your saturated fat limit';

  @override
  String get reasonWithinSodiumLimit => 'Within your sodium limit';

  @override
  String get reasonWithinSugarLimit => 'Within your sugar limit';

  @override
  String get reasonNutritionDataIncomplete =>
      'Nutrition information is awaiting review';

  @override
  String violatesStrictAllergyReason(String allergy) {
    return 'Contains $allergy';
  }

  @override
  String violatesStrictPreferenceReason(String preference) {
    return 'Conflicts with your $preference preference';
  }

  @override
  String violatesExcludedIngredientReason(String ingredient) {
    return 'Contains $ingredient, which you\'ve excluded';
  }

  @override
  String violatesDislikedIngredientReason(String ingredient) {
    return 'Contains $ingredient, which you dislike';
  }

  @override
  String get plannerNutritionSummaryTitle => 'Planned Nutrition';

  @override
  String get plannerTargetBelow => 'Below target';

  @override
  String get plannerTargetNear => 'Near target';

  @override
  String get plannerTargetAbove => 'Above target';

  @override
  String get substituteIngredientCta => 'Substitute this ingredient';

  @override
  String get substituteIngredientTitle => 'Substitute ingredient';

  @override
  String get substituteUseOriginal => 'Use original ingredient';

  @override
  String get substituteMayChangeTasteNote => 'May change the taste or texture';

  @override
  String get substitutedBadge => 'Substituted';

  @override
  String get premiumLockedTitle => 'Unlock with Molokheya+';

  @override
  String get premiumLockedGenericDescription =>
      'This feature is part of Molokheya+.';

  @override
  String get premiumUnlockCta => 'Upgrade to Molokheya+';

  @override
  String get subscriptionScreenTitle => 'Molokheya+';

  @override
  String get subscriptionHeroTitle => 'Molokheya';

  @override
  String get subscriptionHeroTagline =>
      'Your Egyptian diet, personalized: calories, macros, and meals picked to fit you.';

  @override
  String get subscriptionBenefitsTitle => 'What you get';

  @override
  String get benefitNutritionProfile => 'Personalized calorie & macro targets';

  @override
  String get benefitSmartRecommendations =>
      'Smart meal recommendations that fit your goals';

  @override
  String get benefitAllergyFiltering =>
      'Allergy & dietary restriction filtering';

  @override
  String get benefitDashboardTracking =>
      'Weekly nutrition dashboard & macro tracking';

  @override
  String get benefitFiltersSubstitutions =>
      'Advanced nutrition filters & ingredient substitutions';

  @override
  String get benefitFutureFeatures => 'Future premium features';

  @override
  String get planMonthlyLabel => 'Monthly';

  @override
  String get planYearlyLabel => 'Yearly';

  @override
  String planYearlySavings(int percent) {
    return 'Save $percent%';
  }

  @override
  String get subscribeCta => 'Subscribe';

  @override
  String get restorePurchasesCta => 'Restore Purchases';

  @override
  String get restorePurchasesSuccess => 'Your purchases have been restored.';

  @override
  String get restorePurchasesNone =>
      'No previous purchase was found for this account.';

  @override
  String get purchaseErrorGeneric =>
      'Something went wrong completing the purchase. Please try again.';

  @override
  String get purchaseInProgress => 'Processing...';

  @override
  String get purchasePreparingCheckout => 'Preparing checkout…';

  @override
  String get subscriptionPricesLoading => 'Loading prices…';

  @override
  String get subscriptionOptionUnavailable => 'Unavailable';

  @override
  String get termsOfServiceLabel => 'Terms of Service';

  @override
  String get privacyPolicyLabel => 'Privacy Policy';

  @override
  String get faqTitle => 'Frequently Asked Questions';

  @override
  String get faqQ1 => 'Can I cancel anytime?';

  @override
  String get faqA1 =>
      'Yes, cancel anytime from your device\'s subscription settings. You\'ll keep Molokheya+ until the current billing period ends.';

  @override
  String get faqQ2 => 'What happens to my data if I cancel?';

  @override
  String get faqA2 =>
      'Nothing is deleted. Your nutrition profile, weekly plan, and saved preferences stay exactly as they are. Premium features are simply paused until you subscribe again.';

  @override
  String get faqQ3 => 'Is this medical advice?';

  @override
  String get faqA3 =>
      'No. Molokheya+ gives general nutrition estimates for everyday planning, not medical advice. See the disclaimer on your nutrition profile.';

  @override
  String get faqQ4 => 'Which payment methods are supported?';

  @override
  String get faqA4 =>
      'Whatever payment method is already on file with your Google Play or App Store account.';

  @override
  String get comparisonTitle => 'Compare Plans';

  @override
  String get comparisonSubtitle =>
      'Tap to see everything included in each plan';

  @override
  String get comparisonFreeTitle => 'Molokheya';

  @override
  String get comparisonPremiumTitle => 'Molokheya';

  @override
  String get compareRecipes => 'Egyptian recipes';

  @override
  String get compareCategories => 'Recipe categories';

  @override
  String get compareSearch => 'Search';

  @override
  String get compareIngredientsDb => 'Ingredients database';

  @override
  String get compareFavorites => 'Favorites';

  @override
  String get compareShoppingList => 'Shopping list';

  @override
  String get compareBasicPlanner => 'Basic weekly meal planner';

  @override
  String get compareBasicNutrition => 'Basic nutrition information';

  @override
  String get comparePersonalizedProfile => 'Personalized nutrition profile';

  @override
  String get compareDailyCalories => 'Daily calorie calculation';

  @override
  String get compareMacroTargets => 'Protein, carb & fat targets';

  @override
  String get compareSmartRecommendations => 'Smart meal recommendations';

  @override
  String get compareAllergyFiltering => 'Allergy & dietary filtering';

  @override
  String get compareWeeklyDashboard => 'Weekly nutrition dashboard';

  @override
  String get compareMacroTracking => 'Track protein, carbs & fat';

  @override
  String get compareSubstitutions => 'Ingredient substitutions';

  @override
  String get compareAdvancedFilters => 'Advanced nutrition filters';

  @override
  String get compareFutureFeatures => 'Future premium features';

  @override
  String get currentPlanFreeTitle => 'Molokheya';

  @override
  String get currentPlanFreeSubtitle => 'Free Plan';

  @override
  String get currentPlanPremiumTitle => 'Molokheya';

  @override
  String get upgradeCta => 'Upgrade';

  @override
  String get activeSubscriptionLabel => 'Active Subscription';

  @override
  String renewalDateLabel(String date) {
    return 'Plus access until $date';
  }

  @override
  String get manageSubscriptionCta => 'Manage Subscription';

  @override
  String get subscriptionSectionTitle => 'Subscription';

  @override
  String get promoCodeSectionTitle => 'Have a promo code?';

  @override
  String get promoCodeHint => 'Enter code';

  @override
  String get promoCodeRedeemCta => 'Redeem';

  @override
  String promoCodeSuccess(int days) {
    return 'Success! Molokheya+ is now active for $days more days.';
  }

  @override
  String get promoCodeNotFound => 'That code isn\'t valid.';

  @override
  String get promoCodeInactive => 'That code is no longer active.';

  @override
  String get promoCodeExpired => 'That code has expired.';

  @override
  String get promoCodeLimitReached =>
      'That code has reached its redemption limit.';

  @override
  String get promoCodeAlreadyRedeemed => 'You\'ve already redeemed this code.';

  @override
  String get promoCodeGenericError =>
      'Something went wrong redeeming that code. Please try again.';

  @override
  String get creatingPersonalizedPlanMessage => 'Creating your plan…';

  @override
  String get creatingPersonalizedPlanSubtitle =>
      'We\'re preparing meals that fit your goals and lifestyle.';

  @override
  String get updatingPlanMessage => 'Updating your plan…';

  @override
  String get needsChangedMessage =>
      'Your needs have changed. Updating your plan…';

  @override
  String get planReadyTitle => 'Your plan is ready';

  @override
  String get planGenerationErrorMessage =>
      'We couldn\'t create your plan right now. Your profile was saved, please try again.';

  @override
  String get retryCta => 'Retry';

  @override
  String get todaysMealsTitle => 'Today\'s meals';

  @override
  String get weeklyPlanTitle => 'Weekly plan';

  @override
  String get editProfileCta => 'Edit profile';

  @override
  String get portionLabel => 'Portion';

  @override
  String get noMealsPlannedTodayMessage => 'No meals planned for today yet.';

  @override
  String get progressTitle => 'Progress';

  @override
  String get addProgressCta => 'Add progress';

  @override
  String get progressDateLabel => 'Date';

  @override
  String get dailyTargetsSectionTitle => 'What we\'re aiming for each day';

  @override
  String get progressWeightLabel => 'Weight (kg)';

  @override
  String get progressMoreDetailsTitle => 'More details (optional)';

  @override
  String get progressWaistLabel => 'Waist (cm, optional)';

  @override
  String get progressBodyFatLabel => 'Body fat % (optional)';

  @override
  String get progressNoteLabel => 'Note (optional)';

  @override
  String get progressSaveCta => 'Save progress';

  @override
  String get progressEmptyMessage =>
      'No progress logged yet. Add your first entry to start tracking.';

  @override
  String get startingWeightLabel => 'Starting weight';

  @override
  String get currentWeightSummaryLabel => 'Current weight';

  @override
  String get goalWeightLabel => 'Goal weight';

  @override
  String timeToGoalWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'About $count weeks to your goal weight',
      one: 'About 1 week to your goal weight',
    );
    return '$_temp0';
  }

  @override
  String timeToGoalMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'About $count months to your goal weight',
      one: 'About 1 month to your goal weight',
    );
    return '$_temp0';
  }

  @override
  String get goalWeightReachedNote =>
      'Goal weight reached: no calorie deficit is being applied.';

  @override
  String get weightChangeLabel => 'Weight change';

  @override
  String get recentEntriesTitle => 'Recent entries';

  @override
  String weightAmountKg(String weight) {
    return '$weight kg';
  }

  @override
  String kcalAmount(String amount) {
    return '$amount kcal';
  }

  @override
  String gramsAmount(String amount) {
    return '$amount g';
  }

  @override
  String milligramsAmount(String amount) {
    return '$amount mg';
  }

  @override
  String get progressCelebrationTitle => 'Amazing progress!';

  @override
  String progressCloserToGoalMessage(String kg) {
    return 'You\'re $kg kg closer to your goal.';
  }

  @override
  String get progressSteadyMessage =>
      'Nice and steady, right where you want to be.';

  @override
  String get celebrationDismissCta => 'Nice!';

  @override
  String get dailyCalorieTargetLabel => 'Daily calorie target';

  @override
  String get proteinTargetLabel => 'Protein target';

  @override
  String get carbTargetLabel => 'Carb target';

  @override
  String get fatTargetLabel => 'Fat target';

  @override
  String get activityLevelLabel => 'Activity level';

  @override
  String get customTargetsExplanationNote =>
      'Custom targets are controlled manually. Changes to weight, activity, or goal will not automatically change your calorie or macro targets. Dietary restrictions and allergies will still update your meal plan.';

  @override
  String get markCookedCta => 'Mark as cooked';

  @override
  String get cookedSectionTitle => 'Cooked this?';

  @override
  String get alreadyCookedLabel => 'You\'ve cooked this';

  @override
  String cookedOnLabel(String date) {
    return 'Cooked on $date';
  }

  @override
  String get rateMealTitle => 'How was it?';

  @override
  String get rateMealPrompt => 'Tap a star to rate this meal';

  @override
  String get yourRatingLabel => 'Your rating';

  @override
  String get skipRatingCta => 'Skip';

  @override
  String get saveRatingCta => 'Save';

  @override
  String get cookAgainCta => 'Cook again';

  @override
  String get historyTitle => 'History';

  @override
  String get historyEmptyMessage =>
      'Nothing cooked yet. Mark a meal as cooked to start building your history.';

  @override
  String ratingStarSemanticLabel(int rating) {
    return '$rating out of 5 stars';
  }

  @override
  String get addPhotoCta => 'Add a photo';

  @override
  String get changePhotoCta => 'Change photo';

  @override
  String get takePhotoCta => 'Take a photo';

  @override
  String get choosePhotoCta => 'Choose from gallery';

  @override
  String get photoPrivateNote => 'Only you can see your photos.';

  @override
  String get photoUploadingLabel => 'Adding your photo';

  @override
  String get photoUploadFailedMessage =>
      'Your cook is saved. The photo did not upload.';

  @override
  String get photoUnreadableMessage =>
      'That file could not be read as a photo.';

  @override
  String get cookedPhotoSemanticLabel => 'Photo of the meal you cooked';

  @override
  String get deleteEntryCta => 'Delete entry';

  @override
  String get deleteEntryTitle => 'Delete this entry?';

  @override
  String get deleteEntryMessage =>
      'This removes the cook from your history, along with its photo.';

  @override
  String get entryOptionsSemanticLabel => 'Options for this entry';

  @override
  String get reminderChannelName => 'Reminders';

  @override
  String get reminderChannelDescription =>
      'Meal ideas, cooking log and weekly progress reminders';

  @override
  String get reminderIdeaTitle => 'Hungry and no idea what to cook?';

  @override
  String get reminderIdeaBody => 'Tap and we\'ll pick a dish for you.';

  @override
  String get reminderCookedTitle => 'What did you cook today?';

  @override
  String get reminderCookedBody =>
      'Log it in a few taps and keep your history going.';

  @override
  String get reminderProgressTitle => 'Time to add your progress';

  @override
  String get reminderProgressBody =>
      'A weekly check-in keeps your targets honest.';

  @override
  String get remindersSectionTitle => 'Reminders';

  @override
  String get reminderAutomaticStatus =>
      'Notifications are allowed. Reminders are scheduled automatically.';

  @override
  String get remindersSectionSubtitle =>
      'Reminders are scheduled automatically on your phone. Manage notification permission in your phone\'s settings.';

  @override
  String get reminderIdeaLabel => 'Meal idea';

  @override
  String get reminderIdeaHint => 'Hungry and no idea what to cook';

  @override
  String get reminderCookedLabel => 'Cooking log';

  @override
  String get reminderCookedHint => 'A prompt to log what you cooked';

  @override
  String get reminderProgressLabel => 'Weekly progress';

  @override
  String get reminderProgressHint => 'Fridays, Molokheya+ only';

  @override
  String get reminderPermissionDenied =>
      'Notifications are off for Molokheya. You can turn them on in your phone\'s settings.';

  @override
  String get reminderOpenSettings => 'Open settings';

  @override
  String get reminderSendTest => 'Send a test reminder';

  @override
  String get reminderTestTitle => 'This is what a reminder looks like';

  @override
  String get reminderTestBody => 'You can turn each one on or off in Settings.';

  @override
  String get subscriptionRenewalNoticeApple =>
      'Renews automatically until you cancel. Cancel at least 24 hours before the period ends in your Apple ID settings. Payment is charged to your Apple ID.';

  @override
  String get subscriptionRenewalNoticeGoogle =>
      'Renews automatically until you cancel. Cancel at least 24 hours before the period ends in Google Play, under Subscriptions. Payment is charged to your Google Play account.';

  @override
  String get assistantButtonLabel => 'Ask Molokheya';

  @override
  String get assistantTitle => 'Ask Molokheya';

  @override
  String get assistantHint => 'Ask about the app…';

  @override
  String get assistantSend => 'Send';

  @override
  String get assistantClose => 'Close';

  @override
  String get assistantCooking1 => 'Simmering…';

  @override
  String get assistantCooking2 => 'Stirring the pot…';

  @override
  String get assistantCooking3 => 'Seasoning to taste…';

  @override
  String get assistantCooking4 => 'Chopping the onions…';

  @override
  String get assistantCooking5 => 'Letting it simmer…';

  @override
  String get assistantWelcome =>
      'Hi! Ask me where to find something or how to use the app.';

  @override
  String get assistantWelcomePlus =>
      'You can also ask about your plan, your meals and your calories.';

  @override
  String get assistantNotice =>
      'Answers come from an AI service. Please don\'t type anything private.';

  @override
  String assistantRemaining(int count) {
    return 'Messages left today: $count';
  }

  @override
  String get assistantLimitReached =>
      'You\'ve used today\'s messages. Come back tomorrow.';

  @override
  String get assistantPlusRequiredTitle => 'You\'ve used your free questions';

  @override
  String get assistantPlusRequiredBody =>
      'Subscribe to Molokheya+ to continue the conversation. Members can ask the assistant anything, every day.';

  @override
  String assistantFreeLeft(int count) {
    return 'Free questions left: $count';
  }

  @override
  String get assistantSeePlus => 'See Molokheya+';

  @override
  String get assistantUnavailable =>
      'I can\'t answer right now. Try again in a moment.';

  @override
  String get assistantOffline =>
      'No connection. Check your internet and try again.';

  @override
  String get assistantBadRequest =>
      'I couldn\'t read that. Try a shorter question.';

  @override
  String get cuisineEgyptian => 'Egyptian';

  @override
  String get cuisineItalian => 'Italian';

  @override
  String get cuisineMexican => 'Mexican';

  @override
  String get cuisineAsian => 'Asian';

  @override
  String get cuisineLebanese => 'Lebanese';

  @override
  String get kitchenAllOption => 'All kitchens';

  @override
  String get kitchenPickerLabel => 'Kitchen';

  @override
  String get kitchenNoDishes => 'No dishes to show for this kitchen yet.';

  @override
  String get internationalKitchensTitle => 'World Kitchens';

  @override
  String get internationalKitchensSubtitle =>
      'Italian, Mexican, Asian and Lebanese dishes, made easy with ingredients from any shop in Egypt.';

  @override
  String get internationalKitchensCta => 'Explore';

  @override
  String get kitchenToolsHeading => 'Search in this kitchen';

  @override
  String get kitchenCupboardCta => 'What can I cook?';

  @override
  String get kitchenBudgetCta => 'Find by budget';

  @override
  String get kitchenDishesHeading => 'All the dishes';

  @override
  String get planKitchensTitle => 'World Kitchens in my weekly plan';

  @override
  String get planKitchensSubtitle =>
      'Egyptian dishes are always in your plan. Tick a kitchen to bring its dishes in too, about a third of the week.';

  @override
  String get planKitchensRegeneratePrompt =>
      'Your week was planned before this change. Plan it again with the new kitchens?';

  @override
  String get planKitchensRegenerateCta => 'Plan again';

  @override
  String get planKitchensKeepCta => 'Keep this week';

  @override
  String get addSheetKitchenLabel => 'Kitchen';

  @override
  String get eatenTodayTitle => 'Eaten today';

  @override
  String eatenTodayOfTarget(String eaten, String target) {
    return '$eaten of $target';
  }

  @override
  String get eatenTodayNothing => 'Nothing logged yet today.';

  @override
  String get eatenTodayPartial =>
      'Some dishes have no calorie data yet, so this total is partial.';

  @override
  String get logMealCta => 'Log what I ate';

  @override
  String get logMealTitle => 'Log a meal';

  @override
  String get logMealSearchHint => 'Search for a dish…';

  @override
  String get logMealPortionHeading => 'How much did you eat?';

  @override
  String get logPortionHalf => 'Half a serving';

  @override
  String get logPortionOne => '1 serving';

  @override
  String get logPortionOneAndHalf => '1½ servings';

  @override
  String get logPortionTwo => '2 servings';

  @override
  String get logMealCaloriesLabel =>
      'Calories for the Molokheya recipe at this portion';

  @override
  String logMealServingWeight(String weight) {
    return 'One serving is about $weight';
  }

  @override
  String get logMealNoCalorieData => 'This dish has no calorie data yet.';

  @override
  String get logMealConfirm => 'Log it';

  @override
  String get logMealLogged => 'Logged.';

  @override
  String get logMealPickDishFirst => 'Pick a dish to log.';

  @override
  String get logMealCameraCta => 'Photograph the plate';

  @override
  String get logMealRecognizing => 'Looking at your plate…';

  @override
  String get logMealLooksLike => 'Looks like one of these';

  @override
  String get logMealRecognizeFailed =>
      'Couldn\'t tell what this is. Search for it by name instead.';

  @override
  String get brandPricesTitle => 'Compare ingredient brands';

  @override
  String get brandPricesArea => 'Checked listings for Cairo / Giza';

  @override
  String get brandPricesScope =>
      'Compare matching products by pack price and price per unit. Prices are indicative and may change. No paid placements or affiliate links.';

  @override
  String get brandPricesMissing => 'No checked brand prices yet';

  @override
  String get brandPricesCompare => 'Compare brand prices';

  @override
  String get brandPricesLoadError => 'Could not load the price snapshot.';

  @override
  String get brandPricesRetry => 'Try again';

  @override
  String get brandPricesProductType => 'Compare matching product types';

  @override
  String get brandPricesOutdated =>
      'These prices need rechecking. Rankings and suggestions are hidden until fresh observations are available.';

  @override
  String get brandPricesPickReason =>
      'Our price pick has the lowest available price per unit for this product type. Equal prices share the label. Price is not a quality rating.';

  @override
  String get brandPricesSingleBrand =>
      'One priced option is available for this type.';

  @override
  String get brandPricesLowest => 'Lowest checked unit price';

  @override
  String get brandPricesHighest => 'Highest checked unit price';

  @override
  String get brandPricesPick => 'Our price pick';

  @override
  String get brandPricesRecheck => 'Needs rechecking';

  @override
  String get brandPricesOffer => 'Observed offer';

  @override
  String get brandPricesKg => 'kg';

  @override
  String get brandPricesLitre => 'litre';

  @override
  String get brandPricesPiece => 'piece';

  @override
  String brandPricesPack(String quantity, String unit, String price) {
    return 'Quantity: $quantity $unit · $price';
  }

  @override
  String brandPricesPerUnit(String price, String unit) {
    return '$price / $unit';
  }

  @override
  String brandPricesChecked(String date) {
    return 'Checked: $date';
  }

  @override
  String brandPricesSource(String seller) {
    return 'Source: $seller';
  }

  @override
  String get brandPricesOpen => 'View stores';

  @override
  String get brandPricesClose => 'Close';

  @override
  String get brandPricesLinkError =>
      'Could not open this listing. Please try again.';

  @override
  String get brandPricesSafety =>
      'Check the final price, seller, quantity, expiry date and allergen label before buying. A brand listing does not confirm suitability for your dietary needs.';

  @override
  String get brandPricesStoreNote =>
      'These stores list this brand and priced quantity. Confirm the final price and availability before buying.';

  @override
  String get brandPricesUnbranded => 'Unbranded';

  @override
  String get brandPricesEstimated => 'Estimated ingredient price';

  @override
  String get brandPricesEstimateNote =>
      'An ingredient estimate, not a verified brand offer. Store links will appear when matching listings are available.';

  @override
  String brandPricesEstimateUnit(String price) {
    return '$price / 100 g';
  }

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authResetInstructions =>
      'Enter your email and we’ll send you a link to reset your password.';

  @override
  String get authResetSend => 'Send reset link';

  @override
  String get authResetSending => 'Sending reset link';

  @override
  String get authResetSentTitle => 'Check your email';

  @override
  String get authResetSentMessage =>
      'If this email can receive a password reset, you’ll get a link shortly. Check your spam folder too. If you signed in with Google or Apple, you can also use that button to sign in.';

  @override
  String get authResetRateLimited =>
      'Too many requests. Please wait a little before trying again.';

  @override
  String get authResetNetworkError => 'Check your connection and try again.';

  @override
  String get authResetFailed =>
      'Could not send the reset link. Please try again.';

  @override
  String get authResetCancel => 'Cancel';

  @override
  String get authResetDone => 'Back to sign in';

  @override
  String get brandPricesVariantsNote =>
      'Pack prices are shown for these options. Their blends, preparation or drained weights differ or are unverified, so we do not rank them.';

  @override
  String get brandPricesGram => 'g';

  @override
  String get brandPricesMillilitre => 'ml';

  @override
  String brandPricesQuantity(String quantity, String unit) {
    return 'Quantity: $quantity $unit';
  }

  @override
  String brandPricesUnitRate(String price, String unit) {
    return '$price per $unit';
  }

  @override
  String get priceRefresh => 'Refresh prices';

  @override
  String get priceRefreshing => 'Refreshing prices…';

  @override
  String get priceRefreshUpdated => 'Prices updated.';

  @override
  String get priceRefreshUnchanged => 'You have the latest available prices.';

  @override
  String get priceRefreshUnavailable =>
      'New price checks are not available yet. Showing saved prices.';

  @override
  String get priceRefreshFailed =>
      'Could not refresh prices. Your saved prices are still available.';

  @override
  String get increaseServings => 'Increase servings';

  @override
  String get decreaseServings => 'Decrease servings';

  @override
  String get authInvalidCredentials =>
      'Check your email and password, then try again.';

  @override
  String get authEmailInUse =>
      'This email is already in use. Sign in or reset your password.';

  @override
  String get authNetworkError => 'Check your connection and try again.';

  @override
  String get authTooManyAttempts =>
      'Too many attempts. Wait a little and try again.';

  @override
  String get authAccountDisabled =>
      'This account is disabled. Contact support for help.';

  @override
  String get authSignInFailed => 'We could not sign you in. Please try again.';

  @override
  String get dataLoadError =>
      'We could not load this information. Please try again shortly.';

  @override
  String get subscriptionLoadError =>
      'We could not load the subscription options. Please try again shortly.';

  @override
  String get deleteAccountError =>
      'We could not delete your account. Please try again.';

  @override
  String get purchaseVerifying => 'Checking your purchase…';

  @override
  String get purchaseVerificationPending =>
      'We could not finish checking your purchase. Please try Restore Purchases before buying again.';

  @override
  String get restorePurchasesRequested =>
      'Restore requested. Any purchases found will appear after verification.';

  @override
  String get emailVerificationTitle => 'Verify your email';

  @override
  String get emailVerificationBody =>
      'Confirm your email so we can securely check any waitlist reward for your account.';

  @override
  String get emailVerificationSend => 'Send verification link';

  @override
  String get emailVerificationCheck => 'I have verified my email';

  @override
  String get emailVerificationSent =>
      'Check your inbox and spam folder, then return here after opening the verification link.';

  @override
  String get emailVerificationVerified => 'Your email is verified.';

  @override
  String get emailVerificationNotYet =>
      'Your email is not verified yet. Open the link in your email, then check again.';

  @override
  String get emailVerificationFailed =>
      'We could not complete this step. Please try again shortly.';

  @override
  String get emailVerificationRewardPending =>
      'Your email is verified. We could not check your reward yet; try again from Settings after reconnecting.';

  @override
  String get waitlistRewardCheck => 'Check waitlist reward';

  @override
  String get waitlistRewardUnavailable =>
      'There is no new waitlist reward available for this account.';

  @override
  String get homeExploreMeals => 'Explore meals';

  @override
  String get homeExploreSubtitle =>
      'Budget ideas, kitchens and your saved favourites';

  @override
  String get homeTodayMealTitle => 'Today\'s meal';

  @override
  String get homeMealIdeaTitle => 'A meal idea for today';

  @override
  String get homeNoMealIdea =>
      'Meal ideas will appear here when recipes are available.';

  @override
  String get homeClearSearch => 'Clear search';

  @override
  String homePlannedMeals(int count) {
    return '$count planned meals';
  }

  @override
  String get assistantConsentTitle => 'Use the Molokheya assistant?';

  @override
  String get assistantConsentBody =>
      'To answer, your messages are sent to Anthropic, an AI company, through our service. If you have Molokheya+, your meal plan and daily targets are sent too. We don\'t send your name, email, age, weight or allergies, and we don\'t keep your conversations. Please don\'t type anything private.';

  @override
  String get assistantConsentAgree => 'Agree and continue';

  @override
  String get assistantConsentDecline => 'Not now';

  @override
  String get assistantWithdraw => 'Withdraw permission';

  @override
  String get assistantReport => 'Report this answer';

  @override
  String get assistantReportTitle => 'Report this answer';

  @override
  String get assistantReportIntro =>
      'Tell us what\'s wrong. We receive this answer, your question and your note, and keep them until we have reviewed them.';

  @override
  String get assistantReportOffensive => 'Offensive or inappropriate';

  @override
  String get assistantReportWrong =>
      'Wrong or unsafe, for example about allergies or health';

  @override
  String get assistantReportOther => 'Something else';

  @override
  String get assistantReportNoteHint => 'Add a note (optional)';

  @override
  String get assistantReportSend => 'Send report';

  @override
  String get assistantReportCancel => 'Cancel';

  @override
  String get assistantReportThanks => 'Thanks. We\'ll review it.';

  @override
  String get assistantReportFailed =>
      'Couldn\'t send the report. Check your connection and try again.';

  @override
  String get authContinueAsGuest => 'Continue as a guest';

  @override
  String get authGuestNoticeLead => 'By continuing you accept the';

  @override
  String get guestCardTitle => 'You\'re using Molokheya as a guest';

  @override
  String get guestCardBody =>
      'Create a free account to keep your plan if you change phones, and to use Molokheya+ and the assistant.';

  @override
  String get guestCreateAccountCta => 'Create a free account';

  @override
  String get guestAccountRequiredPlus =>
      'Create a free account to subscribe or use a promo code.';

  @override
  String get guestAccountRequiredPlusNoCode =>
      'Create a free account to subscribe.';

  @override
  String get guestAccountRequiredAssistant =>
      'Create a free account to use the assistant.';

  @override
  String get guestSignOutWarning =>
      'Signing out as a guest deletes your plan on this phone. Create an account first to keep it.';

  @override
  String get authLinkSuccess =>
      'Your account is ready. Your plan is saved to it.';

  @override
  String get promoCodeAlreadyActive =>
      'You already have free Molokheya+ days running. You can use another code when they end.';

  @override
  String get promoCodeNotEligible => 'Invite codes are for new accounts only.';

  @override
  String get promoCodeOwnInvite =>
      'That is your own invite code. Send it to a friend.';

  @override
  String inviteTitle(int days) {
    return 'Invite a friend, you both get $days free days';
  }

  @override
  String inviteBody(int days, int max) {
    return 'Your friend types your code in the code box on Molokheya+. You each get $days days of Molokheya+ free. Up to $max friends.';
  }

  @override
  String get inviteYourCode => 'Your invite code';

  @override
  String get inviteShareCta => 'Share my code';

  @override
  String get inviteCopyCta => 'Copy';

  @override
  String get inviteCopied => 'Code copied';

  @override
  String get budgetWeekTitle => 'A week for my budget';

  @override
  String get budgetWeekIntro =>
      'Type what you want to spend on dinners this week. We pick one main meal for each day that fits, using the app\'s price estimates.';

  @override
  String get budgetWeekAmountLabel => 'Budget for the week (EGP)';

  @override
  String get budgetWeekBuildCta => 'Build my week';

  @override
  String get budgetWeekRamadan => 'Ramadan week';

  @override
  String get budgetWeekRamadanHint => 'Iftar and suhoor every day';

  @override
  String get budgetWeekShuffle => 'Shuffle';

  @override
  String get budgetWeekUse => 'Use this week';

  @override
  String budgetWeekTotal(String cost) {
    return 'About $cost for the week';
  }

  @override
  String budgetWeekTooSmall(String cost) {
    return 'That is too small for seven dinners. The cheapest week we can make costs about $cost.';
  }

  @override
  String get budgetWeekNote =>
      'Each price is the whole dish, the same figure your planner shows. Prices are estimates.';

  @override
  String get budgetWeekReplaceTitle => 'Replace your plan?';

  @override
  String get budgetWeekReplaceBody =>
      'This week already has meals. Using this one replaces them.';

  @override
  String get budgetWeekCancel => 'Cancel';

  @override
  String get budgetWeekReplace => 'Replace';

  @override
  String get budgetWeekDone => 'Your week is ready in the planner.';

  @override
  String get budgetWeekSaveError => 'Could not save the week. Try again.';

  @override
  String get budgetWeekTooltip => 'A week for my budget';

  @override
  String get fillMyWeekTitle => 'Your week is empty';

  @override
  String get fillMyWeekBody =>
      'One Egyptian main dish a day, each with its price. Swap any day you like.';

  @override
  String get fillMyWeekCta => 'Fill my week';

  @override
  String get fillMyWeekBudgetLink => 'Or plan for my budget';

  @override
  String get fillMyWeekOrTapDay => 'Or tap a day below to add a meal yourself.';

  @override
  String get fillMyWeekDone => 'Your week is planned. Swap any day you like.';

  @override
  String get shareWeekTitle => 'My Egyptian week';

  @override
  String shareWeekTotal(String cost) {
    return 'About $cost for the week';
  }

  @override
  String get shareWeekFooter => 'Planned with Molokheya. Prices are estimates.';

  @override
  String get shareWeekCta => 'Share my week';

  @override
  String get shareWeekTooltip => 'Share my week';

  @override
  String get shareWeekError => 'Could not share the picture. Try again.';

  @override
  String get shareWeekMessage =>
      'My week of Egyptian food, planned with Molokheya. Free to start, on Google Play (Android): https://play.google.com/store/apps/details?id=com.molokheya.app';

  @override
  String inviteCount(int count, int max) {
    return '$count of $max friends joined';
  }

  @override
  String inviteShareMessage(String code, int days) {
    return 'Try Molokheya, the Egyptian meal planner. Put my code $code in the code box on Molokheya+ and we both get $days free days. Get it on Google Play (Android): https://play.google.com/store/apps/details?id=com.molokheya.app';
  }
}
