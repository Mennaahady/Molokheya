import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Molokheya'**
  String get appTitle;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get tabHome;

  /// No description provided for @tabPlanner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get tabPlanner;

  /// No description provided for @tabShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get tabShoppingList;

  /// No description provided for @tabFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get tabFind;

  /// No description provided for @tabNutrition.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabNutrition;

  /// No description provided for @nutritionHubTitle.
  ///
  /// In en, this message translates to:
  /// **'My Nutrition'**
  String get nutritionHubTitle;

  /// No description provided for @tabMolokheyaPlus.
  ///
  /// In en, this message translates to:
  /// **'Molokheya+'**
  String get tabMolokheyaPlus;

  /// No description provided for @favoriteCta.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favoriteCta;

  /// No description provided for @unfavoriteCta.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get unfavoriteCta;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'My Favorites'**
  String get favoritesTitle;

  /// No description provided for @emptyFavoritesMessage.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet. Tap the heart on any meal to save it here.'**
  String get emptyFavoritesMessage;

  /// No description provided for @onboardingHeadline.
  ///
  /// In en, this message translates to:
  /// **'Molokheya'**
  String get onboardingHeadline;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your week with classic Egyptian meals.'**
  String get onboardingSubtitle;

  /// No description provided for @featuredMealsTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t decide?'**
  String get featuredMealsTitle;

  /// No description provided for @featuredMealsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll pick a dish that fits you.'**
  String get featuredMealsSubtitle;

  /// No description provided for @browseByCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Browse by Category'**
  String get browseByCategoryTitle;

  /// No description provided for @searchMealsHint.
  ///
  /// In en, this message translates to:
  /// **'Search anything…'**
  String get searchMealsHint;

  /// No description provided for @noMealSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No meals match your search.'**
  String get noMealSearchResults;

  /// No description provided for @noAnythingSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches your search. Try a dish, an ingredient or a kitchen.'**
  String get noAnythingSearchResults;

  /// No description provided for @heroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan it. Cook it. Find what you\'re missing.'**
  String get heroSubtitle;

  /// No description provided for @heroPhrase1.
  ///
  /// In en, this message translates to:
  /// **'What are we cooking today?'**
  String get heroPhrase1;

  /// No description provided for @heroPhrase2.
  ///
  /// In en, this message translates to:
  /// **'Hungry? We have a plan.'**
  String get heroPhrase2;

  /// No description provided for @heroPhrase3.
  ///
  /// In en, this message translates to:
  /// **'Your week, deliciously planned.'**
  String get heroPhrase3;

  /// No description provided for @heroPhrase4.
  ///
  /// In en, this message translates to:
  /// **'Good food doesn\'t need to be complicated.'**
  String get heroPhrase4;

  /// No description provided for @heroPhrase5.
  ///
  /// In en, this message translates to:
  /// **'From our kitchen to yours.'**
  String get heroPhrase5;

  /// No description provided for @heroPhrase6.
  ///
  /// In en, this message translates to:
  /// **'Cook Egyptian. Eat happy.'**
  String get heroPhrase6;

  /// No description provided for @heroPhrase7.
  ///
  /// In en, this message translates to:
  /// **'Not sure what to cook? We are.'**
  String get heroPhrase7;

  /// No description provided for @heroPhrase8.
  ///
  /// In en, this message translates to:
  /// **'Less thinking. More eating.'**
  String get heroPhrase8;

  /// No description provided for @heroPhrase9.
  ///
  /// In en, this message translates to:
  /// **'Your next favorite meal is right here.'**
  String get heroPhrase9;

  /// No description provided for @heroPhrase10.
  ///
  /// In en, this message translates to:
  /// **'Open the fridge. We\'ll handle the rest.'**
  String get heroPhrase10;

  /// No description provided for @forYouTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'For You Today'**
  String get forYouTodayTitle;

  /// No description provided for @suggestionMissingIngredientsTitle.
  ///
  /// In en, this message translates to:
  /// **'You planned {meal} for {day}.'**
  String suggestionMissingIngredientsTitle(String meal, String day);

  /// No description provided for @suggestionMissingIngredientsSubtitleOne.
  ///
  /// In en, this message translates to:
  /// **'You\'re missing {first}.'**
  String suggestionMissingIngredientsSubtitleOne(String first);

  /// No description provided for @suggestionMissingIngredientsSubtitleTwo.
  ///
  /// In en, this message translates to:
  /// **'You\'re missing {first} and {second}.'**
  String suggestionMissingIngredientsSubtitleTwo(String first, String second);

  /// No description provided for @suggestionMissingIngredientsSubtitleMany.
  ///
  /// In en, this message translates to:
  /// **'You\'re missing {count} ingredients.'**
  String suggestionMissingIngredientsSubtitleMany(int count);

  /// No description provided for @suggestionFindIngredientsCta.
  ///
  /// In en, this message translates to:
  /// **'Find ingredients'**
  String get suggestionFindIngredientsCta;

  /// No description provided for @suggestionNearRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re only {count} ingredients away from {meal}.'**
  String suggestionNearRecipeTitle(int count, String meal);

  /// No description provided for @suggestionNearRecipeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find what you\'re missing and start cooking.'**
  String get suggestionNearRecipeSubtitle;

  /// No description provided for @suggestionFridayTitle.
  ///
  /// In en, this message translates to:
  /// **'Friday calls for something special'**
  String get suggestionFridayTitle;

  /// No description provided for @suggestionFridaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'A meal made for the whole family.'**
  String get suggestionFridaySubtitle;

  /// No description provided for @suggestionFridayCta.
  ///
  /// In en, this message translates to:
  /// **'See Friday favorites'**
  String get suggestionFridayCta;

  /// No description provided for @suggestionEveningTitle.
  ///
  /// In en, this message translates to:
  /// **'It\'s getting late. Dinner in 20 minutes?'**
  String get suggestionEveningTitle;

  /// No description provided for @suggestionEveningSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s find you something quick.'**
  String get suggestionEveningSubtitle;

  /// No description provided for @suggestionEveningCta.
  ///
  /// In en, this message translates to:
  /// **'Show me'**
  String get suggestionEveningCta;

  /// No description provided for @suggestionPantryTitle.
  ///
  /// In en, this message translates to:
  /// **'Got eggs, basterma and bread? Dinner solved.'**
  String get suggestionPantryTitle;

  /// No description provided for @suggestionPantrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn what you have into a meal.'**
  String get suggestionPantrySubtitle;

  /// No description provided for @suggestionPantryCta.
  ///
  /// In en, this message translates to:
  /// **'Start cooking'**
  String get suggestionPantryCta;

  /// No description provided for @suggestionWeatherTitle.
  ///
  /// In en, this message translates to:
  /// **'It\'s hot today. Let\'s keep cooking light.'**
  String get suggestionWeatherTitle;

  /// No description provided for @suggestionWeatherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try something fresh and quick.'**
  String get suggestionWeatherSubtitle;

  /// No description provided for @suggestionWeatherCta.
  ///
  /// In en, this message translates to:
  /// **'See light meals'**
  String get suggestionWeatherCta;

  /// No description provided for @suggestionDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Not sure what to cook today?'**
  String get suggestionDiscoveryTitle;

  /// No description provided for @suggestionDiscoverySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Here\'s something delicious to try.'**
  String get suggestionDiscoverySubtitle;

  /// No description provided for @suggestionDiscoveryCta.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get suggestionDiscoveryCta;

  /// No description provided for @yourWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Week'**
  String get yourWeekTitle;

  /// No description provided for @yourWeekEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your week is looking a little hungry'**
  String get yourWeekEmptyTitle;

  /// No description provided for @yourWeekEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your meals and let Molokheya do the thinking.'**
  String get yourWeekEmptySubtitle;

  /// No description provided for @yourWeekPlanCta.
  ///
  /// In en, this message translates to:
  /// **'Plan my week'**
  String get yourWeekPlanCta;

  /// No description provided for @yourWeekViewPlannerCta.
  ///
  /// In en, this message translates to:
  /// **'View Planner'**
  String get yourWeekViewPlannerCta;

  /// No description provided for @whatCanICookTitle.
  ///
  /// In en, this message translates to:
  /// **'What can I cook?'**
  String get whatCanICookTitle;

  /// No description provided for @whatCanICookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you have. We\'ll find the meal.'**
  String get whatCanICookSubtitle;

  /// No description provided for @whatCanICookCta.
  ///
  /// In en, this message translates to:
  /// **'Choose ingredients'**
  String get whatCanICookCta;

  /// No description provided for @whatCanICookInstructions.
  ///
  /// In en, this message translates to:
  /// **'Select what you have, and we\'ll show meals you can make.'**
  String get whatCanICookInstructions;

  /// No description provided for @whatCanICookEmptyResults.
  ///
  /// In en, this message translates to:
  /// **'No matching meals yet. Try selecting a few more ingredients.'**
  String get whatCanICookEmptyResults;

  /// No description provided for @whatCanICookNoSelection.
  ///
  /// In en, this message translates to:
  /// **'Pick some ingredients to see meals you can make.'**
  String get whatCanICookNoSelection;

  /// No description provided for @surpriseRevealTitle.
  ///
  /// In en, this message translates to:
  /// **'Tonight\'s pick'**
  String get surpriseRevealTitle;

  /// No description provided for @surpriseViewMealCta.
  ///
  /// In en, this message translates to:
  /// **'Let\'s cook it'**
  String get surpriseViewMealCta;

  /// No description provided for @surpriseNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Nothing here fits your profile. Try another category.'**
  String get surpriseNoMatchMessage;

  /// No description provided for @rouletteSpinCta.
  ///
  /// In en, this message translates to:
  /// **'Surprise me'**
  String get rouletteSpinCta;

  /// No description provided for @rouletteSpinningLabel.
  ///
  /// In en, this message translates to:
  /// **'Picking'**
  String get rouletteSpinningLabel;

  /// No description provided for @rouletteSpinAgainCta.
  ///
  /// In en, this message translates to:
  /// **'Spin again'**
  String get rouletteSpinAgainCta;

  /// No description provided for @rouletteAnyCategory.
  ///
  /// In en, this message translates to:
  /// **'Anything'**
  String get rouletteAnyCategory;

  /// No description provided for @rouletteAnyPrice.
  ///
  /// In en, this message translates to:
  /// **'Any price'**
  String get rouletteAnyPrice;

  /// No description provided for @rouletteUnderPrice.
  ///
  /// In en, this message translates to:
  /// **'Under {amount} a serving'**
  String rouletteUnderPrice(String amount);

  /// No description provided for @rouletteBudgetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cap the price per serving'**
  String get rouletteBudgetTooltip;

  /// No description provided for @rouletteReasonNeverCooked.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t made this one yet'**
  String get rouletteReasonNeverCooked;

  /// No description provided for @rouletteReasonNotCookedInAWhile.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t made this in {weeks} weeks'**
  String rouletteReasonNotCookedInAWhile(int weeks);

  /// No description provided for @rouletteReasonRatedHighly.
  ///
  /// In en, this message translates to:
  /// **'You rated this {stars} stars'**
  String rouletteReasonRatedHighly(int stars);

  /// No description provided for @rouletteReasonFavorite.
  ///
  /// In en, this message translates to:
  /// **'One of your favorites'**
  String get rouletteReasonFavorite;

  /// No description provided for @rouletteReasonCheap.
  ///
  /// In en, this message translates to:
  /// **'{cost} a serving'**
  String rouletteReasonCheap(String cost);

  /// No description provided for @rouletteNoMatchForBudget.
  ///
  /// In en, this message translates to:
  /// **'Nothing here under {amount}. Try a higher cap.'**
  String rouletteNoMatchForBudget(String amount);

  /// No description provided for @whatCanICookReadyBadge.
  ///
  /// In en, this message translates to:
  /// **'Ready to cook'**
  String get whatCanICookReadyBadge;

  /// No description provided for @whatCanICookMissingBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} missing'**
  String whatCanICookMissingBadge(int count);

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get chooseLanguage;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @searchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search ingredients'**
  String get searchTooltip;

  /// No description provided for @authSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInTitle;

  /// No description provided for @authSignUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authSignUpTitle;

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmailLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// No description provided for @authConfirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPasswordLabel;

  /// No description provided for @authSignInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get authSignInButton;

  /// No description provided for @authSignUpButton.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authSignUpButton;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authContinueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get authContinueWithApple;

  /// No description provided for @authOrDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get authOrDivider;

  /// No description provided for @authNoAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Sign up'**
  String get authNoAccountPrompt;

  /// No description provided for @authHaveAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get authHaveAccountPrompt;

  /// No description provided for @authPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match'**
  String get authPasswordMismatch;

  /// No description provided for @authInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get authInvalidEmail;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get authPasswordTooShort;

  /// No description provided for @authPasswordNeedsLetterAndNumber.
  ///
  /// In en, this message translates to:
  /// **'Password must include a letter and a number'**
  String get authPasswordNeedsLetterAndNumber;

  /// No description provided for @authAcceptTermsLead.
  ///
  /// In en, this message translates to:
  /// **'I agree to the'**
  String get authAcceptTermsLead;

  /// No description provided for @authTermsLink.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get authTermsLink;

  /// No description provided for @authAcceptTermsAnd.
  ///
  /// In en, this message translates to:
  /// **'and the'**
  String get authAcceptTermsAnd;

  /// No description provided for @authPrivacyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get authPrivacyLink;

  /// No description provided for @authMustAcceptTerms.
  ///
  /// In en, this message translates to:
  /// **'Please accept the Terms and the Privacy Policy to create an account'**
  String get authMustAcceptTerms;

  /// No description provided for @settingsDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get settingsDeleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This erases your plan, shopping list, favourites, cooked log, nutrition profile and progress, along with the account itself. It cannot be undone, and an active Molokheya+ subscription is not cancelled by it: cancel that in Google Play or the App Store first, or you will keep being charged.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE to confirm'**
  String get deleteAccountConfirmHint;

  /// No description provided for @deleteAccountConfirmWord.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get deleteAccountConfirmWord;

  /// No description provided for @deleteAccountCta.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountCta;

  /// No description provided for @deleteAccountNeedsRecentLogin.
  ///
  /// In en, this message translates to:
  /// **'For your security, sign out and sign back in, then try again.'**
  String get deleteAccountNeedsRecentLogin;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the account: {message}'**
  String deleteAccountFailed(Object message);

  /// No description provided for @portionsSaveThisMeal.
  ///
  /// In en, this message translates to:
  /// **'Save for this meal'**
  String get portionsSaveThisMeal;

  /// No description provided for @portionsSaveAllMeals.
  ///
  /// In en, this message translates to:
  /// **'Save for all meals'**
  String get portionsSaveAllMeals;

  /// No description provided for @portionsSavedThisMeal.
  ///
  /// In en, this message translates to:
  /// **'This recipe will open at {count} from now on.'**
  String portionsSavedThisMeal(Object count);

  /// No description provided for @portionsSavedAllMeals.
  ///
  /// In en, this message translates to:
  /// **'Recipes will open at {count} from now on.'**
  String portionsSavedAllMeals(Object count);

  /// No description provided for @waitlistRewardGranted.
  ///
  /// In en, this message translates to:
  /// **'You joined the waitlist, so {count} days of Molokheya+ are on your account.'**
  String waitlistRewardGranted(Object count);

  /// No description provided for @legalContactCta.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get legalContactCta;

  /// No description provided for @authMarketingOptIn.
  ///
  /// In en, this message translates to:
  /// **'Send me occasional emails about new recipes and features. Optional, and you can stop any time.'**
  String get authMarketingOptIn;

  /// No description provided for @authGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong: {message}'**
  String authGenericError(String message);

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// No description provided for @settingsSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String settingsSignedInAs(String email);

  /// No description provided for @emptyMealsMessage.
  ///
  /// In en, this message translates to:
  /// **'No meals yet. Once the catalog is seeded, they\'ll show up here.'**
  String get emptyMealsMessage;

  /// No description provided for @seeMore.
  ///
  /// In en, this message translates to:
  /// **'See more'**
  String get seeMore;

  /// No description provided for @seeLess.
  ///
  /// In en, this message translates to:
  /// **'See less'**
  String get seeLess;

  /// No description provided for @categoryBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get categoryBreakfast;

  /// No description provided for @categoryMainDish.
  ///
  /// In en, this message translates to:
  /// **'Main Dish'**
  String get categoryMainDish;

  /// No description provided for @categorySide.
  ///
  /// In en, this message translates to:
  /// **'Side'**
  String get categorySide;

  /// No description provided for @categorySoupStew.
  ///
  /// In en, this message translates to:
  /// **'Soup & Stew'**
  String get categorySoupStew;

  /// No description provided for @categoryDessert.
  ///
  /// In en, this message translates to:
  /// **'Dessert'**
  String get categoryDessert;

  /// No description provided for @prepTimeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min prep'**
  String prepTimeMinutes(int minutes);

  /// No description provided for @cookTimeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min cook'**
  String cookTimeMinutes(int minutes);

  /// No description provided for @servingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Servings'**
  String get servingsLabel;

  /// No description provided for @ingredientsHeading.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get ingredientsHeading;

  /// No description provided for @stepsHeading.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get stepsHeading;

  /// No description provided for @viewFullRecipeCta.
  ///
  /// In en, this message translates to:
  /// **'View full recipe'**
  String get viewFullRecipeCta;

  /// No description provided for @addToPlanButton.
  ///
  /// In en, this message translates to:
  /// **'Add to weekly plan'**
  String get addToPlanButton;

  /// No description provided for @chooseDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to which day?'**
  String get chooseDayTitle;

  /// No description provided for @clearDay.
  ///
  /// In en, this message translates to:
  /// **'Clear this day'**
  String get clearDay;

  /// No description provided for @mealAddedToDay.
  ///
  /// In en, this message translates to:
  /// **'Added to {day}'**
  String mealAddedToDay(String day);

  /// No description provided for @planTitle.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get planTitle;

  /// No description provided for @tapToChoose.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose a meal'**
  String get tapToChoose;

  /// No description provided for @addMealToDay.
  ///
  /// In en, this message translates to:
  /// **'Add a meal'**
  String get addMealToDay;

  /// No description provided for @chooseCategoryPrompt.
  ///
  /// In en, this message translates to:
  /// **'Pick a category'**
  String get chooseCategoryPrompt;

  /// No description provided for @generateShoppingListButton.
  ///
  /// In en, this message translates to:
  /// **'Generate shopping list'**
  String get generateShoppingListButton;

  /// No description provided for @selectAllDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'All days'**
  String get selectAllDaysLabel;

  /// No description provided for @selectAllDaysHint.
  ///
  /// In en, this message translates to:
  /// **'Uncheck a day to leave it out of the shopping list.'**
  String get selectAllDaysHint;

  /// No description provided for @emptyPlanMessage.
  ///
  /// In en, this message translates to:
  /// **'No meals planned yet. Tap a day to add one.'**
  String get emptyPlanMessage;

  /// No description provided for @autoManagedPlanBanner.
  ///
  /// In en, this message translates to:
  /// **'Auto-planned for you every week from your Egyptian Diet profile. Edit your profile to change what shows up.'**
  String get autoManagedPlanBanner;

  /// No description provided for @premiumNoPlanYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Create your Egyptian Diet profile to get a personalized weekly plan, automatically.'**
  String get premiumNoPlanYetMessage;

  /// No description provided for @regeneratePlanTooltip.
  ///
  /// In en, this message translates to:
  /// **'Regenerate this week\'s plan'**
  String get regeneratePlanTooltip;

  /// No description provided for @noSuitableMealForDayMessage.
  ///
  /// In en, this message translates to:
  /// **'No meal matched your profile for this day.'**
  String get noSuitableMealForDayMessage;

  /// No description provided for @rerollMealTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pick something different'**
  String get rerollMealTooltip;

  /// No description provided for @changeMealCta.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeMealCta;

  /// No description provided for @noAlternativeMealMessage.
  ///
  /// In en, this message translates to:
  /// **'No other meal fits your profile here right now.'**
  String get noAlternativeMealMessage;

  /// No description provided for @shoppingListTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping List'**
  String get shoppingListTitle;

  /// No description provided for @addItemButton.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItemButton;

  /// No description provided for @addItemDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add an item'**
  String get addItemDialogTitle;

  /// No description provided for @addItemHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Paper towels'**
  String get addItemHint;

  /// No description provided for @shareListButton.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareListButton;

  /// No description provided for @emptyShoppingListMessage.
  ///
  /// In en, this message translates to:
  /// **'Your shopping list is empty. Generate it from your weekly plan.'**
  String get emptyShoppingListMessage;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeItem;

  /// No description provided for @shoppingListEstimatedTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated total'**
  String get shoppingListEstimatedTotalLabel;

  /// Under the shopping list total. The planner week total counts whole dishes; this counts the ingredients being bought, so the two differ by design and this says which is which.
  ///
  /// In en, this message translates to:
  /// **'ingredients on this list, at the servings set per dish'**
  String get shoppingListTotalCaption;

  /// No description provided for @shoppingListCostIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Some items don\'t have a price yet, so this total is a partial estimate.'**
  String get shoppingListCostIncomplete;

  /// No description provided for @searchIngredientTitle.
  ///
  /// In en, this message translates to:
  /// **'Find an ingredient'**
  String get searchIngredientTitle;

  /// No description provided for @searchIngredientHint.
  ///
  /// In en, this message translates to:
  /// **'Search for an ingredient…'**
  String get searchIngredientHint;

  /// No description provided for @usuallyAvailableAt.
  ///
  /// In en, this message translates to:
  /// **'Usually available at'**
  String get usuallyAvailableAt;

  /// No description provided for @noIngredientResults.
  ///
  /// In en, this message translates to:
  /// **'No ingredients found.'**
  String get noIngredientResults;

  /// No description provided for @searchStartPrompt.
  ///
  /// In en, this message translates to:
  /// **'Start typing to find an ingredient and where to buy it.'**
  String get searchStartPrompt;

  /// No description provided for @openInMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get openInMaps;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @languageSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSectionTitle;

  /// No description provided for @aboutSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSectionTitle;

  /// No description provided for @aboutBody.
  ///
  /// In en, this message translates to:
  /// **'Molokheya helps you plan a week of classic Egyptian meals and turns your plan into a shopping list automatically, so you\'re never standing in the kitchen wondering what\'s for dinner or what you\'re missing.'**
  String get aboutBody;

  /// No description provided for @aboutBodyPremium.
  ///
  /// In en, this message translates to:
  /// **'With Molokheya+, it goes further: tell us your goals and we build a personalized weekly nutrition plan with exact calories, macros, and portions for every meal, and keep it up to date as your needs change.'**
  String get aboutBodyPremium;

  /// No description provided for @aboutBodyPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Every recipe is real home-style Egyptian cooking, never AI-generated. Your profile and progress data stay private to your account. The optional assistant is the one exception: see the Privacy Policy.'**
  String get aboutBodyPrivacy;

  /// No description provided for @daySat.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get daySat;

  /// No description provided for @daySun.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get daySun;

  /// No description provided for @dayMon.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get dayMon;

  /// No description provided for @dayTue.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get dayTue;

  /// No description provided for @dayWed.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get dayWed;

  /// No description provided for @dayThu.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get dayThu;

  /// No description provided for @dayFri.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get dayFri;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @doneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneButton;

  /// No description provided for @storeCategorySupermarket.
  ///
  /// In en, this message translates to:
  /// **'Supermarket'**
  String get storeCategorySupermarket;

  /// No description provided for @storeCategorySouk.
  ///
  /// In en, this message translates to:
  /// **'Local Souk / Greengrocer'**
  String get storeCategorySouk;

  /// No description provided for @storeCategoryButcher.
  ///
  /// In en, this message translates to:
  /// **'Butcher'**
  String get storeCategoryButcher;

  /// No description provided for @storeCategorySpiceShop.
  ///
  /// In en, this message translates to:
  /// **'Spice Shop'**
  String get storeCategorySpiceShop;

  /// No description provided for @storeCategoryBakery.
  ///
  /// In en, this message translates to:
  /// **'Bakery'**
  String get storeCategoryBakery;

  /// No description provided for @storeCategoryFishmonger.
  ///
  /// In en, this message translates to:
  /// **'Fishmonger'**
  String get storeCategoryFishmonger;

  /// No description provided for @sectionProduce.
  ///
  /// In en, this message translates to:
  /// **'Produce'**
  String get sectionProduce;

  /// No description provided for @sectionMeatPoultry.
  ///
  /// In en, this message translates to:
  /// **'Meat & Poultry'**
  String get sectionMeatPoultry;

  /// No description provided for @sectionFish.
  ///
  /// In en, this message translates to:
  /// **'Fish'**
  String get sectionFish;

  /// No description provided for @sectionDairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy'**
  String get sectionDairy;

  /// No description provided for @sectionPantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get sectionPantry;

  /// No description provided for @sectionSpice.
  ///
  /// In en, this message translates to:
  /// **'Spices'**
  String get sectionSpice;

  /// No description provided for @sectionLegume.
  ///
  /// In en, this message translates to:
  /// **'Legumes & Dried Beans'**
  String get sectionLegume;

  /// No description provided for @sectionBreadGrain.
  ///
  /// In en, this message translates to:
  /// **'Bread & Grains'**
  String get sectionBreadGrain;

  /// No description provided for @sectionOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get sectionOther;

  /// No description provided for @addSheetHiddenNote.
  ///
  /// In en, this message translates to:
  /// **'Meals that clash with your profile are hidden.'**
  String get addSheetHiddenNote;

  /// No description provided for @addSheetFitsDay.
  ///
  /// In en, this message translates to:
  /// **'fits today\'s target'**
  String get addSheetFitsDay;

  /// No description provided for @addSheetOverDay.
  ///
  /// In en, this message translates to:
  /// **'over today\'s target'**
  String get addSheetOverDay;

  /// No description provided for @addSheetRemainingCalories.
  ///
  /// In en, this message translates to:
  /// **'{amount} left for today'**
  String addSheetRemainingCalories(String amount);

  /// Replaces addSheetRemainingCalories once the day is already past its calorie target, so the number never shows with a minus sign.
  ///
  /// In en, this message translates to:
  /// **'{amount} over today\'s target'**
  String addSheetOverCalories(String amount);

  /// No description provided for @shoppingListViewByMeal.
  ///
  /// In en, this message translates to:
  /// **'By meal'**
  String get shoppingListViewByMeal;

  /// No description provided for @shoppingListViewCombined.
  ///
  /// In en, this message translates to:
  /// **'Combined'**
  String get shoppingListViewCombined;

  /// Trailing note on a combined shopping line: how many planned meals it is summed across.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{for 1 meal} other{for {count} meals}}'**
  String shoppingListUsedInMeals(int count);

  /// No description provided for @progressSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save this entry. Please try again.'**
  String get progressSaveFailed;

  /// No description provided for @progressWaistRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a waist between {min} and {max} cm'**
  String progressWaistRangeError(int min, int max);

  /// No description provided for @progressBodyFatRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter body fat between {min}% and {max}%'**
  String progressBodyFatRangeError(int min, int max);

  /// No description provided for @nutritionProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'My Nutrition Profile'**
  String get nutritionProfileTitle;

  /// No description provided for @nutritionCreateCta.
  ///
  /// In en, this message translates to:
  /// **'Create My Nutrition Profile'**
  String get nutritionCreateCta;

  /// No description provided for @nutritionEditCta.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get nutritionEditCta;

  /// No description provided for @viewProgressTooltip.
  ///
  /// In en, this message translates to:
  /// **'View progress'**
  String get viewProgressTooltip;

  /// No description provided for @nutritionResetCta.
  ///
  /// In en, this message translates to:
  /// **'Reset Profile'**
  String get nutritionResetCta;

  /// No description provided for @nutritionDeleteCta.
  ///
  /// In en, this message translates to:
  /// **'Delete Nutrition Profile'**
  String get nutritionDeleteCta;

  /// No description provided for @nutritionDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This will delete your nutrition profile. Your saved recipes and weekly plan will not be affected.'**
  String get nutritionDeleteConfirmMessage;

  /// No description provided for @nutritionSaveCta.
  ///
  /// In en, this message translates to:
  /// **'Save Profile'**
  String get nutritionSaveCta;

  /// No description provided for @nutritionSectionBasicInfo.
  ///
  /// In en, this message translates to:
  /// **'Basic Information'**
  String get nutritionSectionBasicInfo;

  /// No description provided for @nutritionAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get nutritionAge;

  /// No description provided for @nutritionHeightCm.
  ///
  /// In en, this message translates to:
  /// **'Height (cm)'**
  String get nutritionHeightCm;

  /// No description provided for @nutritionCurrentWeightKg.
  ///
  /// In en, this message translates to:
  /// **'Current weight (kg)'**
  String get nutritionCurrentWeightKg;

  /// No description provided for @nutritionTargetWeightKg.
  ///
  /// In en, this message translates to:
  /// **'Target weight (kg, optional)'**
  String get nutritionTargetWeightKg;

  /// No description provided for @nutritionFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get nutritionFieldRequired;

  /// No description provided for @nutritionAgeRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter an age between {min} and {max}'**
  String nutritionAgeRangeError(int min, int max);

  /// No description provided for @nutritionHeightRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a height between {min} and {max} cm'**
  String nutritionHeightRangeError(int min, int max);

  /// No description provided for @nutritionWeightRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a weight between {min} and {max} kg'**
  String nutritionWeightRangeError(int min, int max);

  /// No description provided for @nutritionSex.
  ///
  /// In en, this message translates to:
  /// **'Biological sex'**
  String get nutritionSex;

  /// No description provided for @nutritionSexNote.
  ///
  /// In en, this message translates to:
  /// **'Used only for calorie calculations'**
  String get nutritionSexNote;

  /// No description provided for @nutritionSexMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get nutritionSexMale;

  /// No description provided for @nutritionSexFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get nutritionSexFemale;

  /// No description provided for @nutritionActivityLevelTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity Level'**
  String get nutritionActivityLevelTitle;

  /// No description provided for @activitySedentary.
  ///
  /// In en, this message translates to:
  /// **'Sedentary'**
  String get activitySedentary;

  /// No description provided for @activitySedentaryDesc.
  ///
  /// In en, this message translates to:
  /// **'Little or no exercise, a desk job'**
  String get activitySedentaryDesc;

  /// No description provided for @activityLightlyActive.
  ///
  /// In en, this message translates to:
  /// **'Lightly active'**
  String get activityLightlyActive;

  /// No description provided for @activityLightlyActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Light exercise 1-3 days a week'**
  String get activityLightlyActiveDesc;

  /// No description provided for @activityModeratelyActive.
  ///
  /// In en, this message translates to:
  /// **'Moderately active'**
  String get activityModeratelyActive;

  /// No description provided for @activityModeratelyActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Moderate exercise 3-5 days a week'**
  String get activityModeratelyActiveDesc;

  /// No description provided for @activityVeryActive.
  ///
  /// In en, this message translates to:
  /// **'Very active'**
  String get activityVeryActive;

  /// No description provided for @activityVeryActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Hard exercise 6-7 days a week'**
  String get activityVeryActiveDesc;

  /// No description provided for @activityExtremelyActive.
  ///
  /// In en, this message translates to:
  /// **'Extremely active'**
  String get activityExtremelyActive;

  /// No description provided for @activityExtremelyActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Very hard training or a physical job, sometimes twice a day'**
  String get activityExtremelyActiveDesc;

  /// No description provided for @nutritionGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Goal'**
  String get nutritionGoalTitle;

  /// No description provided for @goalMaintain.
  ///
  /// In en, this message translates to:
  /// **'Maintain weight'**
  String get goalMaintain;

  /// No description provided for @goalLoseGradually.
  ///
  /// In en, this message translates to:
  /// **'Lose weight gradually'**
  String get goalLoseGradually;

  /// No description provided for @goalGainGradually.
  ///
  /// In en, this message translates to:
  /// **'Gain weight gradually'**
  String get goalGainGradually;

  /// No description provided for @goalCustom.
  ///
  /// In en, this message translates to:
  /// **'Use custom nutrition targets'**
  String get goalCustom;

  /// No description provided for @nutritionCalculatedTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'Estimated Daily Target'**
  String get nutritionCalculatedTargetTitle;

  /// No description provided for @nutritionCalculationExplanationTitle.
  ///
  /// In en, this message translates to:
  /// **'Calorie breakdown'**
  String get nutritionCalculationExplanationTitle;

  /// No description provided for @nutritionSeeCalculationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See the numbers behind your estimate'**
  String get nutritionSeeCalculationSubtitle;

  /// No description provided for @nutritionAdvancedLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'More limits (optional)'**
  String get nutritionAdvancedLimitsTitle;

  /// No description provided for @nutritionRestingCalories.
  ///
  /// In en, this message translates to:
  /// **'Estimated resting calorie needs'**
  String get nutritionRestingCalories;

  /// No description provided for @nutritionActivityAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Activity-adjusted estimate'**
  String get nutritionActivityAdjustment;

  /// No description provided for @nutritionGoalAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Goal adjustment'**
  String get nutritionGoalAdjustment;

  /// No description provided for @nutritionFinalEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated daily calorie target'**
  String get nutritionFinalEstimate;

  /// No description provided for @nutritionBelowSafetyFloorWarning.
  ///
  /// In en, this message translates to:
  /// **'This calculated value is quite low, so we\'ve suggested a safer minimum instead. Consider using a manual target or speaking with a qualified dietitian or doctor.'**
  String get nutritionBelowSafetyFloorWarning;

  /// No description provided for @nutritionEstimateNotPrescription.
  ///
  /// In en, this message translates to:
  /// **'These are estimates for general informational purposes, not a medical prescription.'**
  String get nutritionEstimateNotPrescription;

  /// No description provided for @nutritionManualModeToggle.
  ///
  /// In en, this message translates to:
  /// **'Set my own targets manually'**
  String get nutritionManualModeToggle;

  /// No description provided for @nutritionDailyCalories.
  ///
  /// In en, this message translates to:
  /// **'Daily calories (kcal)'**
  String get nutritionDailyCalories;

  /// No description provided for @nutritionDailyProtein.
  ///
  /// In en, this message translates to:
  /// **'Daily protein (g)'**
  String get nutritionDailyProtein;

  /// No description provided for @nutritionDailyCarbs.
  ///
  /// In en, this message translates to:
  /// **'Daily carbohydrates (g)'**
  String get nutritionDailyCarbs;

  /// No description provided for @nutritionDailyFat.
  ///
  /// In en, this message translates to:
  /// **'Daily fat (g)'**
  String get nutritionDailyFat;

  /// No description provided for @nutritionDailyFiber.
  ///
  /// In en, this message translates to:
  /// **'Daily fiber (g)'**
  String get nutritionDailyFiber;

  /// No description provided for @nutritionSodiumLimit.
  ///
  /// In en, this message translates to:
  /// **'Sodium limit (mg, optional)'**
  String get nutritionSodiumLimit;

  /// No description provided for @nutritionSugarLimit.
  ///
  /// In en, this message translates to:
  /// **'Sugar limit (g, optional)'**
  String get nutritionSugarLimit;

  /// No description provided for @nutritionSatFatLimit.
  ///
  /// In en, this message translates to:
  /// **'Saturated fat limit (g, optional)'**
  String get nutritionSatFatLimit;

  /// No description provided for @nutritionAllergiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Allergies & Intolerances'**
  String get nutritionAllergiesTitle;

  /// No description provided for @nutritionAllergiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap anything you need to avoid. Skip this if none apply.'**
  String get nutritionAllergiesSubtitle;

  /// No description provided for @nutritionPreferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Dietary Preferences'**
  String get nutritionPreferencesTitle;

  /// No description provided for @nutritionPreferencesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional: pick any that match how you like to eat.'**
  String get nutritionPreferencesSubtitle;

  /// No description provided for @nutritionReligiousTitle.
  ///
  /// In en, this message translates to:
  /// **'Religious & Ingredient Preferences'**
  String get nutritionReligiousTitle;

  /// No description provided for @nutritionReligiousSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional dietary rules some people follow.'**
  String get nutritionReligiousSubtitle;

  /// No description provided for @nutritionNoneSelected.
  ///
  /// In en, this message translates to:
  /// **'None selected'**
  String get nutritionNoneSelected;

  /// No description provided for @nutritionSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String nutritionSelectedCount(int count);

  /// No description provided for @allergyLactoseIntolerance.
  ///
  /// In en, this message translates to:
  /// **'Lactose intolerance'**
  String get allergyLactoseIntolerance;

  /// No description provided for @allergyMilkAllergy.
  ///
  /// In en, this message translates to:
  /// **'Milk allergy'**
  String get allergyMilkAllergy;

  /// No description provided for @allergyEggAllergy.
  ///
  /// In en, this message translates to:
  /// **'Egg allergy'**
  String get allergyEggAllergy;

  /// No description provided for @allergyGlutenAvoidance.
  ///
  /// In en, this message translates to:
  /// **'Gluten intolerance or avoidance'**
  String get allergyGlutenAvoidance;

  /// No description provided for @allergyWheatAllergy.
  ///
  /// In en, this message translates to:
  /// **'Wheat allergy'**
  String get allergyWheatAllergy;

  /// No description provided for @allergyPeanutAllergy.
  ///
  /// In en, this message translates to:
  /// **'Peanut allergy'**
  String get allergyPeanutAllergy;

  /// No description provided for @allergyTreeNutAllergy.
  ///
  /// In en, this message translates to:
  /// **'Tree-nut allergy'**
  String get allergyTreeNutAllergy;

  /// No description provided for @allergySesameAllergy.
  ///
  /// In en, this message translates to:
  /// **'Sesame allergy'**
  String get allergySesameAllergy;

  /// No description provided for @allergySoyAllergy.
  ///
  /// In en, this message translates to:
  /// **'Soy allergy'**
  String get allergySoyAllergy;

  /// No description provided for @allergyFishAllergy.
  ///
  /// In en, this message translates to:
  /// **'Fish allergy'**
  String get allergyFishAllergy;

  /// No description provided for @allergyShellfishAllergy.
  ///
  /// In en, this message translates to:
  /// **'Shellfish allergy'**
  String get allergyShellfishAllergy;

  /// No description provided for @prefVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get prefVegetarian;

  /// No description provided for @prefVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get prefVegan;

  /// No description provided for @prefPescatarian.
  ///
  /// In en, this message translates to:
  /// **'Pescatarian'**
  String get prefPescatarian;

  /// No description provided for @prefNoRedMeat.
  ///
  /// In en, this message translates to:
  /// **'No red meat'**
  String get prefNoRedMeat;

  /// No description provided for @prefNoPoultry.
  ///
  /// In en, this message translates to:
  /// **'No poultry'**
  String get prefNoPoultry;

  /// No description provided for @prefNoSeafood.
  ///
  /// In en, this message translates to:
  /// **'No seafood'**
  String get prefNoSeafood;

  /// No description provided for @prefLowFat.
  ///
  /// In en, this message translates to:
  /// **'Low fat'**
  String get prefLowFat;

  /// No description provided for @prefLowSatFat.
  ///
  /// In en, this message translates to:
  /// **'Low saturated fat'**
  String get prefLowSatFat;

  /// No description provided for @prefLowSodium.
  ///
  /// In en, this message translates to:
  /// **'Low sodium'**
  String get prefLowSodium;

  /// No description provided for @prefLowSugar.
  ///
  /// In en, this message translates to:
  /// **'Low sugar'**
  String get prefLowSugar;

  /// No description provided for @prefHighProtein.
  ///
  /// In en, this message translates to:
  /// **'High protein'**
  String get prefHighProtein;

  /// No description provided for @prefHighFiber.
  ///
  /// In en, this message translates to:
  /// **'High fiber'**
  String get prefHighFiber;

  /// No description provided for @prefLowerCarb.
  ///
  /// In en, this message translates to:
  /// **'Lower carbohydrate'**
  String get prefLowerCarb;

  /// No description provided for @religHalalOnly.
  ///
  /// In en, this message translates to:
  /// **'Halal ingredients only'**
  String get religHalalOnly;

  /// No description provided for @religNoPork.
  ///
  /// In en, this message translates to:
  /// **'No pork-derived ingredients'**
  String get religNoPork;

  /// No description provided for @religSyamiFasting.
  ///
  /// In en, this message translates to:
  /// **'Syami (Coptic Christian fasting)'**
  String get religSyamiFasting;

  /// No description provided for @nutritionExcludedIngredientsTitle.
  ///
  /// In en, this message translates to:
  /// **'Excluded Ingredients'**
  String get nutritionExcludedIngredientsTitle;

  /// No description provided for @nutritionExcludedIngredientsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll never include these in your plan.'**
  String get nutritionExcludedIngredientsSubtitle;

  /// No description provided for @nutritionDislikedIngredientsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ingredients You Dislike'**
  String get nutritionDislikedIngredientsTitle;

  /// No description provided for @nutritionDislikedIngredientsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Also kept out of your plan, as a separate list for things you\'d simply rather not eat.'**
  String get nutritionDislikedIngredientsSubtitle;

  /// No description provided for @nutritionAddIngredient.
  ///
  /// In en, this message translates to:
  /// **'Add ingredient'**
  String get nutritionAddIngredient;

  /// No description provided for @nutritionDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Please note'**
  String get nutritionDisclaimerTitle;

  /// No description provided for @nutritionDisclaimerBody.
  ///
  /// In en, this message translates to:
  /// **'Nutrition values and daily targets are estimates for general informational purposes. They are not medical advice. People with medical conditions, allergies, pregnancy, eating disorders, or specialized nutritional needs should consult a qualified healthcare professional.'**
  String get nutritionDisclaimerBody;

  /// No description provided for @nutritionUnder18Label.
  ///
  /// In en, this message translates to:
  /// **'I am under 18'**
  String get nutritionUnder18Label;

  /// No description provided for @nutritionPregnantLabel.
  ///
  /// In en, this message translates to:
  /// **'I am pregnant or breastfeeding'**
  String get nutritionPregnantLabel;

  /// No description provided for @nutritionMedicalDietLabel.
  ///
  /// In en, this message translates to:
  /// **'I follow a medically prescribed diet'**
  String get nutritionMedicalDietLabel;

  /// No description provided for @nutritionSafetyRedirectMessage.
  ///
  /// In en, this message translates to:
  /// **'Based on what you\'ve told us, we recommend manual targets and a conversation with a qualified professional instead of an automatic calculation.'**
  String get nutritionSafetyRedirectMessage;

  /// No description provided for @nutritionNoProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s build your plan'**
  String get nutritionNoProfileTitle;

  /// No description provided for @nutritionNoProfileBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us your goals, activity level, and any dietary needs, and we\'ll turn it into a personalized weekly meal plan with exact calories, macros, and portions, ready in a couple of minutes.'**
  String get nutritionNoProfileBody;

  /// No description provided for @nutritionSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get nutritionSectionTitle;

  /// No description provided for @nutritionServingSize.
  ///
  /// In en, this message translates to:
  /// **'Serving size'**
  String get nutritionServingSize;

  /// No description provided for @nutritionServings.
  ///
  /// In en, this message translates to:
  /// **'Servings'**
  String get nutritionServings;

  /// No description provided for @nutritionCalories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get nutritionCalories;

  /// No description provided for @nutritionProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get nutritionProtein;

  /// No description provided for @nutritionCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbohydrates'**
  String get nutritionCarbs;

  /// No description provided for @nutritionFat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get nutritionFat;

  /// No description provided for @nutritionSatFat.
  ///
  /// In en, this message translates to:
  /// **'Saturated fat'**
  String get nutritionSatFat;

  /// No description provided for @nutritionFiber.
  ///
  /// In en, this message translates to:
  /// **'Fiber'**
  String get nutritionFiber;

  /// No description provided for @nutritionSugar.
  ///
  /// In en, this message translates to:
  /// **'Sugar'**
  String get nutritionSugar;

  /// No description provided for @nutritionSodium.
  ///
  /// In en, this message translates to:
  /// **'Sodium'**
  String get nutritionSodium;

  /// No description provided for @nutritionDataIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Nutrition information is awaiting review.'**
  String get nutritionDataIncomplete;

  /// No description provided for @nutritionPerServing.
  ///
  /// In en, this message translates to:
  /// **'Per serving'**
  String get nutritionPerServing;

  /// No description provided for @nutritionForYourServing.
  ///
  /// In en, this message translates to:
  /// **'For your serving'**
  String get nutritionForYourServing;

  /// No description provided for @costLabel.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get costLabel;

  /// No description provided for @costSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Estimated Cost'**
  String get costSectionTitle;

  /// No description provided for @costForYourServing.
  ///
  /// In en, this message translates to:
  /// **'For your serving'**
  String get costForYourServing;

  /// No description provided for @costDataIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Cost estimate not yet available for this recipe.'**
  String get costDataIncomplete;

  /// No description provided for @costPerServingCaption.
  ///
  /// In en, this message translates to:
  /// **'per serving, estimated'**
  String get costPerServingCaption;

  /// No description provided for @costPerServingShortCaption.
  ///
  /// In en, this message translates to:
  /// **'per serving'**
  String get costPerServingShortCaption;

  /// No description provided for @costAmountEgp.
  ///
  /// In en, this message translates to:
  /// **'{amount} EGP'**
  String costAmountEgp(String amount);

  /// No description provided for @weekCostTitle.
  ///
  /// In en, this message translates to:
  /// **'This week\'s plan'**
  String get weekCostTitle;

  /// No description provided for @weekCostCaption.
  ///
  /// In en, this message translates to:
  /// **'estimated, whole dishes'**
  String get weekCostCaption;

  /// No description provided for @weekCostPartialNote.
  ///
  /// In en, this message translates to:
  /// **'{priced} of {planned} planned meals have a price so far, so this is a partial estimate.'**
  String weekCostPartialNote(int priced, int planned);

  /// No description provided for @weekCostNonePriced.
  ///
  /// In en, this message translates to:
  /// **'None of this week\'s meals have a cost estimate yet.'**
  String get weekCostNonePriced;

  /// No description provided for @homeWeekCostLine.
  ///
  /// In en, this message translates to:
  /// **'This week\'s dishes: about {amount}'**
  String homeWeekCostLine(String amount);

  /// No description provided for @homeWeekCostPartial.
  ///
  /// In en, this message translates to:
  /// **'This week\'s dishes: about {amount} so far'**
  String homeWeekCostPartial(String amount);

  /// No description provided for @budgetMealFinderTitle.
  ///
  /// In en, this message translates to:
  /// **'Meals within your budget'**
  String get budgetMealFinderTitle;

  /// No description provided for @budgetMealFinderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you have to spend, and we\'ll find meals that fit.'**
  String get budgetMealFinderSubtitle;

  /// No description provided for @budgetMealFinderCta.
  ///
  /// In en, this message translates to:
  /// **'Find meals'**
  String get budgetMealFinderCta;

  /// No description provided for @budgetMealFinderAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'How much do you have? (EGP)'**
  String get budgetMealFinderAmountLabel;

  /// No description provided for @budgetMealFinderCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Meal type'**
  String get budgetMealFinderCategoryLabel;

  /// No description provided for @budgetMealFinderCategoryAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get budgetMealFinderCategoryAny;

  /// No description provided for @budgetMealFinderEmptyResults.
  ///
  /// In en, this message translates to:
  /// **'No meals fit that budget yet. Try a higher amount.'**
  String get budgetMealFinderEmptyResults;

  /// No description provided for @budgetMealFinderNoInput.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount to see meals you can afford.'**
  String get budgetMealFinderNoInput;

  /// No description provided for @budgetMealFinderCostNote.
  ///
  /// In en, this message translates to:
  /// **'Every recipe shows its estimated cost per serving, free to start.'**
  String get budgetMealFinderCostNote;

  /// No description provided for @nutritionBudgetSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget (optional)'**
  String get nutritionBudgetSectionTitle;

  /// No description provided for @nutritionBudgetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set a spending limit and we\'ll keep your plan within it.'**
  String get nutritionBudgetSubtitle;

  /// No description provided for @nutritionBudgetAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount (EGP)'**
  String get nutritionBudgetAmountLabel;

  /// No description provided for @nutritionBudgetPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Per'**
  String get nutritionBudgetPeriodLabel;

  /// No description provided for @nutritionBudgetPeriodMeal.
  ///
  /// In en, this message translates to:
  /// **'Meal'**
  String get nutritionBudgetPeriodMeal;

  /// No description provided for @nutritionBudgetPeriodDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get nutritionBudgetPeriodDay;

  /// No description provided for @nutritionBudgetPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get nutritionBudgetPeriodWeek;

  /// No description provided for @nutritionBudgetPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get nutritionBudgetPeriodMonth;

  /// No description provided for @allergenBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Allergen information'**
  String get allergenBannerTitle;

  /// No description provided for @allergenBannerCrossContamination.
  ///
  /// In en, this message translates to:
  /// **'This kitchen may prepare other dishes containing allergens not listed here.'**
  String get allergenBannerCrossContamination;

  /// No description provided for @whyThisFitsYouTitle.
  ///
  /// In en, this message translates to:
  /// **'Why this meal fits you'**
  String get whyThisFitsYouTitle;

  /// No description provided for @doesNotFitProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t fit your profile'**
  String get doesNotFitProfileTitle;

  /// No description provided for @reasonFitsCalorieTarget.
  ///
  /// In en, this message translates to:
  /// **'Fits your calorie target'**
  String get reasonFitsCalorieTarget;

  /// No description provided for @reasonHighProtein.
  ///
  /// In en, this message translates to:
  /// **'High in protein'**
  String get reasonHighProtein;

  /// No description provided for @reasonGoodFiber.
  ///
  /// In en, this message translates to:
  /// **'Good source of fiber'**
  String get reasonGoodFiber;

  /// No description provided for @reasonWithinFatLimit.
  ///
  /// In en, this message translates to:
  /// **'Within your selected fat limit'**
  String get reasonWithinFatLimit;

  /// No description provided for @reasonWithinSatFatLimit.
  ///
  /// In en, this message translates to:
  /// **'Within your saturated fat limit'**
  String get reasonWithinSatFatLimit;

  /// No description provided for @reasonWithinSodiumLimit.
  ///
  /// In en, this message translates to:
  /// **'Within your sodium limit'**
  String get reasonWithinSodiumLimit;

  /// No description provided for @reasonWithinSugarLimit.
  ///
  /// In en, this message translates to:
  /// **'Within your sugar limit'**
  String get reasonWithinSugarLimit;

  /// No description provided for @reasonNutritionDataIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Nutrition information is awaiting review'**
  String get reasonNutritionDataIncomplete;

  /// No description provided for @violatesStrictAllergyReason.
  ///
  /// In en, this message translates to:
  /// **'Contains {allergy}'**
  String violatesStrictAllergyReason(String allergy);

  /// No description provided for @violatesStrictPreferenceReason.
  ///
  /// In en, this message translates to:
  /// **'Conflicts with your {preference} preference'**
  String violatesStrictPreferenceReason(String preference);

  /// No description provided for @violatesExcludedIngredientReason.
  ///
  /// In en, this message translates to:
  /// **'Contains {ingredient}, which you\'ve excluded'**
  String violatesExcludedIngredientReason(String ingredient);

  /// No description provided for @violatesDislikedIngredientReason.
  ///
  /// In en, this message translates to:
  /// **'Contains {ingredient}, which you dislike'**
  String violatesDislikedIngredientReason(String ingredient);

  /// No description provided for @plannerNutritionSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned Nutrition'**
  String get plannerNutritionSummaryTitle;

  /// No description provided for @plannerTargetBelow.
  ///
  /// In en, this message translates to:
  /// **'Below target'**
  String get plannerTargetBelow;

  /// No description provided for @plannerTargetNear.
  ///
  /// In en, this message translates to:
  /// **'Near target'**
  String get plannerTargetNear;

  /// No description provided for @plannerTargetAbove.
  ///
  /// In en, this message translates to:
  /// **'Above target'**
  String get plannerTargetAbove;

  /// No description provided for @substituteIngredientCta.
  ///
  /// In en, this message translates to:
  /// **'Substitute this ingredient'**
  String get substituteIngredientCta;

  /// No description provided for @substituteIngredientTitle.
  ///
  /// In en, this message translates to:
  /// **'Substitute ingredient'**
  String get substituteIngredientTitle;

  /// No description provided for @substituteUseOriginal.
  ///
  /// In en, this message translates to:
  /// **'Use original ingredient'**
  String get substituteUseOriginal;

  /// No description provided for @substituteMayChangeTasteNote.
  ///
  /// In en, this message translates to:
  /// **'May change the taste or texture'**
  String get substituteMayChangeTasteNote;

  /// No description provided for @substitutedBadge.
  ///
  /// In en, this message translates to:
  /// **'Substituted'**
  String get substitutedBadge;

  /// No description provided for @premiumLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Molokheya+'**
  String get premiumLockedTitle;

  /// No description provided for @premiumLockedGenericDescription.
  ///
  /// In en, this message translates to:
  /// **'This feature is part of Molokheya+.'**
  String get premiumLockedGenericDescription;

  /// No description provided for @premiumUnlockCta.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Molokheya+'**
  String get premiumUnlockCta;

  /// No description provided for @subscriptionScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Molokheya+'**
  String get subscriptionScreenTitle;

  /// No description provided for @subscriptionHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Molokheya'**
  String get subscriptionHeroTitle;

  /// No description provided for @subscriptionHeroTagline.
  ///
  /// In en, this message translates to:
  /// **'Your Egyptian diet, personalized: calories, macros, and meals picked to fit you.'**
  String get subscriptionHeroTagline;

  /// No description provided for @subscriptionBenefitsTitle.
  ///
  /// In en, this message translates to:
  /// **'What you get'**
  String get subscriptionBenefitsTitle;

  /// No description provided for @benefitNutritionProfile.
  ///
  /// In en, this message translates to:
  /// **'Personalized calorie & macro targets'**
  String get benefitNutritionProfile;

  /// No description provided for @benefitSmartRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Smart meal recommendations that fit your goals'**
  String get benefitSmartRecommendations;

  /// No description provided for @benefitAllergyFiltering.
  ///
  /// In en, this message translates to:
  /// **'Allergy & dietary restriction filtering'**
  String get benefitAllergyFiltering;

  /// No description provided for @benefitDashboardTracking.
  ///
  /// In en, this message translates to:
  /// **'Weekly nutrition dashboard & macro tracking'**
  String get benefitDashboardTracking;

  /// No description provided for @benefitFiltersSubstitutions.
  ///
  /// In en, this message translates to:
  /// **'Advanced nutrition filters & ingredient substitutions'**
  String get benefitFiltersSubstitutions;

  /// No description provided for @benefitFutureFeatures.
  ///
  /// In en, this message translates to:
  /// **'Future premium features'**
  String get benefitFutureFeatures;

  /// No description provided for @planMonthlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get planMonthlyLabel;

  /// No description provided for @planYearlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get planYearlyLabel;

  /// No description provided for @planYearlySavings.
  ///
  /// In en, this message translates to:
  /// **'Save {percent}%'**
  String planYearlySavings(int percent);

  /// No description provided for @subscribeCta.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribeCta;

  /// No description provided for @restorePurchasesCta.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get restorePurchasesCta;

  /// No description provided for @restorePurchasesSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your purchases have been restored.'**
  String get restorePurchasesSuccess;

  /// No description provided for @restorePurchasesNone.
  ///
  /// In en, this message translates to:
  /// **'No previous purchase was found for this account.'**
  String get restorePurchasesNone;

  /// No description provided for @purchaseErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong completing the purchase. Please try again.'**
  String get purchaseErrorGeneric;

  /// No description provided for @purchaseInProgress.
  ///
  /// In en, this message translates to:
  /// **'Processing...'**
  String get purchaseInProgress;

  /// No description provided for @purchasePreparingCheckout.
  ///
  /// In en, this message translates to:
  /// **'Preparing checkout…'**
  String get purchasePreparingCheckout;

  /// No description provided for @subscriptionPricesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading prices…'**
  String get subscriptionPricesLoading;

  /// No description provided for @subscriptionOptionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get subscriptionOptionUnavailable;

  /// No description provided for @termsOfServiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfServiceLabel;

  /// No description provided for @privacyPolicyLabel.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyLabel;

  /// No description provided for @faqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently Asked Questions'**
  String get faqTitle;

  /// No description provided for @faqQ1.
  ///
  /// In en, this message translates to:
  /// **'Can I cancel anytime?'**
  String get faqQ1;

  /// No description provided for @faqA1.
  ///
  /// In en, this message translates to:
  /// **'Yes, cancel anytime from your device\'s subscription settings. You\'ll keep Molokheya+ until the current billing period ends.'**
  String get faqA1;

  /// No description provided for @faqQ2.
  ///
  /// In en, this message translates to:
  /// **'What happens to my data if I cancel?'**
  String get faqQ2;

  /// No description provided for @faqA2.
  ///
  /// In en, this message translates to:
  /// **'Nothing is deleted. Your nutrition profile, weekly plan, and saved preferences stay exactly as they are. Premium features are simply paused until you subscribe again.'**
  String get faqA2;

  /// No description provided for @faqQ3.
  ///
  /// In en, this message translates to:
  /// **'Is this medical advice?'**
  String get faqQ3;

  /// No description provided for @faqA3.
  ///
  /// In en, this message translates to:
  /// **'No. Molokheya+ gives general nutrition estimates for everyday planning, not medical advice. See the disclaimer on your nutrition profile.'**
  String get faqA3;

  /// No description provided for @faqQ4.
  ///
  /// In en, this message translates to:
  /// **'Which payment methods are supported?'**
  String get faqQ4;

  /// No description provided for @faqA4.
  ///
  /// In en, this message translates to:
  /// **'Whatever payment method is already on file with your Google Play or App Store account.'**
  String get faqA4;

  /// No description provided for @comparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare Plans'**
  String get comparisonTitle;

  /// No description provided for @comparisonSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to see everything included in each plan'**
  String get comparisonSubtitle;

  /// No description provided for @comparisonFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Molokheya'**
  String get comparisonFreeTitle;

  /// No description provided for @comparisonPremiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Molokheya'**
  String get comparisonPremiumTitle;

  /// No description provided for @compareRecipes.
  ///
  /// In en, this message translates to:
  /// **'Egyptian recipes'**
  String get compareRecipes;

  /// No description provided for @compareCategories.
  ///
  /// In en, this message translates to:
  /// **'Recipe categories'**
  String get compareCategories;

  /// No description provided for @compareSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get compareSearch;

  /// No description provided for @compareIngredientsDb.
  ///
  /// In en, this message translates to:
  /// **'Ingredients database'**
  String get compareIngredientsDb;

  /// No description provided for @compareFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get compareFavorites;

  /// No description provided for @compareShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get compareShoppingList;

  /// No description provided for @compareBasicPlanner.
  ///
  /// In en, this message translates to:
  /// **'Basic weekly meal planner'**
  String get compareBasicPlanner;

  /// No description provided for @compareBasicNutrition.
  ///
  /// In en, this message translates to:
  /// **'Basic nutrition information'**
  String get compareBasicNutrition;

  /// No description provided for @comparePersonalizedProfile.
  ///
  /// In en, this message translates to:
  /// **'Personalized nutrition profile'**
  String get comparePersonalizedProfile;

  /// No description provided for @compareDailyCalories.
  ///
  /// In en, this message translates to:
  /// **'Daily calorie calculation'**
  String get compareDailyCalories;

  /// No description provided for @compareMacroTargets.
  ///
  /// In en, this message translates to:
  /// **'Protein, carb & fat targets'**
  String get compareMacroTargets;

  /// No description provided for @compareSmartRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Smart meal recommendations'**
  String get compareSmartRecommendations;

  /// No description provided for @compareAllergyFiltering.
  ///
  /// In en, this message translates to:
  /// **'Allergy & dietary filtering'**
  String get compareAllergyFiltering;

  /// No description provided for @compareWeeklyDashboard.
  ///
  /// In en, this message translates to:
  /// **'Weekly nutrition dashboard'**
  String get compareWeeklyDashboard;

  /// No description provided for @compareMacroTracking.
  ///
  /// In en, this message translates to:
  /// **'Track protein, carbs & fat'**
  String get compareMacroTracking;

  /// No description provided for @compareSubstitutions.
  ///
  /// In en, this message translates to:
  /// **'Ingredient substitutions'**
  String get compareSubstitutions;

  /// No description provided for @compareAdvancedFilters.
  ///
  /// In en, this message translates to:
  /// **'Advanced nutrition filters'**
  String get compareAdvancedFilters;

  /// No description provided for @compareFutureFeatures.
  ///
  /// In en, this message translates to:
  /// **'Future premium features'**
  String get compareFutureFeatures;

  /// No description provided for @currentPlanFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Molokheya'**
  String get currentPlanFreeTitle;

  /// No description provided for @currentPlanFreeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Free Plan'**
  String get currentPlanFreeSubtitle;

  /// No description provided for @currentPlanPremiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Molokheya'**
  String get currentPlanPremiumTitle;

  /// No description provided for @upgradeCta.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get upgradeCta;

  /// No description provided for @activeSubscriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Active Subscription'**
  String get activeSubscriptionLabel;

  /// No description provided for @renewalDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Plus access until {date}'**
  String renewalDateLabel(String date);

  /// No description provided for @manageSubscriptionCta.
  ///
  /// In en, this message translates to:
  /// **'Manage Subscription'**
  String get manageSubscriptionCta;

  /// No description provided for @subscriptionSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscriptionSectionTitle;

  /// No description provided for @promoCodeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Have a promo code?'**
  String get promoCodeSectionTitle;

  /// No description provided for @promoCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get promoCodeHint;

  /// No description provided for @promoCodeRedeemCta.
  ///
  /// In en, this message translates to:
  /// **'Redeem'**
  String get promoCodeRedeemCta;

  /// No description provided for @promoCodeSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success! Molokheya+ is now active for {days} more days.'**
  String promoCodeSuccess(int days);

  /// No description provided for @promoCodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t valid.'**
  String get promoCodeNotFound;

  /// No description provided for @promoCodeInactive.
  ///
  /// In en, this message translates to:
  /// **'That code is no longer active.'**
  String get promoCodeInactive;

  /// No description provided for @promoCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired.'**
  String get promoCodeExpired;

  /// No description provided for @promoCodeLimitReached.
  ///
  /// In en, this message translates to:
  /// **'That code has reached its redemption limit.'**
  String get promoCodeLimitReached;

  /// No description provided for @promoCodeAlreadyRedeemed.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already redeemed this code.'**
  String get promoCodeAlreadyRedeemed;

  /// No description provided for @promoCodeGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong redeeming that code. Please try again.'**
  String get promoCodeGenericError;

  /// No description provided for @creatingPersonalizedPlanMessage.
  ///
  /// In en, this message translates to:
  /// **'Creating your plan…'**
  String get creatingPersonalizedPlanMessage;

  /// No description provided for @creatingPersonalizedPlanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'re preparing meals that fit your goals and lifestyle.'**
  String get creatingPersonalizedPlanSubtitle;

  /// No description provided for @updatingPlanMessage.
  ///
  /// In en, this message translates to:
  /// **'Updating your plan…'**
  String get updatingPlanMessage;

  /// No description provided for @needsChangedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your needs have changed. Updating your plan…'**
  String get needsChangedMessage;

  /// No description provided for @planReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your plan is ready'**
  String get planReadyTitle;

  /// No description provided for @planGenerationErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t create your plan right now. Your profile was saved, please try again.'**
  String get planGenerationErrorMessage;

  /// No description provided for @retryCta.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryCta;

  /// No description provided for @todaysMealsTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s meals'**
  String get todaysMealsTitle;

  /// No description provided for @weeklyPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly plan'**
  String get weeklyPlanTitle;

  /// No description provided for @editProfileCta.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfileCta;

  /// No description provided for @portionLabel.
  ///
  /// In en, this message translates to:
  /// **'Portion'**
  String get portionLabel;

  /// No description provided for @noMealsPlannedTodayMessage.
  ///
  /// In en, this message translates to:
  /// **'No meals planned for today yet.'**
  String get noMealsPlannedTodayMessage;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @addProgressCta.
  ///
  /// In en, this message translates to:
  /// **'Add progress'**
  String get addProgressCta;

  /// No description provided for @progressDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get progressDateLabel;

  /// No description provided for @dailyTargetsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'What we\'re aiming for each day'**
  String get dailyTargetsSectionTitle;

  /// No description provided for @progressWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get progressWeightLabel;

  /// No description provided for @progressMoreDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'More details (optional)'**
  String get progressMoreDetailsTitle;

  /// No description provided for @progressWaistLabel.
  ///
  /// In en, this message translates to:
  /// **'Waist (cm, optional)'**
  String get progressWaistLabel;

  /// No description provided for @progressBodyFatLabel.
  ///
  /// In en, this message translates to:
  /// **'Body fat % (optional)'**
  String get progressBodyFatLabel;

  /// No description provided for @progressNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get progressNoteLabel;

  /// No description provided for @progressSaveCta.
  ///
  /// In en, this message translates to:
  /// **'Save progress'**
  String get progressSaveCta;

  /// No description provided for @progressEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No progress logged yet. Add your first entry to start tracking.'**
  String get progressEmptyMessage;

  /// No description provided for @startingWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Starting weight'**
  String get startingWeightLabel;

  /// No description provided for @currentWeightSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Current weight'**
  String get currentWeightSummaryLabel;

  /// No description provided for @goalWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal weight'**
  String get goalWeightLabel;

  /// Rough pace estimate under the progress stats. Never a promise — see estimateDaysToGoalWeight.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{About 1 week to your goal weight} other{About {count} weeks to your goal weight}}'**
  String timeToGoalWeeks(int count);

  /// Same estimate as timeToGoalWeeks, used once the distance stops reading sensibly in weeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{About 1 month to your goal weight} other{About {count} months to your goal weight}}'**
  String timeToGoalMonths(int count);

  /// Shown instead of the pace estimate once the target is met.
  ///
  /// In en, this message translates to:
  /// **'Goal weight reached: no calorie deficit is being applied.'**
  String get goalWeightReachedNote;

  /// No description provided for @weightChangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight change'**
  String get weightChangeLabel;

  /// No description provided for @recentEntriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent entries'**
  String get recentEntriesTitle;

  /// No description provided for @weightAmountKg.
  ///
  /// In en, this message translates to:
  /// **'{weight} kg'**
  String weightAmountKg(String weight);

  /// No description provided for @kcalAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} kcal'**
  String kcalAmount(String amount);

  /// No description provided for @gramsAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} g'**
  String gramsAmount(String amount);

  /// No description provided for @milligramsAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} mg'**
  String milligramsAmount(String amount);

  /// No description provided for @progressCelebrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Amazing progress!'**
  String get progressCelebrationTitle;

  /// No description provided for @progressCloserToGoalMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'re {kg} kg closer to your goal.'**
  String progressCloserToGoalMessage(String kg);

  /// No description provided for @progressSteadyMessage.
  ///
  /// In en, this message translates to:
  /// **'Nice and steady, right where you want to be.'**
  String get progressSteadyMessage;

  /// No description provided for @celebrationDismissCta.
  ///
  /// In en, this message translates to:
  /// **'Nice!'**
  String get celebrationDismissCta;

  /// No description provided for @dailyCalorieTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily calorie target'**
  String get dailyCalorieTargetLabel;

  /// No description provided for @proteinTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Protein target'**
  String get proteinTargetLabel;

  /// No description provided for @carbTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Carb target'**
  String get carbTargetLabel;

  /// No description provided for @fatTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Fat target'**
  String get fatTargetLabel;

  /// No description provided for @activityLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'Activity level'**
  String get activityLevelLabel;

  /// No description provided for @customTargetsExplanationNote.
  ///
  /// In en, this message translates to:
  /// **'Custom targets are controlled manually. Changes to weight, activity, or goal will not automatically change your calorie or macro targets. Dietary restrictions and allergies will still update your meal plan.'**
  String get customTargetsExplanationNote;

  /// No description provided for @markCookedCta.
  ///
  /// In en, this message translates to:
  /// **'Mark as cooked'**
  String get markCookedCta;

  /// No description provided for @cookedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooked this?'**
  String get cookedSectionTitle;

  /// No description provided for @alreadyCookedLabel.
  ///
  /// In en, this message translates to:
  /// **'You\'ve cooked this'**
  String get alreadyCookedLabel;

  /// No description provided for @cookedOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Cooked on {date}'**
  String cookedOnLabel(String date);

  /// No description provided for @rateMealTitle.
  ///
  /// In en, this message translates to:
  /// **'How was it?'**
  String get rateMealTitle;

  /// No description provided for @rateMealPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap a star to rate this meal'**
  String get rateMealPrompt;

  /// No description provided for @yourRatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Your rating'**
  String get yourRatingLabel;

  /// No description provided for @skipRatingCta.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipRatingCta;

  /// No description provided for @saveRatingCta.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveRatingCta;

  /// No description provided for @cookAgainCta.
  ///
  /// In en, this message translates to:
  /// **'Cook again'**
  String get cookAgainCta;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Nothing cooked yet. Mark a meal as cooked to start building your history.'**
  String get historyEmptyMessage;

  /// No description provided for @ratingStarSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'{rating} out of 5 stars'**
  String ratingStarSemanticLabel(int rating);

  /// No description provided for @addPhotoCta.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addPhotoCta;

  /// No description provided for @changePhotoCta.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhotoCta;

  /// No description provided for @takePhotoCta.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhotoCta;

  /// No description provided for @choosePhotoCta.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get choosePhotoCta;

  /// No description provided for @photoPrivateNote.
  ///
  /// In en, this message translates to:
  /// **'Only you can see your photos.'**
  String get photoPrivateNote;

  /// No description provided for @photoUploadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Adding your photo'**
  String get photoUploadingLabel;

  /// No description provided for @photoUploadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your cook is saved. The photo did not upload.'**
  String get photoUploadFailedMessage;

  /// No description provided for @photoUnreadableMessage.
  ///
  /// In en, this message translates to:
  /// **'That file could not be read as a photo.'**
  String get photoUnreadableMessage;

  /// No description provided for @cookedPhotoSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo of the meal you cooked'**
  String get cookedPhotoSemanticLabel;

  /// No description provided for @deleteEntryCta.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get deleteEntryCta;

  /// No description provided for @deleteEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get deleteEntryTitle;

  /// No description provided for @deleteEntryMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes the cook from your history, along with its photo.'**
  String get deleteEntryMessage;

  /// No description provided for @entryOptionsSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Options for this entry'**
  String get entryOptionsSemanticLabel;

  /// No description provided for @reminderChannelName.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminderChannelName;

  /// No description provided for @reminderChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Meal ideas, cooking log and weekly progress reminders'**
  String get reminderChannelDescription;

  /// No description provided for @reminderIdeaTitle.
  ///
  /// In en, this message translates to:
  /// **'Hungry and no idea what to cook?'**
  String get reminderIdeaTitle;

  /// No description provided for @reminderIdeaBody.
  ///
  /// In en, this message translates to:
  /// **'Tap and we\'ll pick a dish for you.'**
  String get reminderIdeaBody;

  /// No description provided for @reminderCookedTitle.
  ///
  /// In en, this message translates to:
  /// **'What did you cook today?'**
  String get reminderCookedTitle;

  /// No description provided for @reminderCookedBody.
  ///
  /// In en, this message translates to:
  /// **'Log it in a few taps and keep your history going.'**
  String get reminderCookedBody;

  /// No description provided for @reminderProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to add your progress'**
  String get reminderProgressTitle;

  /// No description provided for @reminderProgressBody.
  ///
  /// In en, this message translates to:
  /// **'A weekly check-in keeps your targets honest.'**
  String get reminderProgressBody;

  /// No description provided for @remindersSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersSectionTitle;

  /// No description provided for @reminderAutomaticStatus.
  ///
  /// In en, this message translates to:
  /// **'Notifications are allowed. Reminders are scheduled automatically.'**
  String get reminderAutomaticStatus;

  /// No description provided for @remindersSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders are scheduled automatically on your phone. Manage notification permission in your phone\'s settings.'**
  String get remindersSectionSubtitle;

  /// No description provided for @reminderIdeaLabel.
  ///
  /// In en, this message translates to:
  /// **'Meal idea'**
  String get reminderIdeaLabel;

  /// No description provided for @reminderIdeaHint.
  ///
  /// In en, this message translates to:
  /// **'Hungry and no idea what to cook'**
  String get reminderIdeaHint;

  /// No description provided for @reminderCookedLabel.
  ///
  /// In en, this message translates to:
  /// **'Cooking log'**
  String get reminderCookedLabel;

  /// No description provided for @reminderCookedHint.
  ///
  /// In en, this message translates to:
  /// **'A prompt to log what you cooked'**
  String get reminderCookedHint;

  /// No description provided for @reminderProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Weekly progress'**
  String get reminderProgressLabel;

  /// No description provided for @reminderProgressHint.
  ///
  /// In en, this message translates to:
  /// **'Fridays, Molokheya+ only'**
  String get reminderProgressHint;

  /// No description provided for @reminderPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Molokheya. You can turn them on in your phone\'s settings.'**
  String get reminderPermissionDenied;

  /// No description provided for @reminderOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get reminderOpenSettings;

  /// No description provided for @reminderSendTest.
  ///
  /// In en, this message translates to:
  /// **'Send a test reminder'**
  String get reminderSendTest;

  /// No description provided for @reminderTestTitle.
  ///
  /// In en, this message translates to:
  /// **'This is what a reminder looks like'**
  String get reminderTestTitle;

  /// No description provided for @reminderTestBody.
  ///
  /// In en, this message translates to:
  /// **'You can turn each one on or off in Settings.'**
  String get reminderTestBody;

  /// No description provided for @subscriptionRenewalNoticeApple.
  ///
  /// In en, this message translates to:
  /// **'Renews automatically until you cancel. Cancel at least 24 hours before the period ends in your Apple ID settings. Payment is charged to your Apple ID.'**
  String get subscriptionRenewalNoticeApple;

  /// No description provided for @subscriptionRenewalNoticeGoogle.
  ///
  /// In en, this message translates to:
  /// **'Renews automatically until you cancel. Cancel at least 24 hours before the period ends in Google Play, under Subscriptions. Payment is charged to your Google Play account.'**
  String get subscriptionRenewalNoticeGoogle;

  /// No description provided for @assistantButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Ask Molokheya'**
  String get assistantButtonLabel;

  /// No description provided for @assistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask Molokheya'**
  String get assistantTitle;

  /// No description provided for @assistantHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about the app…'**
  String get assistantHint;

  /// No description provided for @assistantSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get assistantSend;

  /// No description provided for @assistantClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get assistantClose;

  /// No description provided for @assistantCooking1.
  ///
  /// In en, this message translates to:
  /// **'Simmering…'**
  String get assistantCooking1;

  /// No description provided for @assistantCooking2.
  ///
  /// In en, this message translates to:
  /// **'Stirring the pot…'**
  String get assistantCooking2;

  /// No description provided for @assistantCooking3.
  ///
  /// In en, this message translates to:
  /// **'Seasoning to taste…'**
  String get assistantCooking3;

  /// No description provided for @assistantCooking4.
  ///
  /// In en, this message translates to:
  /// **'Chopping the onions…'**
  String get assistantCooking4;

  /// No description provided for @assistantCooking5.
  ///
  /// In en, this message translates to:
  /// **'Letting it simmer…'**
  String get assistantCooking5;

  /// No description provided for @assistantWelcome.
  ///
  /// In en, this message translates to:
  /// **'Hi! Ask me where to find something or how to use the app.'**
  String get assistantWelcome;

  /// No description provided for @assistantWelcomePlus.
  ///
  /// In en, this message translates to:
  /// **'You can also ask about your plan, your meals and your calories.'**
  String get assistantWelcomePlus;

  /// No description provided for @assistantNotice.
  ///
  /// In en, this message translates to:
  /// **'Answers come from an AI service. Please don\'t type anything private.'**
  String get assistantNotice;

  /// No description provided for @assistantRemaining.
  ///
  /// In en, this message translates to:
  /// **'Messages left today: {count}'**
  String assistantRemaining(int count);

  /// No description provided for @assistantLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used today\'s messages. Come back tomorrow.'**
  String get assistantLimitReached;

  /// No description provided for @assistantPlusRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used your free questions'**
  String get assistantPlusRequiredTitle;

  /// No description provided for @assistantPlusRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'Subscribe to Molokheya+ to continue the conversation. Members can ask the assistant anything, every day.'**
  String get assistantPlusRequiredBody;

  /// No description provided for @assistantFreeLeft.
  ///
  /// In en, this message translates to:
  /// **'Free questions left: {count}'**
  String assistantFreeLeft(int count);

  /// No description provided for @assistantSeePlus.
  ///
  /// In en, this message translates to:
  /// **'See Molokheya+'**
  String get assistantSeePlus;

  /// No description provided for @assistantUnavailable.
  ///
  /// In en, this message translates to:
  /// **'I can\'t answer right now. Try again in a moment.'**
  String get assistantUnavailable;

  /// No description provided for @assistantOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get assistantOffline;

  /// No description provided for @assistantBadRequest.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t read that. Try a shorter question.'**
  String get assistantBadRequest;

  /// No description provided for @cuisineEgyptian.
  ///
  /// In en, this message translates to:
  /// **'Egyptian'**
  String get cuisineEgyptian;

  /// No description provided for @cuisineItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get cuisineItalian;

  /// No description provided for @cuisineMexican.
  ///
  /// In en, this message translates to:
  /// **'Mexican'**
  String get cuisineMexican;

  /// No description provided for @cuisineAsian.
  ///
  /// In en, this message translates to:
  /// **'Asian'**
  String get cuisineAsian;

  /// No description provided for @cuisineLebanese.
  ///
  /// In en, this message translates to:
  /// **'Lebanese'**
  String get cuisineLebanese;

  /// No description provided for @kitchenAllOption.
  ///
  /// In en, this message translates to:
  /// **'All kitchens'**
  String get kitchenAllOption;

  /// No description provided for @kitchenPickerLabel.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get kitchenPickerLabel;

  /// No description provided for @kitchenNoDishes.
  ///
  /// In en, this message translates to:
  /// **'No dishes to show for this kitchen yet.'**
  String get kitchenNoDishes;

  /// No description provided for @internationalKitchensTitle.
  ///
  /// In en, this message translates to:
  /// **'World Kitchens'**
  String get internationalKitchensTitle;

  /// No description provided for @internationalKitchensSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Italian, Mexican, Asian and Lebanese dishes, made easy with ingredients from any shop in Egypt.'**
  String get internationalKitchensSubtitle;

  /// No description provided for @internationalKitchensCta.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get internationalKitchensCta;

  /// No description provided for @kitchenToolsHeading.
  ///
  /// In en, this message translates to:
  /// **'Search in this kitchen'**
  String get kitchenToolsHeading;

  /// No description provided for @kitchenCupboardCta.
  ///
  /// In en, this message translates to:
  /// **'What can I cook?'**
  String get kitchenCupboardCta;

  /// No description provided for @kitchenBudgetCta.
  ///
  /// In en, this message translates to:
  /// **'Find by budget'**
  String get kitchenBudgetCta;

  /// No description provided for @kitchenDishesHeading.
  ///
  /// In en, this message translates to:
  /// **'All the dishes'**
  String get kitchenDishesHeading;

  /// No description provided for @planKitchensTitle.
  ///
  /// In en, this message translates to:
  /// **'World Kitchens in my weekly plan'**
  String get planKitchensTitle;

  /// No description provided for @planKitchensSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Egyptian dishes are always in your plan. Tick a kitchen to bring its dishes in too, about a third of the week.'**
  String get planKitchensSubtitle;

  /// No description provided for @planKitchensRegeneratePrompt.
  ///
  /// In en, this message translates to:
  /// **'Your week was planned before this change. Plan it again with the new kitchens?'**
  String get planKitchensRegeneratePrompt;

  /// No description provided for @planKitchensRegenerateCta.
  ///
  /// In en, this message translates to:
  /// **'Plan again'**
  String get planKitchensRegenerateCta;

  /// No description provided for @planKitchensKeepCta.
  ///
  /// In en, this message translates to:
  /// **'Keep this week'**
  String get planKitchensKeepCta;

  /// No description provided for @addSheetKitchenLabel.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get addSheetKitchenLabel;

  /// No description provided for @eatenTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Eaten today'**
  String get eatenTodayTitle;

  /// No description provided for @eatenTodayOfTarget.
  ///
  /// In en, this message translates to:
  /// **'{eaten} of {target}'**
  String eatenTodayOfTarget(String eaten, String target);

  /// No description provided for @eatenTodayNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet today.'**
  String get eatenTodayNothing;

  /// No description provided for @eatenTodayPartial.
  ///
  /// In en, this message translates to:
  /// **'Some dishes have no calorie data yet, so this total is partial.'**
  String get eatenTodayPartial;

  /// No description provided for @logMealCta.
  ///
  /// In en, this message translates to:
  /// **'Log what I ate'**
  String get logMealCta;

  /// No description provided for @logMealTitle.
  ///
  /// In en, this message translates to:
  /// **'Log a meal'**
  String get logMealTitle;

  /// No description provided for @logMealSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a dish…'**
  String get logMealSearchHint;

  /// No description provided for @logMealPortionHeading.
  ///
  /// In en, this message translates to:
  /// **'How much did you eat?'**
  String get logMealPortionHeading;

  /// No description provided for @logPortionHalf.
  ///
  /// In en, this message translates to:
  /// **'Half a serving'**
  String get logPortionHalf;

  /// No description provided for @logPortionOne.
  ///
  /// In en, this message translates to:
  /// **'1 serving'**
  String get logPortionOne;

  /// No description provided for @logPortionOneAndHalf.
  ///
  /// In en, this message translates to:
  /// **'1½ servings'**
  String get logPortionOneAndHalf;

  /// No description provided for @logPortionTwo.
  ///
  /// In en, this message translates to:
  /// **'2 servings'**
  String get logPortionTwo;

  /// No description provided for @logMealCaloriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Calories for the Molokheya recipe at this portion'**
  String get logMealCaloriesLabel;

  /// No description provided for @logMealServingWeight.
  ///
  /// In en, this message translates to:
  /// **'One serving is about {weight}'**
  String logMealServingWeight(String weight);

  /// No description provided for @logMealNoCalorieData.
  ///
  /// In en, this message translates to:
  /// **'This dish has no calorie data yet.'**
  String get logMealNoCalorieData;

  /// No description provided for @logMealConfirm.
  ///
  /// In en, this message translates to:
  /// **'Log it'**
  String get logMealConfirm;

  /// No description provided for @logMealLogged.
  ///
  /// In en, this message translates to:
  /// **'Logged.'**
  String get logMealLogged;

  /// No description provided for @logMealPickDishFirst.
  ///
  /// In en, this message translates to:
  /// **'Pick a dish to log.'**
  String get logMealPickDishFirst;

  /// No description provided for @logMealCameraCta.
  ///
  /// In en, this message translates to:
  /// **'Photograph the plate'**
  String get logMealCameraCta;

  /// No description provided for @logMealRecognizing.
  ///
  /// In en, this message translates to:
  /// **'Looking at your plate…'**
  String get logMealRecognizing;

  /// No description provided for @logMealLooksLike.
  ///
  /// In en, this message translates to:
  /// **'Looks like one of these'**
  String get logMealLooksLike;

  /// No description provided for @logMealRecognizeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t tell what this is. Search for it by name instead.'**
  String get logMealRecognizeFailed;

  /// No description provided for @brandPricesTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare ingredient brands'**
  String get brandPricesTitle;

  /// No description provided for @brandPricesArea.
  ///
  /// In en, this message translates to:
  /// **'Checked listings for Cairo / Giza'**
  String get brandPricesArea;

  /// No description provided for @brandPricesScope.
  ///
  /// In en, this message translates to:
  /// **'Compare matching products by pack price and price per unit. Prices are indicative and may change. No paid placements or affiliate links.'**
  String get brandPricesScope;

  /// No description provided for @brandPricesMissing.
  ///
  /// In en, this message translates to:
  /// **'No checked brand prices yet'**
  String get brandPricesMissing;

  /// No description provided for @brandPricesCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare brand prices'**
  String get brandPricesCompare;

  /// No description provided for @brandPricesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the price snapshot.'**
  String get brandPricesLoadError;

  /// No description provided for @brandPricesRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get brandPricesRetry;

  /// No description provided for @brandPricesProductType.
  ///
  /// In en, this message translates to:
  /// **'Compare matching product types'**
  String get brandPricesProductType;

  /// No description provided for @brandPricesOutdated.
  ///
  /// In en, this message translates to:
  /// **'These prices need rechecking. Rankings and suggestions are hidden until fresh observations are available.'**
  String get brandPricesOutdated;

  /// No description provided for @brandPricesPickReason.
  ///
  /// In en, this message translates to:
  /// **'Our price pick has the lowest available price per unit for this product type. Equal prices share the label. Price is not a quality rating.'**
  String get brandPricesPickReason;

  /// No description provided for @brandPricesSingleBrand.
  ///
  /// In en, this message translates to:
  /// **'One priced option is available for this type.'**
  String get brandPricesSingleBrand;

  /// No description provided for @brandPricesLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest checked unit price'**
  String get brandPricesLowest;

  /// No description provided for @brandPricesHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest checked unit price'**
  String get brandPricesHighest;

  /// No description provided for @brandPricesPick.
  ///
  /// In en, this message translates to:
  /// **'Our price pick'**
  String get brandPricesPick;

  /// No description provided for @brandPricesRecheck.
  ///
  /// In en, this message translates to:
  /// **'Needs rechecking'**
  String get brandPricesRecheck;

  /// No description provided for @brandPricesOffer.
  ///
  /// In en, this message translates to:
  /// **'Observed offer'**
  String get brandPricesOffer;

  /// No description provided for @brandPricesKg.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get brandPricesKg;

  /// No description provided for @brandPricesLitre.
  ///
  /// In en, this message translates to:
  /// **'litre'**
  String get brandPricesLitre;

  /// No description provided for @brandPricesPiece.
  ///
  /// In en, this message translates to:
  /// **'piece'**
  String get brandPricesPiece;

  /// No description provided for @brandPricesPack.
  ///
  /// In en, this message translates to:
  /// **'Quantity: {quantity} {unit} · {price}'**
  String brandPricesPack(String quantity, String unit, String price);

  /// No description provided for @brandPricesPerUnit.
  ///
  /// In en, this message translates to:
  /// **'{price} / {unit}'**
  String brandPricesPerUnit(String price, String unit);

  /// No description provided for @brandPricesChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked: {date}'**
  String brandPricesChecked(String date);

  /// No description provided for @brandPricesSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {seller}'**
  String brandPricesSource(String seller);

  /// No description provided for @brandPricesOpen.
  ///
  /// In en, this message translates to:
  /// **'View stores'**
  String get brandPricesOpen;

  /// No description provided for @brandPricesClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get brandPricesClose;

  /// No description provided for @brandPricesLinkError.
  ///
  /// In en, this message translates to:
  /// **'Could not open this listing. Please try again.'**
  String get brandPricesLinkError;

  /// No description provided for @brandPricesSafety.
  ///
  /// In en, this message translates to:
  /// **'Check the final price, seller, quantity, expiry date and allergen label before buying. A brand listing does not confirm suitability for your dietary needs.'**
  String get brandPricesSafety;

  /// No description provided for @brandPricesStoreNote.
  ///
  /// In en, this message translates to:
  /// **'These stores list this brand and priced quantity. Confirm the final price and availability before buying.'**
  String get brandPricesStoreNote;

  /// No description provided for @brandPricesUnbranded.
  ///
  /// In en, this message translates to:
  /// **'Unbranded'**
  String get brandPricesUnbranded;

  /// No description provided for @brandPricesEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated ingredient price'**
  String get brandPricesEstimated;

  /// No description provided for @brandPricesEstimateNote.
  ///
  /// In en, this message translates to:
  /// **'An ingredient estimate, not a verified brand offer. Store links will appear when matching listings are available.'**
  String get brandPricesEstimateNote;

  /// No description provided for @brandPricesEstimateUnit.
  ///
  /// In en, this message translates to:
  /// **'{price} / 100 g'**
  String brandPricesEstimateUnit(String price);

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authResetInstructions.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we’ll send you a link to reset your password.'**
  String get authResetInstructions;

  /// No description provided for @authResetSend.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get authResetSend;

  /// No description provided for @authResetSending.
  ///
  /// In en, this message translates to:
  /// **'Sending reset link'**
  String get authResetSending;

  /// No description provided for @authResetSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get authResetSentTitle;

  /// No description provided for @authResetSentMessage.
  ///
  /// In en, this message translates to:
  /// **'If this email can receive a password reset, you’ll get a link shortly. Check your spam folder too. If you signed in with Google or Apple, you can also use that button to sign in.'**
  String get authResetSentMessage;

  /// No description provided for @authResetRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a little before trying again.'**
  String get authResetRateLimited;

  /// No description provided for @authResetNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get authResetNetworkError;

  /// No description provided for @authResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the reset link. Please try again.'**
  String get authResetFailed;

  /// No description provided for @authResetCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get authResetCancel;

  /// No description provided for @authResetDone.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get authResetDone;

  /// No description provided for @brandPricesVariantsNote.
  ///
  /// In en, this message translates to:
  /// **'Pack prices are shown for these options. Their blends, preparation or drained weights differ or are unverified, so we do not rank them.'**
  String get brandPricesVariantsNote;

  /// No description provided for @brandPricesGram.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get brandPricesGram;

  /// No description provided for @brandPricesMillilitre.
  ///
  /// In en, this message translates to:
  /// **'ml'**
  String get brandPricesMillilitre;

  /// No description provided for @brandPricesQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity: {quantity} {unit}'**
  String brandPricesQuantity(String quantity, String unit);

  /// No description provided for @brandPricesUnitRate.
  ///
  /// In en, this message translates to:
  /// **'{price} per {unit}'**
  String brandPricesUnitRate(String price, String unit);

  /// No description provided for @priceRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh prices'**
  String get priceRefresh;

  /// No description provided for @priceRefreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshing prices…'**
  String get priceRefreshing;

  /// No description provided for @priceRefreshUpdated.
  ///
  /// In en, this message translates to:
  /// **'Prices updated.'**
  String get priceRefreshUpdated;

  /// No description provided for @priceRefreshUnchanged.
  ///
  /// In en, this message translates to:
  /// **'You have the latest available prices.'**
  String get priceRefreshUnchanged;

  /// No description provided for @priceRefreshUnavailable.
  ///
  /// In en, this message translates to:
  /// **'New price checks are not available yet. Showing saved prices.'**
  String get priceRefreshUnavailable;

  /// No description provided for @priceRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh prices. Your saved prices are still available.'**
  String get priceRefreshFailed;

  /// No description provided for @increaseServings.
  ///
  /// In en, this message translates to:
  /// **'Increase servings'**
  String get increaseServings;

  /// No description provided for @decreaseServings.
  ///
  /// In en, this message translates to:
  /// **'Decrease servings'**
  String get decreaseServings;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Check your email and password, then try again.'**
  String get authInvalidCredentials;

  /// No description provided for @authEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already in use. Sign in or reset your password.'**
  String get authEmailInUse;

  /// No description provided for @authNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get authNetworkError;

  /// No description provided for @authTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a little and try again.'**
  String get authTooManyAttempts;

  /// No description provided for @authAccountDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account is disabled. Contact support for help.'**
  String get authAccountDisabled;

  /// No description provided for @authSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not sign you in. Please try again.'**
  String get authSignInFailed;

  /// No description provided for @dataLoadError.
  ///
  /// In en, this message translates to:
  /// **'We could not load this information. Please try again shortly.'**
  String get dataLoadError;

  /// No description provided for @subscriptionLoadError.
  ///
  /// In en, this message translates to:
  /// **'We could not load the subscription options. Please try again shortly.'**
  String get subscriptionLoadError;

  /// No description provided for @deleteAccountError.
  ///
  /// In en, this message translates to:
  /// **'We could not delete your account. Please try again.'**
  String get deleteAccountError;

  /// No description provided for @purchaseVerifying.
  ///
  /// In en, this message translates to:
  /// **'Checking your purchase…'**
  String get purchaseVerifying;

  /// No description provided for @purchaseVerificationPending.
  ///
  /// In en, this message translates to:
  /// **'We could not finish checking your purchase. Please try Restore Purchases before buying again.'**
  String get purchaseVerificationPending;

  /// No description provided for @restorePurchasesRequested.
  ///
  /// In en, this message translates to:
  /// **'Restore requested. Any purchases found will appear after verification.'**
  String get restorePurchasesRequested;

  /// No description provided for @emailVerificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get emailVerificationTitle;

  /// No description provided for @emailVerificationBody.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email so we can securely check any waitlist reward for your account.'**
  String get emailVerificationBody;

  /// No description provided for @emailVerificationSend.
  ///
  /// In en, this message translates to:
  /// **'Send verification link'**
  String get emailVerificationSend;

  /// No description provided for @emailVerificationCheck.
  ///
  /// In en, this message translates to:
  /// **'I have verified my email'**
  String get emailVerificationCheck;

  /// No description provided for @emailVerificationSent.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox and spam folder, then return here after opening the verification link.'**
  String get emailVerificationSent;

  /// No description provided for @emailVerificationVerified.
  ///
  /// In en, this message translates to:
  /// **'Your email is verified.'**
  String get emailVerificationVerified;

  /// No description provided for @emailVerificationNotYet.
  ///
  /// In en, this message translates to:
  /// **'Your email is not verified yet. Open the link in your email, then check again.'**
  String get emailVerificationNotYet;

  /// No description provided for @emailVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not complete this step. Please try again shortly.'**
  String get emailVerificationFailed;

  /// No description provided for @emailVerificationRewardPending.
  ///
  /// In en, this message translates to:
  /// **'Your email is verified. We could not check your reward yet; try again from Settings after reconnecting.'**
  String get emailVerificationRewardPending;

  /// No description provided for @waitlistRewardCheck.
  ///
  /// In en, this message translates to:
  /// **'Check waitlist reward'**
  String get waitlistRewardCheck;

  /// No description provided for @waitlistRewardUnavailable.
  ///
  /// In en, this message translates to:
  /// **'There is no new waitlist reward available for this account.'**
  String get waitlistRewardUnavailable;

  /// No description provided for @homeExploreMeals.
  ///
  /// In en, this message translates to:
  /// **'Explore meals'**
  String get homeExploreMeals;

  /// No description provided for @homeExploreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Budget ideas, kitchens and your saved favourites'**
  String get homeExploreSubtitle;

  /// No description provided for @homeTodayMealTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s meal'**
  String get homeTodayMealTitle;

  /// No description provided for @homeMealIdeaTitle.
  ///
  /// In en, this message translates to:
  /// **'A meal idea for today'**
  String get homeMealIdeaTitle;

  /// No description provided for @homeNoMealIdea.
  ///
  /// In en, this message translates to:
  /// **'Meal ideas will appear here when recipes are available.'**
  String get homeNoMealIdea;

  /// No description provided for @homeClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get homeClearSearch;

  /// No description provided for @homePlannedMeals.
  ///
  /// In en, this message translates to:
  /// **'{count} planned meals'**
  String homePlannedMeals(int count);

  /// No description provided for @assistantConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Use the Molokheya assistant?'**
  String get assistantConsentTitle;

  /// No description provided for @assistantConsentBody.
  ///
  /// In en, this message translates to:
  /// **'To answer, your messages are sent to Anthropic, an AI company, through our service. If you have Molokheya+, your meal plan and daily targets are sent too. We don\'t send your name, email, age, weight or allergies, and we don\'t keep your conversations. Please don\'t type anything private.'**
  String get assistantConsentBody;

  /// No description provided for @assistantConsentAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree and continue'**
  String get assistantConsentAgree;

  /// No description provided for @assistantConsentDecline.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get assistantConsentDecline;

  /// No description provided for @assistantWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw permission'**
  String get assistantWithdraw;

  /// No description provided for @assistantReport.
  ///
  /// In en, this message translates to:
  /// **'Report this answer'**
  String get assistantReport;

  /// No description provided for @assistantReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this answer'**
  String get assistantReportTitle;

  /// No description provided for @assistantReportIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what\'s wrong. We receive this answer, your question and your note, and keep them until we have reviewed them.'**
  String get assistantReportIntro;

  /// No description provided for @assistantReportOffensive.
  ///
  /// In en, this message translates to:
  /// **'Offensive or inappropriate'**
  String get assistantReportOffensive;

  /// No description provided for @assistantReportWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong or unsafe, for example about allergies or health'**
  String get assistantReportWrong;

  /// No description provided for @assistantReportOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get assistantReportOther;

  /// No description provided for @assistantReportNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note (optional)'**
  String get assistantReportNoteHint;

  /// No description provided for @assistantReportSend.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get assistantReportSend;

  /// No description provided for @assistantReportCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get assistantReportCancel;

  /// No description provided for @assistantReportThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks. We\'ll review it.'**
  String get assistantReportThanks;

  /// No description provided for @assistantReportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the report. Check your connection and try again.'**
  String get assistantReportFailed;

  /// No description provided for @authContinueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as a guest'**
  String get authContinueAsGuest;

  /// No description provided for @authGuestNoticeLead.
  ///
  /// In en, this message translates to:
  /// **'By continuing you accept the'**
  String get authGuestNoticeLead;

  /// No description provided for @guestCardTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re using Molokheya as a guest'**
  String get guestCardTitle;

  /// No description provided for @guestCardBody.
  ///
  /// In en, this message translates to:
  /// **'Create a free account to keep your plan if you change phones, and to use Molokheya+ and the assistant.'**
  String get guestCardBody;

  /// No description provided for @guestCreateAccountCta.
  ///
  /// In en, this message translates to:
  /// **'Create a free account'**
  String get guestCreateAccountCta;

  /// No description provided for @guestAccountRequiredPlus.
  ///
  /// In en, this message translates to:
  /// **'Create a free account to subscribe or use a promo code.'**
  String get guestAccountRequiredPlus;

  /// No description provided for @guestAccountRequiredPlusNoCode.
  ///
  /// In en, this message translates to:
  /// **'Create a free account to subscribe.'**
  String get guestAccountRequiredPlusNoCode;

  /// No description provided for @guestAccountRequiredAssistant.
  ///
  /// In en, this message translates to:
  /// **'Create a free account to use the assistant.'**
  String get guestAccountRequiredAssistant;

  /// No description provided for @guestSignOutWarning.
  ///
  /// In en, this message translates to:
  /// **'Signing out as a guest deletes your plan on this phone. Create an account first to keep it.'**
  String get guestSignOutWarning;

  /// No description provided for @authLinkSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready. Your plan is saved to it.'**
  String get authLinkSuccess;

  /// No description provided for @promoCodeAlreadyActive.
  ///
  /// In en, this message translates to:
  /// **'You already have free Molokheya+ days running. You can use another code when they end.'**
  String get promoCodeAlreadyActive;

  /// No description provided for @promoCodeNotEligible.
  ///
  /// In en, this message translates to:
  /// **'Invite codes are for new accounts only.'**
  String get promoCodeNotEligible;

  /// No description provided for @promoCodeOwnInvite.
  ///
  /// In en, this message translates to:
  /// **'That is your own invite code. Send it to a friend.'**
  String get promoCodeOwnInvite;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend, you both get {days} free days'**
  String inviteTitle(int days);

  /// No description provided for @inviteBody.
  ///
  /// In en, this message translates to:
  /// **'Your friend types your code in the code box on Molokheya+. You each get {days} days of Molokheya+ free. Up to {max} friends.'**
  String inviteBody(int days, int max);

  /// No description provided for @inviteYourCode.
  ///
  /// In en, this message translates to:
  /// **'Your invite code'**
  String get inviteYourCode;

  /// No description provided for @inviteShareCta.
  ///
  /// In en, this message translates to:
  /// **'Share my code'**
  String get inviteShareCta;

  /// No description provided for @inviteCopyCta.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get inviteCopyCta;

  /// No description provided for @inviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get inviteCopied;

  /// No description provided for @budgetWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'A week for my budget'**
  String get budgetWeekTitle;

  /// No description provided for @budgetWeekIntro.
  ///
  /// In en, this message translates to:
  /// **'Type what you want to spend on dinners this week. We pick one main meal for each day that fits, using the app\'s price estimates.'**
  String get budgetWeekIntro;

  /// No description provided for @budgetWeekAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Budget for the week (EGP)'**
  String get budgetWeekAmountLabel;

  /// No description provided for @budgetWeekBuildCta.
  ///
  /// In en, this message translates to:
  /// **'Build my week'**
  String get budgetWeekBuildCta;

  /// No description provided for @budgetWeekRamadan.
  ///
  /// In en, this message translates to:
  /// **'Ramadan week'**
  String get budgetWeekRamadan;

  /// No description provided for @budgetWeekRamadanHint.
  ///
  /// In en, this message translates to:
  /// **'Iftar and suhoor every day'**
  String get budgetWeekRamadanHint;

  /// No description provided for @budgetWeekShuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get budgetWeekShuffle;

  /// No description provided for @budgetWeekUse.
  ///
  /// In en, this message translates to:
  /// **'Use this week'**
  String get budgetWeekUse;

  /// No description provided for @budgetWeekTotal.
  ///
  /// In en, this message translates to:
  /// **'About {cost} for the week'**
  String budgetWeekTotal(String cost);

  /// No description provided for @budgetWeekTooSmall.
  ///
  /// In en, this message translates to:
  /// **'That is too small for seven dinners. The cheapest week we can make costs about {cost}.'**
  String budgetWeekTooSmall(String cost);

  /// No description provided for @budgetWeekNote.
  ///
  /// In en, this message translates to:
  /// **'Each price is the whole dish, the same figure your planner shows. Prices are estimates.'**
  String get budgetWeekNote;

  /// No description provided for @budgetWeekReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace your plan?'**
  String get budgetWeekReplaceTitle;

  /// No description provided for @budgetWeekReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'This week already has meals. Using this one replaces them.'**
  String get budgetWeekReplaceBody;

  /// No description provided for @budgetWeekCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get budgetWeekCancel;

  /// No description provided for @budgetWeekReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get budgetWeekReplace;

  /// No description provided for @budgetWeekDone.
  ///
  /// In en, this message translates to:
  /// **'Your week is ready in the planner.'**
  String get budgetWeekDone;

  /// No description provided for @budgetWeekSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the week. Try again.'**
  String get budgetWeekSaveError;

  /// No description provided for @budgetWeekTooltip.
  ///
  /// In en, this message translates to:
  /// **'A week for my budget'**
  String get budgetWeekTooltip;

  /// No description provided for @fillMyWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'Your week is empty'**
  String get fillMyWeekTitle;

  /// No description provided for @fillMyWeekBody.
  ///
  /// In en, this message translates to:
  /// **'One Egyptian main dish a day, each with its price. Swap any day you like.'**
  String get fillMyWeekBody;

  /// No description provided for @fillMyWeekCta.
  ///
  /// In en, this message translates to:
  /// **'Fill my week'**
  String get fillMyWeekCta;

  /// No description provided for @fillMyWeekBudgetLink.
  ///
  /// In en, this message translates to:
  /// **'Or plan for my budget'**
  String get fillMyWeekBudgetLink;

  /// No description provided for @fillMyWeekOrTapDay.
  ///
  /// In en, this message translates to:
  /// **'Or tap a day below to add a meal yourself.'**
  String get fillMyWeekOrTapDay;

  /// No description provided for @fillMyWeekDone.
  ///
  /// In en, this message translates to:
  /// **'Your week is planned. Swap any day you like.'**
  String get fillMyWeekDone;

  /// No description provided for @shareWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'My Egyptian week'**
  String get shareWeekTitle;

  /// No description provided for @shareWeekTotal.
  ///
  /// In en, this message translates to:
  /// **'About {cost} for the week'**
  String shareWeekTotal(String cost);

  /// No description provided for @shareWeekFooter.
  ///
  /// In en, this message translates to:
  /// **'Planned with Molokheya. Prices are estimates.'**
  String get shareWeekFooter;

  /// No description provided for @shareWeekCta.
  ///
  /// In en, this message translates to:
  /// **'Share my week'**
  String get shareWeekCta;

  /// No description provided for @shareWeekTooltip.
  ///
  /// In en, this message translates to:
  /// **'Share my week'**
  String get shareWeekTooltip;

  /// No description provided for @shareWeekError.
  ///
  /// In en, this message translates to:
  /// **'Could not share the picture. Try again.'**
  String get shareWeekError;

  /// No description provided for @shareWeekMessage.
  ///
  /// In en, this message translates to:
  /// **'My week of Egyptian food, planned with Molokheya. Free to start, on Google Play (Android): https://play.google.com/store/apps/details?id=com.molokheya.app'**
  String get shareWeekMessage;

  /// No description provided for @inviteCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} friends joined'**
  String inviteCount(int count, int max);

  /// No description provided for @inviteShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Try Molokheya, the Egyptian meal planner. Put my code {code} in the code box on Molokheya+ and we both get {days} free days. Get it on Google Play (Android): https://play.google.com/store/apps/details?id=com.molokheya.app'**
  String inviteShareMessage(String code, int days);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
