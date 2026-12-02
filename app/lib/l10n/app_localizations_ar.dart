// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'ملوخية';

  @override
  String get tabHome => 'الوجبات';

  @override
  String get tabPlanner => 'الخطة';

  @override
  String get tabShoppingList => 'قائمة التسوق';

  @override
  String get tabFind => 'البحث';

  @override
  String get tabNutrition => 'بياناتي';

  @override
  String get nutritionHubTitle => 'بياناتي الغذائية';

  @override
  String get tabMolokheyaPlus => 'ملوخية+';

  @override
  String get favoriteCta => 'إضافة للمفضلة';

  @override
  String get unfavoriteCta => 'إزالة من المفضلة';

  @override
  String get favoritesTitle => 'المفضلة';

  @override
  String get emptyFavoritesMessage =>
      'مفيش وجبات مفضلة لسه. دوس على القلب في أي وجبة عشان تحفظها هنا.';

  @override
  String get onboardingHeadline => 'ملوخية';

  @override
  String get onboardingSubtitle => 'رتّب أكل الأسبوع بوصفات مصرية للبيت.';

  @override
  String get featuredMealsTitle => 'الاختيار صعب؟';

  @override
  String get featuredMealsSubtitle => 'هنختارلك طبق يناسبك.';

  @override
  String get browseByCategoryTitle => 'اختار نوع الأكلة';

  @override
  String get searchMealsHint => 'دوّر على أي حاجة…';

  @override
  String get noMealSearchResults => 'مفيش أكلات مطابقة لبحثك.';

  @override
  String get noAnythingSearchResults =>
      'مفيش حاجة مطابقة لبحثك. جرّب اسم أكلة أو مكوّن أو مطبخ.';

  @override
  String get heroSubtitle => 'خططها. اطبخها. وهات اللي ناقصك.';

  @override
  String get heroPhrase1 => 'هناكل إيه النهارده؟';

  @override
  String get heroPhrase2 => 'جعان؟ عندنا الخطة.';

  @override
  String get heroPhrase3 => 'أسبوعك متخطط… وطعمه حلو.';

  @override
  String get heroPhrase4 => 'الأكل الحلو مش لازم يبقى معقد.';

  @override
  String get heroPhrase5 => 'من مطبخنا لمطبخك.';

  @override
  String get heroPhrase6 => 'اطبخ مصري… وكل مبسوط.';

  @override
  String get heroPhrase7 => 'مش عارف تطبخ إيه؟ إحنا عارفين.';

  @override
  String get heroPhrase8 => 'تفكير أقل… أكل أكتر.';

  @override
  String get heroPhrase9 => 'أكلتك المفضلة الجاية مستنياك هنا.';

  @override
  String get heroPhrase10 => 'افتح التلاجة… وسيب الباقي علينا.';

  @override
  String get forYouTodayTitle => 'ليك النهارده';

  @override
  String suggestionMissingIngredientsTitle(String meal, String day) {
    return 'حاطط $meal في خطة يوم $day.';
  }

  @override
  String suggestionMissingIngredientsSubtitleOne(String first) {
    return 'ناقصك $first.';
  }

  @override
  String suggestionMissingIngredientsSubtitleTwo(String first, String second) {
    return 'ناقصك $first و$second.';
  }

  @override
  String suggestionMissingIngredientsSubtitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عدد المكونات اللي ناقصاك: $count.',
      few: 'ناقصك $count مكونات.',
      two: 'ناقصك مكوّنين.',
      one: 'ناقصك مكوّن واحد.',
      zero: 'كل المكونات عندك.',
    );
    return '$_temp0';
  }

  @override
  String get suggestionFindIngredientsCta => 'دور على المكونات';

  @override
  String suggestionNearRecipeTitle(int count, String meal) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عشان تعمل $meal، عدد المكونات اللي ناقصاك: $count.',
      few: 'ناقصك $count مكونات بس عشان تعمل $meal.',
      two: 'ناقصك مكوّنين بس عشان تعمل $meal.',
      one: 'ناقصك مكوّن واحد بس عشان تعمل $meal.',
      zero: 'كل مكونات $meal عندك.',
    );
    return '$_temp0';
  }

  @override
  String get suggestionNearRecipeSubtitle => 'هات اللي ناقصك وابدأ طبخ.';

  @override
  String get suggestionFridayTitle => 'الجمعة عايزة أكلة تجمع العيلة';

  @override
  String get suggestionFridaySubtitle => 'اختار أكلة حلوة للّمة.';

  @override
  String get suggestionFridayCta => 'شوف أكلات الجمعة';

  @override
  String get suggestionEveningTitle => 'الوقت اتأخر… عشا في ٢٠ دقيقة؟';

  @override
  String get suggestionEveningSubtitle => 'يلا نلاقي أكلة سريعة.';

  @override
  String get suggestionEveningCta => 'وريني';

  @override
  String get suggestionPantryTitle => 'عندك بيض وبسطرمة وعيش؟ العشا اتحل.';

  @override
  String get suggestionPantrySubtitle => 'اعمل أكلة من اللي موجود عندك.';

  @override
  String get suggestionPantryCta => 'ابدأ طبخ';

  @override
  String get suggestionWeatherTitle => 'الجو حر النهارده… خلينا في أكلة خفيفة.';

  @override
  String get suggestionWeatherSubtitle => 'جرب حاجة فريش وسريعة.';

  @override
  String get suggestionWeatherCta => 'شوف أكلات خفيفة';

  @override
  String get suggestionDiscoveryTitle => 'مش عارف تطبخ إيه النهارده؟';

  @override
  String get suggestionDiscoverySubtitle => 'دي أكلة هتعجبك، جربها.';

  @override
  String get suggestionDiscoveryCta => 'شوف الأكلات';

  @override
  String get yourWeekTitle => 'أسبوعك';

  @override
  String get yourWeekEmptyTitle => 'أسبوعك شكله جعان شوية';

  @override
  String get yourWeekEmptySubtitle => 'خطط أكلك وسيب ملوخية تفكر معاك.';

  @override
  String get yourWeekPlanCta => 'خطط أسبوعي';

  @override
  String get yourWeekViewPlannerCta => 'شوف الجدول';

  @override
  String get whatCanICookTitle => 'أطبخ إيه؟';

  @override
  String get whatCanICookSubtitle => 'قولنا عندك إيه… وإحنا نلاقي لك الأكلة.';

  @override
  String get whatCanICookCta => 'اختار المكونات';

  @override
  String get whatCanICookInstructions =>
      'اختار اللي عندك، وإحنا نوريك الأكلات اللي تقدر تعملها.';

  @override
  String get whatCanICookEmptyResults =>
      'لسه مفيش أكلات مطابقة. جرب تختار مكونات أكتر.';

  @override
  String get whatCanICookNoSelection =>
      'اختار كام مكوّن من اللي عندك عشان نشوف تقدر تطبخ إيه.';

  @override
  String get surpriseRevealTitle => 'اختيار النهارده';

  @override
  String get surpriseViewMealCta => 'يلا نطبخها';

  @override
  String get surpriseNoMatchMessage =>
      'مفيش أكلة مناسبة لبياناتك هنا. جرّب قسم تاني.';

  @override
  String get rouletteSpinCta => 'اختارلي';

  @override
  String get rouletteSpinningLabel => 'بنختار';

  @override
  String get rouletteSpinAgainCta => 'جرّب تاني';

  @override
  String get rouletteAnyCategory => 'أي حاجة';

  @override
  String get rouletteAnyPrice => 'أي سعر';

  @override
  String rouletteUnderPrice(String amount) {
    return 'أقل من $amount للفرد';
  }

  @override
  String get rouletteBudgetTooltip => 'حدد أقصى سعر للطبق';

  @override
  String get rouletteReasonNeverCooked => 'لسه ما عملتهاش قبل كده';

  @override
  String rouletteReasonNotCookedInAWhile(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'بقالك $weeks أسبوع ما عملتهاش',
      few: 'بقالك $weeks أسابيع ما عملتهاش',
      two: 'بقالك أسبوعين ما عملتهاش',
      one: 'بقالك أسبوع ما عملتهاش',
    );
    return '$_temp0';
  }

  @override
  String rouletteReasonRatedHighly(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: 'تقييمك ليها: $stars',
      few: 'إديتها $stars نجوم',
      two: 'إديتها نجمتين',
      one: 'إديتها نجمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get rouletteReasonFavorite => 'من أطباقك المفضلة';

  @override
  String rouletteReasonCheap(String cost) {
    return '$cost للطبق';
  }

  @override
  String rouletteNoMatchForBudget(String amount) {
    return 'مفيش أكلة هنا بأقل من $amount. جرّب تزود المبلغ شوية.';
  }

  @override
  String get whatCanICookReadyBadge => 'جاهزة للطبخ';

  @override
  String whatCanICookMissingBadge(int count) {
    return 'ناقصها $count';
  }

  @override
  String get chooseLanguage => 'اختار لغتك';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get continueButton => 'كمّل';

  @override
  String get searchTooltip => 'دوّر على مكوّن';

  @override
  String get authSignInTitle => 'سجّل دخول';

  @override
  String get authSignUpTitle => 'اعمل حساب';

  @override
  String get authEmailLabel => 'الإيميل';

  @override
  String get authPasswordLabel => 'كلمة السر';

  @override
  String get authConfirmPasswordLabel => 'اكتب كلمة السر تاني';

  @override
  String get authSignInButton => 'سجّل دخول';

  @override
  String get authSignUpButton => 'اعمل حساب';

  @override
  String get authContinueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get authContinueWithApple => 'المتابعة باستخدام Apple';

  @override
  String get authOrDivider => 'أو';

  @override
  String get authNoAccountPrompt => 'معندكش حساب؟ سجّل دلوقتي';

  @override
  String get authHaveAccountPrompt => 'عندك حساب؟ سجّل دخول';

  @override
  String get authPasswordMismatch => 'كلمة السر وتأكيدها مش زي بعض';

  @override
  String get authInvalidEmail => 'اكتب إيميل صحيح من فضلك';

  @override
  String get authPasswordTooShort => 'كلمة السر لازم تكون 8 حروف على الأقل';

  @override
  String get authPasswordNeedsLetterAndNumber =>
      'كلمة السر لازم يكون فيها حرف ورقم';

  @override
  String get authAcceptTermsLead => 'موافق على';

  @override
  String get authTermsLink => 'شروط الاستخدام';

  @override
  String get authAcceptTermsAnd => 'و';

  @override
  String get authPrivacyLink => 'سياسة الخصوصية';

  @override
  String get authMustAcceptTerms =>
      'لازم توافق على شروط الاستخدام وسياسة الخصوصية عشان تعمل حساب';

  @override
  String get settingsDeleteAccount => 'امسح حسابي';

  @override
  String get deleteAccountTitle => 'متأكد إنك عايز تمسح حسابك؟';

  @override
  String get deleteAccountBody =>
      'ده هيمسح حسابك وخطتك وقائمة التسوق والمفضلة وسجل الطبخ وبياناتك الغذائية وقياسات المتابعة. المسح نهائي ومش هينفع ترجع البيانات دي. لو عندك اشتراك ملوخية+ شغال، مسح الحساب مش بيلغيه. الغيه من Google Play أو App Store الأول عشان الخصم ما يفضلش شغال.';

  @override
  String get deleteAccountConfirmHint => 'اكتب DELETE للتأكيد';

  @override
  String get deleteAccountConfirmWord => 'DELETE';

  @override
  String get deleteAccountCta => 'حذف الحساب';

  @override
  String get deleteAccountNeedsRecentLogin =>
      'عشان نحافظ على أمان حسابك، سجّل خروج وادخل تاني، وبعدها جرّب تمسحه.';

  @override
  String deleteAccountFailed(Object message) {
    return 'تعذر حذف الحساب: $message';
  }

  @override
  String get portionsSaveThisMeal => 'احفظ للوجبة دي';

  @override
  String get portionsSaveAllMeals => 'احفظ لكل الوجبات';

  @override
  String portionsSavedThisMeal(Object count) {
    return 'الوصفة دي هتفتح على $count من دلوقتي.';
  }

  @override
  String portionsSavedAllMeals(Object count) {
    return 'الوصفات هتفتح على $count من دلوقتي.';
  }

  @override
  String waitlistRewardGranted(Object count) {
    return 'إنت في قائمة الانتظار، فـ$count يوم من ملوخية+ اتضافوا لحسابك.';
  }

  @override
  String get legalContactCta => 'كلّمنا';

  @override
  String get authMarketingOptIn =>
      'ابعتولي إيميلات من وقت للتاني عن وصفات ومميزات جديدة. اختياري، وتقدر توقفها في أي وقت.';

  @override
  String authGenericError(String message) {
    return 'حصلت مشكلة: $message';
  }

  @override
  String get settingsSignOut => 'سجّل خروج';

  @override
  String settingsSignedInAs(String email) {
    return 'داخل بإيميل $email';
  }

  @override
  String get emptyMealsMessage => 'لسه مفيش أكلات هنا. هتظهر أول ما نجهّزها.';

  @override
  String get seeMore => 'شوف أكتر';

  @override
  String get seeLess => 'شوف أقل';

  @override
  String get categoryBreakfast => 'فطار';

  @override
  String get categoryMainDish => 'طبق رئيسي';

  @override
  String get categorySide => 'طبق جانبي';

  @override
  String get categorySoupStew => 'شوربة وطواجن';

  @override
  String get categoryDessert => 'حلويات';

  @override
  String prepTimeMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة تجهيز',
      few: '$minutes دقايق تجهيز',
      two: 'دقيقتين تجهيز',
      one: 'دقيقة تجهيز',
    );
    return '$_temp0';
  }

  @override
  String cookTimeMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة طبخ',
      few: '$minutes دقايق طبخ',
      two: 'دقيقتين طبخ',
      one: 'دقيقة طبخ',
    );
    return '$_temp0';
  }

  @override
  String get servingsLabel => 'عدد الأفراد';

  @override
  String get ingredientsHeading => 'المكونات';

  @override
  String get stepsHeading => 'خطوات التحضير';

  @override
  String get viewFullRecipeCta => 'شوف الوصفة كلها';

  @override
  String get addToPlanButton => 'ضيف لخطة الأسبوع';

  @override
  String get chooseDayTitle => 'نضيفها ليوم إيه؟';

  @override
  String get clearDay => 'امسح اليوم ده';

  @override
  String mealAddedToDay(String day) {
    return 'اتضافت ليوم $day';
  }

  @override
  String get planTitle => 'الأسبوع ده';

  @override
  String get tapToChoose => 'دوس عشان تختار أكلة';

  @override
  String get addMealToDay => 'ضيف أكلة';

  @override
  String get chooseCategoryPrompt => 'اختار قسم';

  @override
  String get generateShoppingListButton => 'جهّز قائمة التسوق';

  @override
  String get selectAllDaysLabel => 'كل الأيام';

  @override
  String get selectAllDaysHint =>
      'شيل العلامة من اليوم اللي مش عايز تضيف مكوناته لقائمة التسوق.';

  @override
  String get emptyPlanMessage =>
      'خطة الأسبوع لسه فاضية. دوس على أي يوم وضيف أكلة.';

  @override
  String get autoManagedPlanBanner =>
      'خطة الأسبوع بتتجهّز تلقائيًا على حسب بياناتك وأهدافك. عدّل بياناتك عشان تغيّر الأكلات.';

  @override
  String get premiumNoPlanYetMessage =>
      'كمّل بياناتك الغذائية عشان نجهّز لك خطة أسبوع تناسب أهدافك.';

  @override
  String get regeneratePlanTooltip => 'جهّز خطة الأسبوع من جديد';

  @override
  String get noSuitableMealForDayMessage =>
      'مفيش أكلة مناسبة لبياناتك في اليوم ده.';

  @override
  String get rerollMealTooltip => 'اختار حاجة تانية';

  @override
  String get changeMealCta => 'غيّرها';

  @override
  String get noAlternativeMealMessage =>
      'مفيش بديل تاني مناسب لبياناتك هنا دلوقتي.';

  @override
  String get shoppingListTitle => 'قائمة التسوق';

  @override
  String get addItemButton => 'ضيف حاجة';

  @override
  String get addItemDialogTitle => 'عايز تضيف إيه؟';

  @override
  String get addItemHint => 'زي مناديل المطبخ';

  @override
  String get shareListButton => 'شارك القائمة';

  @override
  String get emptyShoppingListMessage =>
      'قائمة التسوق لسه فاضية. ضيف أكلات لخطة الأسبوع وجهّزها منها.';

  @override
  String get removeItem => 'شيل من القائمة';

  @override
  String get shoppingListEstimatedTotalLabel => 'الإجمالي التقريبي';

  @override
  String get shoppingListTotalCaption =>
      'للمكونات اللي في القائمة دي، بالكميات المحددة لكل أكلة';

  @override
  String get shoppingListCostIncomplete =>
      'في مكونات لسه مالهاش سعر، فالإجمالي ده تقدير لجزء من القائمة بس.';

  @override
  String get searchIngredientTitle => 'دوّر على مكوّن';

  @override
  String get searchIngredientHint => 'اكتب اسم المكوّن…';

  @override
  String get usuallyAvailableAt => 'بيتلاقى عادة في';

  @override
  String get noIngredientResults => 'مفيش نتائج.';

  @override
  String get searchStartPrompt => 'اكتب اسم المكوّن عشان تعرف ممكن تلاقيه فين.';

  @override
  String get openInMaps => 'افتح في الخريطة';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get languageSectionTitle => 'اللغة';

  @override
  String get aboutSectionTitle => 'عن التطبيق';

  @override
  String get aboutBody =>
      'ملوخية بيساعدك ترتّب أكل الأسبوع بوصفات مصرية للبيت، ويحوّل خطتك لقائمة تسوق. عشان ما تفضلش واقف في المطبخ بتفكّر: هنعمل إيه النهارده وإيه اللي ناقصنا؟';

  @override
  String get aboutBodyPremium =>
      'ومع ملوخية+، قولنا أهدافك واحتياجاتك، وهنجهّز لك خطة أكل أسبوعية بسعرات وماكروز وكميات مقترحة لكل أكلة. والخطة بتتحدّث مع تغيّر احتياجاتك.';

  @override
  String get aboutBodyPrivacy =>
      'الوصفات أكل حقيقي بيتعمل في البيت، ومش مولّدة بالذكاء الاصطناعي. بياناتك ومتابعتك خاصين بحسابك. المساعد الاختياري هو الاستثناء الوحيد: راجع سياسة الخصوصية.';

  @override
  String get daySat => 'السبت';

  @override
  String get daySun => 'الأحد';

  @override
  String get dayMon => 'الإثنين';

  @override
  String get dayTue => 'الثلاثاء';

  @override
  String get dayWed => 'الأربعاء';

  @override
  String get dayThu => 'الخميس';

  @override
  String get dayFri => 'الجمعة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'احفظ';

  @override
  String get delete => 'حذف';

  @override
  String get doneButton => 'تمام';

  @override
  String get storeCategorySupermarket => 'سوبر ماركت';

  @override
  String get storeCategorySouk => 'سوق أو محل خضار';

  @override
  String get storeCategoryButcher => 'جزار';

  @override
  String get storeCategorySpiceShop => 'عطّار';

  @override
  String get storeCategoryBakery => 'فرن أو مخبز';

  @override
  String get storeCategoryFishmonger => 'سمّاك';

  @override
  String get sectionProduce => 'خضار وفاكهة';

  @override
  String get sectionMeatPoultry => 'لحوم ودواجن';

  @override
  String get sectionFish => 'أسماك';

  @override
  String get sectionDairy => 'ألبان';

  @override
  String get sectionPantry => 'حاجات المطبخ الأساسية';

  @override
  String get sectionSpice => 'بهارات';

  @override
  String get sectionLegume => 'بقوليات';

  @override
  String get sectionBreadGrain => 'عيش وحبوب';

  @override
  String get sectionOther => 'أخرى';

  @override
  String get addSheetHiddenNote =>
      'الأكلات اللي مش مناسبة لبياناتك مش ظاهرة هنا.';

  @override
  String get addSheetFitsDay => 'مناسبة لهدف اليوم';

  @override
  String get addSheetOverDay => 'أكتر من هدف اليوم';

  @override
  String addSheetRemainingCalories(String amount) {
    return 'فاضلك النهارده $amount';
  }

  @override
  String addSheetOverCalories(String amount) {
    return 'أعلى من هدف النهارده بـ$amount';
  }

  @override
  String get shoppingListViewByMeal => 'حسب الأكلة';

  @override
  String get shoppingListViewCombined => 'مجمّعة';

  @override
  String shoppingListUsedInMeals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لـ$count أكلة',
      many: 'لـ$count أكلة',
      few: 'لـ$count أكلات',
      two: 'لأكلتين',
      one: 'لأكلة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get progressSaveFailed => 'معرفناش نحفظ القياس. جرّب تاني.';

  @override
  String progressWaistRangeError(int min, int max) {
    return 'اكتب محيط خصر ما بين $min و$max سم';
  }

  @override
  String progressBodyFatRangeError(int min, int max) {
    return 'اكتب نسبة دهون ما بين $min٪ و$max٪';
  }

  @override
  String get nutritionProfileTitle => 'ملفي الغذائي';

  @override
  String get nutritionCreateCta => 'كمّل بياناتي الغذائية';

  @override
  String get nutritionEditCta => 'عدّل بياناتي';

  @override
  String get viewProgressTooltip => 'شوف متابعتك';

  @override
  String get nutritionResetCta => 'ابدأ بياناتك من جديد';

  @override
  String get nutritionDeleteCta => 'حذف الملف الغذائي';

  @override
  String get nutritionDeleteConfirmMessage =>
      'ده هيمسح ملفك الغذائي بس. أكلك المحفوظ وخطة أسبوعك مش هيتأثروا.';

  @override
  String get nutritionSaveCta => 'احفظ بياناتي';

  @override
  String get nutritionSectionBasicInfo => 'شوية بيانات عنك';

  @override
  String get nutritionAge => 'السن';

  @override
  String get nutritionHeightCm => 'الطول (سم)';

  @override
  String get nutritionCurrentWeightKg => 'الوزن الحالي (كجم)';

  @override
  String get nutritionTargetWeightKg => 'الوزن اللي عايز توصله (كجم، اختياري)';

  @override
  String get nutritionFieldRequired => 'البيان ده مطلوب';

  @override
  String nutritionAgeRangeError(int min, int max) {
    return 'اكتب سن ما بين $min و$max سنة';
  }

  @override
  String nutritionHeightRangeError(int min, int max) {
    return 'اكتب طول ما بين $min و$max سم';
  }

  @override
  String nutritionWeightRangeError(int min, int max) {
    return 'اكتب وزن ما بين $min و$max كجم';
  }

  @override
  String get nutritionSex => 'الجنس البيولوجي';

  @override
  String get nutritionSexNote => 'بنستخدمه لحساب السعرات بس';

  @override
  String get nutritionSexMale => 'ذكر';

  @override
  String get nutritionSexFemale => 'أنثى';

  @override
  String get nutritionActivityLevelTitle => 'مستوى النشاط';

  @override
  String get activitySedentary => 'قليل الحركة';

  @override
  String get activitySedentaryDesc =>
      'حركة قليلة ومعظم اليوم قعدة أو شغل مكتبي';

  @override
  String get activityLightlyActive => 'نشاط خفيف';

  @override
  String get activityLightlyActiveDesc => 'تمرين خفيف من 1 لـ3 أيام في الأسبوع';

  @override
  String get activityModeratelyActive => 'نشاط متوسط';

  @override
  String get activityModeratelyActiveDesc =>
      'تمرين متوسط من 3 لـ5 أيام في الأسبوع';

  @override
  String get activityVeryActive => 'نشاط عالي';

  @override
  String get activityVeryActiveDesc =>
      'تمرين بمجهود عالي من 6 لـ7 أيام في الأسبوع';

  @override
  String get activityExtremelyActive => 'نشاط مكثف جدًا';

  @override
  String get activityExtremelyActiveDesc =>
      'تمرين بمجهود عالي جدًا أو شغل بدني تقيل، وأحيانًا تمرين مرتين في اليوم';

  @override
  String get nutritionGoalTitle => 'هدفك';

  @override
  String get goalMaintain => 'أثبت وزني';

  @override
  String get goalLoseGradually => 'أنزّل وزني بالتدريج';

  @override
  String get goalGainGradually => 'أزوّد وزني بالتدريج';

  @override
  String get goalCustom => 'أحدد أهدافي الغذائية بنفسي';

  @override
  String get nutritionCalculatedTargetTitle => 'الهدف اليومي التقديري';

  @override
  String get nutritionCalculationExplanationTitle => 'السعرات اتحسبت إزاي؟';

  @override
  String get nutritionSeeCalculationSubtitle =>
      'شوف الأرقام اللي بنينا عليها التقدير';

  @override
  String get nutritionAdvancedLimitsTitle => 'حدود إضافية (اختياري)';

  @override
  String get nutritionRestingCalories => 'احتياج السعرات وقت الراحة (تقديري)';

  @override
  String get nutritionActivityAdjustment => 'التقدير على حسب نشاطك';

  @override
  String get nutritionGoalAdjustment => 'تعديل الهدف';

  @override
  String get nutritionFinalEstimate => 'الهدف اليومي التقديري للسعرات';

  @override
  String get nutritionBelowSafetyFloorWarning =>
      'الرقم اللي طلع منخفض جدًا، فاقترحنا حد أدنى أأمن بدل منه. استخدم هدف تحدده بنفسك أو استشير دكتور أو أخصائي تغذية.';

  @override
  String get nutritionEstimateNotPrescription =>
      'دي تقديرات للمعلومات العامة، مش وصفة طبية.';

  @override
  String get nutritionManualModeToggle => 'أحدد أهدافي بنفسي';

  @override
  String get nutritionDailyCalories => 'السعرات اليومية (كالوري)';

  @override
  String get nutritionDailyProtein => 'البروتين اليومي (جم)';

  @override
  String get nutritionDailyCarbs => 'الكربوهيدرات اليومية (جم)';

  @override
  String get nutritionDailyFat => 'الدهون اليومية (جم)';

  @override
  String get nutritionDailyFiber => 'الألياف اليومية (جم)';

  @override
  String get nutritionSodiumLimit => 'حد الصوديوم (مجم، اختياري)';

  @override
  String get nutritionSugarLimit => 'حد السكر (جم، اختياري)';

  @override
  String get nutritionSatFatLimit => 'حد الدهون المشبعة (جم، اختياري)';

  @override
  String get nutritionAllergiesTitle => 'الحساسية وعدم التحمل';

  @override
  String get nutritionAllergiesSubtitle =>
      'اختار أي حاجة لازم تتجنبها في أكلك. لو مفيش، سيب الاختيارات فاضية.';

  @override
  String get nutritionPreferencesTitle => 'التفضيلات الغذائية';

  @override
  String get nutritionPreferencesSubtitle =>
      'اختياري. اختار الحاجات اللي تناسب طريقتك في الأكل.';

  @override
  String get nutritionReligiousTitle => 'التفضيلات الدينية والمكونات';

  @override
  String get nutritionReligiousSubtitle =>
      'قواعد غذائية اختيارية بيتبعها بعض الناس.';

  @override
  String get nutritionNoneSelected => 'لسه مفيش اختيارات';

  @override
  String nutritionSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عدد الاختيارات: $count',
      few: '$count اختيارات',
      two: 'اختيارين',
      one: 'اختيار واحد',
    );
    return '$_temp0';
  }

  @override
  String get allergyLactoseIntolerance => 'عدم تحمل اللاكتوز';

  @override
  String get allergyMilkAllergy => 'حساسية اللبن';

  @override
  String get allergyEggAllergy => 'حساسية البيض';

  @override
  String get allergyGlutenAvoidance => 'تجنب الجلوتين';

  @override
  String get allergyWheatAllergy => 'حساسية القمح';

  @override
  String get allergyPeanutAllergy => 'حساسية الفول السوداني';

  @override
  String get allergyTreeNutAllergy => 'حساسية المكسرات';

  @override
  String get allergySesameAllergy => 'حساسية السمسم';

  @override
  String get allergySoyAllergy => 'حساسية الصويا';

  @override
  String get allergyFishAllergy => 'حساسية السمك';

  @override
  String get allergyShellfishAllergy => 'حساسية المحار';

  @override
  String get prefVegetarian => 'نباتي';

  @override
  String get prefVegan => 'نباتي من غير أي منتجات حيوانية';

  @override
  String get prefPescatarian => 'نباتي وباكل سمك';

  @override
  String get prefNoRedMeat => 'من غير لحمة حمرا';

  @override
  String get prefNoPoultry => 'من غير فراخ أو طيور';

  @override
  String get prefNoSeafood => 'من غير مأكولات بحرية';

  @override
  String get prefLowFat => 'قليل الدهون';

  @override
  String get prefLowSatFat => 'قليل الدهون المشبعة';

  @override
  String get prefLowSodium => 'قليل الصوديوم';

  @override
  String get prefLowSugar => 'قليل السكر';

  @override
  String get prefHighProtein => 'عالي البروتين';

  @override
  String get prefHighFiber => 'عالي الألياف';

  @override
  String get prefLowerCarb => 'أقل كربوهيدرات';

  @override
  String get religHalalOnly => 'مكونات حلال بس';

  @override
  String get religNoPork => 'من غير مكونات جاية من الخنزير';

  @override
  String get religSyamiFasting => 'صيامي (الصيام القبطي)';

  @override
  String get nutritionExcludedIngredientsTitle => 'مكونات مش عايزها في خطتك';

  @override
  String get nutritionExcludedIngredientsSubtitle => 'مش هنحطها في خطتك أبدًا.';

  @override
  String get nutritionDislikedIngredientsTitle => 'مكونات مش بتحبها';

  @override
  String get nutritionDislikedIngredientsSubtitle =>
      'هنبعدها عن خطتك برضه. دي قائمة منفصلة للحاجات اللي مش بتحب طعمها.';

  @override
  String get nutritionAddIngredient => 'ضيف مكوّن';

  @override
  String get nutritionDisclaimerTitle => 'خلي بالك';

  @override
  String get nutritionDisclaimerBody =>
      'القيم الغذائية والأهداف اليومية دي تقديرات للمعلومات العامة، ومش نصيحة طبية. لو عندك حالة صحية، حساسية أكل، حمل، اضطراب في الأكل أو احتياجات غذائية خاصة، استشير مختص صحي مؤهل.';

  @override
  String get nutritionUnder18Label => 'سني أقل من 18 سنة';

  @override
  String get nutritionPregnantLabel => 'أنا حامل أو مرضعة';

  @override
  String get nutritionMedicalDietLabel => 'ماشي على نظام أكل موصوف طبيًا';

  @override
  String get nutritionSafetyRedirectMessage =>
      'على حسب البيانات اللي دخلتها، الأفضل تحدد أهدافك بنفسك وتستشير مختص مؤهل بدل الحساب التلقائي.';

  @override
  String get nutritionNoProfileTitle => 'يلا نجهز خطتك';

  @override
  String get nutritionNoProfileBody =>
      'قولنا أهدافك ومستوى نشاطك وأي احتياجات غذائية عندك. وهنجهّز لك خطة أكل للأسبوع بسعرات وماكروز وكميات مقترحة، في خطوات بسيطة.';

  @override
  String get nutritionSectionTitle => 'القيم الغذائية';

  @override
  String get nutritionServingSize => 'حجم الحصة';

  @override
  String get nutritionServings => 'عدد الحصص';

  @override
  String get nutritionCalories => 'السعرات';

  @override
  String get nutritionProtein => 'البروتين';

  @override
  String get nutritionCarbs => 'الكربوهيدرات';

  @override
  String get nutritionFat => 'الدهون';

  @override
  String get nutritionSatFat => 'الدهون المشبعة';

  @override
  String get nutritionFiber => 'الألياف';

  @override
  String get nutritionSugar => 'السكر';

  @override
  String get nutritionSodium => 'الصوديوم';

  @override
  String get nutritionDataIncomplete => 'لسه بنراجع القيم الغذائية.';

  @override
  String get nutritionPerServing => 'لكل حصة';

  @override
  String get nutritionForYourServing => 'للكمية اللي اخترتها';

  @override
  String get costLabel => 'التكلفة';

  @override
  String get costSectionTitle => 'التكلفة التقريبية';

  @override
  String get costForYourServing => 'للكمية اللي اخترتها';

  @override
  String get costDataIncomplete => 'تكلفة الوصفة لسه مش متاحة.';

  @override
  String get costPerServingCaption => 'للحصة، تقريبًا';

  @override
  String get costPerServingShortCaption => 'للحصة';

  @override
  String costAmountEgp(String amount) {
    return '$amount جنيه';
  }

  @override
  String get weekCostTitle => 'خطة الأسبوع';

  @override
  String get weekCostCaption => 'تقريبًا، بالأكلة كاملة';

  @override
  String weekCostPartialNote(int priced, int planned) {
    return '$priced من $planned أكلات متسعّرة لحد دلوقتي، يعني ده تقدير مبدئي.';
  }

  @override
  String get weekCostNonePriced =>
      'مفيش ولا أكلة من أكلات الأسبوع ده ليها تقدير تكلفة لحد دلوقتي.';

  @override
  String homeWeekCostLine(String amount) {
    return 'أكلات الأسبوع: حوالي $amount';
  }

  @override
  String homeWeekCostPartial(String amount) {
    return 'أكلات الأسبوع: حوالي $amount لحد دلوقتي';
  }

  @override
  String get budgetMealFinderTitle => 'أكلات في حدود ميزانيتك';

  @override
  String get budgetMealFinderSubtitle =>
      'قولنا معاك كام، وهنجيبلك أكلات تناسب المبلغ ده.';

  @override
  String get budgetMealFinderCta => 'دور على أكلات';

  @override
  String get budgetMealFinderAmountLabel => 'معاك كام؟ (جنيه)';

  @override
  String get budgetMealFinderCategoryLabel => 'نوع الوجبة';

  @override
  String get budgetMealFinderCategoryAny => 'أي نوع';

  @override
  String get budgetMealFinderEmptyResults =>
      'مفيش أكلات في حدود المبلغ ده دلوقتي. جرّب مبلغ أكبر.';

  @override
  String get budgetMealFinderNoInput =>
      'اكتب مبلغ عشان نوريك الأكلات اللي في حدوده.';

  @override
  String get budgetMealFinderCostNote =>
      'كل وصفة موضّح فيها تكلفة الحصة التقريبية، ومتاحة من أول ما تبدأ.';

  @override
  String get nutritionBudgetSectionTitle => 'الميزانية (اختياري)';

  @override
  String get nutritionBudgetSubtitle =>
      'حدد أقصى مبلغ عايز تصرفه عشان نراعيه في خطتك.';

  @override
  String get nutritionBudgetAmountLabel => 'المبلغ (جنيه)';

  @override
  String get nutritionBudgetPeriodLabel => 'لكل';

  @override
  String get nutritionBudgetPeriodMeal => 'وجبة';

  @override
  String get nutritionBudgetPeriodDay => 'يوم';

  @override
  String get nutritionBudgetPeriodWeek => 'أسبوع';

  @override
  String get nutritionBudgetPeriodMonth => 'شهر';

  @override
  String get allergenBannerTitle => 'معلومات عن مسببات الحساسية';

  @override
  String get allergenBannerCrossContamination =>
      'ممكن نفس المطبخ يحضّر أكلات تانية فيها مسببات حساسية مش مكتوبة هنا.';

  @override
  String get whyThisFitsYouTitle => 'ليه الأكلة دي مناسبة لبياناتك؟';

  @override
  String get doesNotFitProfileTitle => 'مش مناسبة لبياناتك الغذائية';

  @override
  String get reasonFitsCalorieTarget => 'في حدود هدف السعرات بتاعك';

  @override
  String get reasonHighProtein => 'غنية بالبروتين';

  @override
  String get reasonGoodFiber => 'مصدر كويس للألياف';

  @override
  String get reasonWithinFatLimit => 'في حدود الدهون اللي اخترتها';

  @override
  String get reasonWithinSatFatLimit => 'في حدود الدهون المشبعة اللي اخترتها';

  @override
  String get reasonWithinSodiumLimit => 'في حدود الصوديوم اللي اخترته';

  @override
  String get reasonWithinSugarLimit => 'في حدود السكر اللي اخترته';

  @override
  String get reasonNutritionDataIncomplete => 'لسه بنراجع القيم الغذائية';

  @override
  String violatesStrictAllergyReason(String allergy) {
    return 'فيها $allergy';
  }

  @override
  String violatesStrictPreferenceReason(String preference) {
    return 'مش ماشية مع اختيارك: $preference';
  }

  @override
  String violatesExcludedIngredientReason(String ingredient) {
    return 'فيها $ingredient اللي مش عايزه في خطتك';
  }

  @override
  String violatesDislikedIngredientReason(String ingredient) {
    return 'فيها $ingredient اللي مش بتحبه';
  }

  @override
  String get plannerNutritionSummaryTitle => 'القيم الغذائية في خطتك';

  @override
  String get plannerTargetBelow => 'أقل من الهدف';

  @override
  String get plannerTargetNear => 'قريب من الهدف';

  @override
  String get plannerTargetAbove => 'أعلى من الهدف';

  @override
  String get substituteIngredientCta => 'بدّل المكوّن ده';

  @override
  String get substituteIngredientTitle => 'اختار بديل للمكوّن';

  @override
  String get substituteUseOriginal => 'ارجع للمكوّن الأصلي';

  @override
  String get substituteMayChangeTasteNote => 'ممكن يغيّر الطعم أو القوام';

  @override
  String get substitutedBadge => 'اتبدّل';

  @override
  String get premiumLockedTitle => 'افتحها مع ملوخية+';

  @override
  String get premiumLockedGenericDescription => 'الميزة دي جزء من ملوخية+.';

  @override
  String get premiumUnlockCta => 'شوف مميزات ملوخية+';

  @override
  String get subscriptionScreenTitle => 'ملوخية+';

  @override
  String get subscriptionHeroTitle => 'ملوخية';

  @override
  String get subscriptionHeroTagline =>
      'أكل مصري على حسب أهدافك، بسعرات وماكروز ووجبات تناسب بياناتك.';

  @override
  String get subscriptionBenefitsTitle => 'ملوخية+ بتقدّم لك إيه؟';

  @override
  String get benefitNutritionProfile => 'سعرات وماكروز مخصصة ليك';

  @override
  String get benefitSmartRecommendations => 'اقتراحات أكل تراعي هدفك';

  @override
  String get benefitAllergyFiltering =>
      'اختيارات تراعي الحساسية والقيود الغذائية';

  @override
  String get benefitDashboardTracking =>
      'شوف سعراتك وماكروزك ومتابعتك على مدار الأسبوع';

  @override
  String get benefitFiltersSubstitutions =>
      'اختيارات غذائية أكتر وبدائل للمكونات';

  @override
  String get benefitFutureFeatures => 'كل المميزات الجديدة اللي هتنزل';

  @override
  String get planMonthlyLabel => 'شهري';

  @override
  String get planYearlyLabel => 'سنوي';

  @override
  String planYearlySavings(int percent) {
    return 'وفّر $percent%';
  }

  @override
  String get subscribeCta => 'اشترك';

  @override
  String get restorePurchasesCta => 'استعادة المشتريات';

  @override
  String get restorePurchasesSuccess => 'رجّعنا مشترياتك.';

  @override
  String get restorePurchasesNone => 'مفيش اشتراك سابق مرتبط بالحساب ده.';

  @override
  String get purchaseErrorGeneric => 'معرفناش نكمّل عملية الشراء. جرّب تاني.';

  @override
  String get purchaseInProgress => 'بنعالج طلبك…';

  @override
  String get purchasePreparingCheckout => 'بنجهّز الدفع…';

  @override
  String get subscriptionPricesLoading => 'بنجيب الأسعار…';

  @override
  String get subscriptionOptionUnavailable => 'مش متاح';

  @override
  String get termsOfServiceLabel => 'شروط الاستخدام';

  @override
  String get privacyPolicyLabel => 'سياسة الخصوصية';

  @override
  String get faqTitle => 'أسئلة بتتكرر';

  @override
  String get faqQ1 => 'أقدر ألغي الاشتراك في أي وقت؟';

  @override
  String get faqA1 =>
      'أيوه. تقدر تلغي من إعدادات الاشتراكات في جهازك في أي وقت، وهتفضل تستخدم ملوخية+ لحد ما فترة الاشتراك اللي دفعت لها تخلص.';

  @override
  String get faqQ2 => 'هيحصل إيه لبياناتي لو لغيت الاشتراك؟';

  @override
  String get faqA2 =>
      'مفيش حاجة هتتمسح. بياناتك الغذائية وخطة الأسبوع وتفضيلاتك المحفوظة هيفضلوا زي ما هم. المميزات المدفوعة بس هتقف لحد ما تشترك تاني.';

  @override
  String get faqQ3 => 'ده استشارة طبية؟';

  @override
  String get faqA3 =>
      'لأ. ملوخية+ بتقدّم تقديرات غذائية عامة تساعدك في التخطيط، مش استشارة طبية. راجع التنويه في بياناتك الغذائية.';

  @override
  String get faqQ4 => 'إيه طرق الدفع المتاحة؟';

  @override
  String get faqA4 =>
      'طرق الدفع المسجلة في حسابك على Google Play أو App Store.';

  @override
  String get comparisonTitle => 'قارن بين الخطط';

  @override
  String get comparisonSubtitle => 'دوس عشان تشوف كل خطة فيها إيه';

  @override
  String get comparisonFreeTitle => 'ملوخية';

  @override
  String get comparisonPremiumTitle => 'ملوخية';

  @override
  String get compareRecipes => 'وصفات مصرية';

  @override
  String get compareCategories => 'تصنيفات الوصفات';

  @override
  String get compareSearch => 'البحث';

  @override
  String get compareIngredientsDb => 'مكتبة المكونات';

  @override
  String get compareFavorites => 'المفضلة';

  @override
  String get compareShoppingList => 'قائمة التسوق';

  @override
  String get compareBasicPlanner => 'خطة أسبوعية أساسية';

  @override
  String get compareBasicNutrition => 'معلومات غذائية أساسية';

  @override
  String get comparePersonalizedProfile => 'ملف غذائي شخصي';

  @override
  String get compareDailyCalories => 'حساب السعرات اليومية';

  @override
  String get compareMacroTargets => 'أهداف البروتين والكارب والدهون';

  @override
  String get compareSmartRecommendations => 'اقتراحات وجبات ذكية';

  @override
  String get compareAllergyFiltering => 'فلترة الحساسية والقيود الغذائية';

  @override
  String get compareWeeklyDashboard => 'لوحة القيم الغذائية الأسبوعية';

  @override
  String get compareMacroTracking => 'متابعة البروتين والكارب والدهون';

  @override
  String get compareSubstitutions => 'استبدال المكونات';

  @override
  String get compareAdvancedFilters => 'فلاتر غذائية متقدمة';

  @override
  String get compareFutureFeatures => 'كل المميزات الجديدة اللي هتنزل';

  @override
  String get currentPlanFreeTitle => 'ملوخية';

  @override
  String get currentPlanFreeSubtitle => 'تبدأ من غير اشتراك مدفوع';

  @override
  String get currentPlanPremiumTitle => 'ملوخية';

  @override
  String get upgradeCta => 'شوف ملوخية+';

  @override
  String get activeSubscriptionLabel => 'اشتراك فعّال';

  @override
  String renewalDateLabel(String date) {
    return 'ملوخية+ متاح لحد $date';
  }

  @override
  String get manageSubscriptionCta => 'إدارة الاشتراك';

  @override
  String get subscriptionSectionTitle => 'الاشتراك';

  @override
  String get promoCodeSectionTitle => 'عندك كود؟';

  @override
  String get promoCodeHint => 'اكتب الكود';

  @override
  String get promoCodeRedeemCta => 'فعّل الكود';

  @override
  String promoCodeSuccess(int days) {
    return 'تمام! ملوخية+ اتفعّلت لمدة $days يوم كمان.';
  }

  @override
  String get promoCodeNotFound => 'الكود ده مش صحيح.';

  @override
  String get promoCodeInactive => 'الكود ده مش شغال دلوقتي.';

  @override
  String get promoCodeExpired => 'الكود ده خلصت صلاحيته.';

  @override
  String get promoCodeLimitReached => 'الكود ده وصل للحد الأقصى للاستخدام.';

  @override
  String get promoCodeAlreadyRedeemed => 'إنت استخدمت الكود ده قبل كده.';

  @override
  String get promoCodeGenericError => 'معرفناش نفعّل الكود. جرّب تاني.';

  @override
  String get creatingPersonalizedPlanMessage => 'بنجهز خطتك…';

  @override
  String get creatingPersonalizedPlanSubtitle =>
      'بنختار لك وجبات تناسب هدفك واحتياجاتك.';

  @override
  String get updatingPlanMessage => 'بنحدّث خطتك…';

  @override
  String get needsChangedMessage => 'احتياجاتك اتغيرت، بنحدّث خطتك…';

  @override
  String get planReadyTitle => 'خطتك جاهزة';

  @override
  String get planGenerationErrorMessage =>
      'معرفناش نجهّز خطتك دلوقتي. بياناتك اتحفظت، جرّب تاني.';

  @override
  String get retryCta => 'جرّب تاني';

  @override
  String get todaysMealsTitle => 'وجبات النهارده';

  @override
  String get weeklyPlanTitle => 'الخطة الأسبوعية';

  @override
  String get editProfileCta => 'عدّل بياناتك';

  @override
  String get portionLabel => 'الكمية';

  @override
  String get noMealsPlannedTodayMessage => 'مفيش وجبات متخططة النهارده لسه.';

  @override
  String get progressTitle => 'متابعتك';

  @override
  String get addProgressCta => 'سجّل قياس جديد';

  @override
  String get progressDateLabel => 'التاريخ';

  @override
  String get dailyTargetsSectionTitle => 'اللي بنستهدفه كل يوم';

  @override
  String get progressWeightLabel => 'الوزن (كجم)';

  @override
  String get progressMoreDetailsTitle => 'تفاصيل زيادة (اختياري)';

  @override
  String get progressWaistLabel => 'محيط الخصر (سم، اختياري)';

  @override
  String get progressBodyFatLabel => 'نسبة الدهون % (اختياري)';

  @override
  String get progressNoteLabel => 'ملاحظة (اختياري)';

  @override
  String get progressSaveCta => 'احفظ القياس';

  @override
  String get progressEmptyMessage =>
      'لسه مفيش قياسات متسجلة. سجّل أول قياس وابدأ المتابعة.';

  @override
  String get startingWeightLabel => 'الوزن الأول';

  @override
  String get currentWeightSummaryLabel => 'الوزن الحالي';

  @override
  String get goalWeightLabel => 'الوزن المستهدف';

  @override
  String timeToGoalWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حوالي $count أسبوع حتى الوزن المستهدف',
      many: 'حوالي $count أسبوعًا حتى الوزن المستهدف',
      few: 'حوالي $count أسابيع حتى الوزن المستهدف',
      two: 'حوالي أسبوعين حتى الوزن المستهدف',
      one: 'حوالي أسبوع حتى الوزن المستهدف',
    );
    return '$_temp0';
  }

  @override
  String timeToGoalMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حوالي $count شهر حتى الوزن المستهدف',
      many: 'حوالي $count شهرًا حتى الوزن المستهدف',
      few: 'حوالي $count أشهر حتى الوزن المستهدف',
      two: 'حوالي شهرين حتى الوزن المستهدف',
      one: 'حوالي شهر حتى الوزن المستهدف',
    );
    return '$_temp0';
  }

  @override
  String get goalWeightReachedNote =>
      'وصلت للوزن اللي مستهدفه، فمش بنطبّق أي عجز في السعرات.';

  @override
  String get weightChangeLabel => 'التغيّر في الوزن';

  @override
  String get recentEntriesTitle => 'آخر القياسات';

  @override
  String weightAmountKg(String weight) {
    return '$weight كجم';
  }

  @override
  String kcalAmount(String amount) {
    return '$amount سعرة حرارية';
  }

  @override
  String gramsAmount(String amount) {
    return '$amount جم';
  }

  @override
  String milligramsAmount(String amount) {
    return '$amount مجم';
  }

  @override
  String get progressCelebrationTitle => 'خطوة حلوة لقدّام!';

  @override
  String progressCloserToGoalMessage(String kg) {
    return 'قربت $kg كجم من هدفك.';
  }

  @override
  String get progressSteadyMessage => 'وزنك ثابت، زي الهدف اللي اخترته.';

  @override
  String get celebrationDismissCta => 'تمام!';

  @override
  String get dailyCalorieTargetLabel => 'هدف السعرات اليومي';

  @override
  String get proteinTargetLabel => 'هدف البروتين';

  @override
  String get carbTargetLabel => 'هدف الكربوهيدرات';

  @override
  String get fatTargetLabel => 'هدف الدهون';

  @override
  String get activityLevelLabel => 'مستوى النشاط';

  @override
  String get customTargetsExplanationNote =>
      'الأهداف المخصصة بتتحدد يدويًا. تغيير الوزن أو النشاط مش هيغيّر السعرات أو الماكروز تلقائيًا، لكن الحساسية والقيود الغذائية هتفضل تحدّث خطة الوجبات.';

  @override
  String get markCookedCta => 'طبختها';

  @override
  String get cookedSectionTitle => 'طبخت الأكلة دي؟';

  @override
  String get alreadyCookedLabel => 'طبخت الأكلة دي';

  @override
  String cookedOnLabel(String date) {
    return 'اتطبخت في $date';
  }

  @override
  String get rateMealTitle => 'كانت عاملة إزاي؟';

  @override
  String get rateMealPrompt => 'دوس على نجمة وقيّم الأكلة';

  @override
  String get yourRatingLabel => 'تقييمك';

  @override
  String get skipRatingCta => 'مش دلوقتي';

  @override
  String get saveRatingCta => 'احفظ التقييم';

  @override
  String get cookAgainCta => 'اطبخها تاني';

  @override
  String get historyTitle => 'سجل الطبخ';

  @override
  String get historyEmptyMessage =>
      'لسه مفيش أكلات في سجلك. لما تخلص أكلة، دوس «طبختها» عشان تحفظها هنا.';

  @override
  String ratingStarSemanticLabel(int rating) {
    return '$rating من 5 نجوم';
  }

  @override
  String get addPhotoCta => 'ضيف صورة';

  @override
  String get changePhotoCta => 'غيّر الصورة';

  @override
  String get takePhotoCta => 'صوّر دلوقتي';

  @override
  String get choosePhotoCta => 'اختار من الصور';

  @override
  String get photoPrivateNote => 'صورك مش هيشوفها غيرك.';

  @override
  String get photoUploadingLabel => 'بنضيف صورتك';

  @override
  String get photoUploadFailedMessage =>
      'الأكلة اتسجلت، بس معرفناش نرفع الصورة.';

  @override
  String get photoUnreadableMessage => 'الملف ده مش صورة نقدر نقراها.';

  @override
  String get cookedPhotoSemanticLabel => 'صورة الأكلة اللي طبختها';

  @override
  String get deleteEntryCta => 'امسح التسجيل ده';

  @override
  String get deleteEntryTitle => 'تمسح التسجيل ده؟';

  @override
  String get deleteEntryMessage => 'ده هيشيل الأكلة من سجلك، ومعاها صورتها.';

  @override
  String get entryOptionsSemanticLabel => 'اختيارات التسجيل ده';

  @override
  String get reminderChannelName => 'التذكيرات';

  @override
  String get reminderChannelDescription =>
      'أفكار أكلات وتذكير بتسجيل الأكل والتقدم الأسبوعي';

  @override
  String get reminderIdeaTitle => 'الأكل النهارده إيه؟';

  @override
  String get reminderIdeaBody => 'دوس واختار أكلة للنهارده.';

  @override
  String get reminderCookedTitle => 'طبخت إيه النهارده؟';

  @override
  String get reminderCookedBody =>
      'سجّلها في ثواني عشان تفضل فاكر الأكلات اللي عملتها.';

  @override
  String get reminderProgressTitle => 'نسجّل قياس الأسبوع؟';

  @override
  String get reminderProgressBody => 'قياس كل أسبوع يساعدك تتابع هدفك.';

  @override
  String get remindersSectionTitle => 'التذكيرات';

  @override
  String get reminderAutomaticStatus =>
      'الإشعارات مسموح بيها، والتذكيرات متظبطة تلقائيًا.';

  @override
  String get remindersSectionSubtitle =>
      'التذكيرات بتتظبط تلقائيًا على موبايلك. تقدر تتحكم في السماح بالإشعارات من إعدادات الموبايل.';

  @override
  String get reminderIdeaLabel => 'فكرة أكلة';

  @override
  String get reminderIdeaHint => 'لما الجوع يجي ومفيش فكرة';

  @override
  String get reminderCookedLabel => 'سجل الطبخ';

  @override
  String get reminderCookedHint => 'تذكير بتسجيل اللي طبخته';

  @override
  String get reminderProgressLabel => 'التقدم الأسبوعي';

  @override
  String get reminderProgressHint => 'يوم الجمعة، لمشتركي ملوخية+ بس';

  @override
  String get reminderPermissionDenied =>
      'إشعارات ملوخية مقفولة. بتتفتح من إعدادات الموبايل.';

  @override
  String get reminderOpenSettings => 'افتح الإعدادات';

  @override
  String get reminderSendTest => 'جرّب شكل التذكير';

  @override
  String get reminderTestTitle => 'كده بيبقى شكل التذكير';

  @override
  String get reminderTestBody => 'ممكن تشغّل أو توقّف كل تذكير من الإعدادات.';

  @override
  String get subscriptionRenewalNoticeApple =>
      'الاشتراك بيتجدد تلقائيًا لحد ما تلغيه. الغيه قبل نهاية المدة بـ24 ساعة على الأقل من إعدادات حساب Apple. الدفع بيتخصم من حساب Apple.';

  @override
  String get subscriptionRenewalNoticeGoogle =>
      'الاشتراك بيتجدد تلقائيًا لحد ما تلغيه. الغيه قبل نهاية المدة بـ24 ساعة على الأقل من الاشتراكات في Google Play. الدفع بيتخصم من حساب Google Play.';

  @override
  String get assistantButtonLabel => 'اسأل ملوخية';

  @override
  String get assistantTitle => 'اسأل ملوخية';

  @override
  String get assistantHint => 'اسأل عن أي حاجة في التطبيق…';

  @override
  String get assistantSend => 'ابعت';

  @override
  String get assistantClose => 'اقفل';

  @override
  String get assistantCooking1 => 'بسوّي الأكل على نار هادية…';

  @override
  String get assistantCooking2 => 'بقلّب في الحلة…';

  @override
  String get assistantCooking3 => 'بظبّط التتبيلة…';

  @override
  String get assistantCooking4 => 'بقطّع البصل…';

  @override
  String get assistantCooking5 => 'بسيبها تستوي على نار هادية…';

  @override
  String get assistantWelcome =>
      'أهلاً! محتاج تلاقي حاجة في ملوخية أو تعرف تستخدمها إزاي؟ اسألني وأنا أساعدك.';

  @override
  String get assistantWelcomePlus =>
      'وتقدر كمان تسألني عن خطتك ووجباتك والسعرات.';

  @override
  String get assistantNotice =>
      'الردود من خدمة ذكاء اصطناعي. خليك في أسئلة التطبيق، ومتكتبش أي معلومات خاصة.';

  @override
  String assistantRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضلك $count رسالة النهارده',
      few: 'فاضلك $count رسائل النهارده',
      two: 'فاضلك رسالتين النهارده',
      one: 'فاضلك رسالة واحدة النهارده',
      zero: 'خلصت رسائل النهارده',
    );
    return '$_temp0';
  }

  @override
  String get assistantLimitReached => 'خلصت رسائل النهارده. ارجع بكرة.';

  @override
  String get assistantPlusRequiredTitle => 'خلصت أسئلتك المجانية';

  @override
  String get assistantPlusRequiredBody =>
      'اشترك في ملوخية+ عشان تكمّل المحادثة. المشتركين يسألوا المساعد في أي حاجة كل يوم.';

  @override
  String assistantFreeLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاضلك $count سؤال مجاني',
      few: 'فاضلك $count أسئلة مجانية',
      two: 'فاضلك سؤالين مجانيين',
      one: 'فاضلك سؤال مجاني واحد',
      zero: 'خلصت أسئلتك المجانية',
    );
    return '$_temp0';
  }

  @override
  String get assistantSeePlus => 'شوف ملوخية+';

  @override
  String get assistantUnavailable => 'مش قادر أرد دلوقتي. جرّب تاني بعد شوية.';

  @override
  String get assistantOffline =>
      'مفيش اتصال بالنت. اتأكد من اتصالك وجرّب تاني.';

  @override
  String get assistantBadRequest => 'معرفتش أقرأ السؤال. ممكن تبعته أقصر شوية؟';

  @override
  String get cuisineEgyptian => 'مصري';

  @override
  String get cuisineItalian => 'إيطالي';

  @override
  String get cuisineMexican => 'مكسيكي';

  @override
  String get cuisineAsian => 'آسيوي';

  @override
  String get cuisineLebanese => 'لبناني';

  @override
  String get kitchenAllOption => 'كل المطابخ';

  @override
  String get kitchenPickerLabel => 'المطبخ';

  @override
  String get kitchenNoDishes => 'مفيش أكلات للمطبخ ده لسه.';

  @override
  String get internationalKitchensTitle => 'أكلات من مطابخ تانية';

  @override
  String get internationalKitchensSubtitle =>
      'جرّب أكلات إيطالية ومكسيكية وآسيوية ولبنانية بمكونات تقدر تلاقيها في مصر.';

  @override
  String get internationalKitchensCta => 'شوف الأكلات';

  @override
  String get kitchenToolsHeading => 'دوّر في المطبخ ده';

  @override
  String get kitchenCupboardCta => 'أطبخ إيه؟';

  @override
  String get kitchenBudgetCta => 'دوّر بالميزانية';

  @override
  String get kitchenDishesHeading => 'كل الأكلات';

  @override
  String get planKitchensTitle => 'مطابخ تانية في خطة الأسبوع';

  @override
  String get planKitchensSubtitle =>
      'الأكل المصري أساسي في خطتك. اختار مطابخ تانية عشان تدخل معاها، بحوالي تلت أكلات الأسبوع.';

  @override
  String get planKitchensRegeneratePrompt =>
      'خطة الأسبوع اتعملت قبل التغيير ده. تعملها من جديد بالمطابخ الجديدة؟';

  @override
  String get planKitchensRegenerateCta => 'اعملها من جديد';

  @override
  String get planKitchensKeepCta => 'سيب الأسبوع زي ما هو';

  @override
  String get addSheetKitchenLabel => 'المطبخ';

  @override
  String get eatenTodayTitle => 'اللي أكلته النهارده';

  @override
  String eatenTodayOfTarget(String eaten, String target) {
    return '$eaten من $target';
  }

  @override
  String get eatenTodayNothing => 'لسه ماسجلتش حاجة النهارده.';

  @override
  String get eatenTodayPartial =>
      'في أكلات لسه مفيهاش بيانات سعرات، فالمجموع ده ناقص.';

  @override
  String get logMealCta => 'سجّل اللي أكلته';

  @override
  String get logMealTitle => 'سجّل وجبة';

  @override
  String get logMealSearchHint => 'دوّر على أكلة…';

  @override
  String get logMealPortionHeading => 'أكلت كام؟';

  @override
  String get logPortionHalf => 'نص حصة';

  @override
  String get logPortionOne => 'حصة واحدة';

  @override
  String get logPortionOneAndHalf => 'حصة ونص';

  @override
  String get logPortionTwo => 'حصتين';

  @override
  String get logMealCaloriesLabel => 'السعرات حسب وصفة التطبيق بالكمية دي';

  @override
  String logMealServingWeight(String weight) {
    return 'الحصة الواحدة حوالي $weight';
  }

  @override
  String get logMealNoCalorieData => 'الأكلة دي لسه مفيهاش بيانات سعرات.';

  @override
  String get logMealConfirm => 'سجّلها';

  @override
  String get logMealLogged => 'اتسجلت.';

  @override
  String get logMealPickDishFirst => 'اختار أكلة الأول.';

  @override
  String get logMealCameraCta => 'صوّر الطبق';

  @override
  String get logMealRecognizing => 'بنبص على طبقك…';

  @override
  String get logMealLooksLike => 'شكلها واحدة من دول';

  @override
  String get logMealRecognizeFailed =>
      'معرفناش نحدد الأكلة دي. دوّر عليها بالاسم.';

  @override
  String get brandPricesTitle => 'قارن ماركات المكونات';

  @override
  String get brandPricesArea => 'قوائم أسعار تم رصدها للقاهرة والجيزة';

  @override
  String get brandPricesScope =>
      'قارن نفس نوع المنتج بسعر العبوة وسعر الوحدة. الأسعار استرشادية وممكن تتغير. مفيش ترتيب مدفوع أو روابط عمولة.';

  @override
  String get brandPricesMissing => 'لسه مفيش أسعار ماركات اتراجعت للمكوّن ده';

  @override
  String get brandPricesCompare => 'قارن أسعار الماركات';

  @override
  String get brandPricesLoadError => 'معرفناش نعرض الأسعار دلوقتي.';

  @override
  String get brandPricesRetry => 'جرّب تاني';

  @override
  String get brandPricesProductType => 'قارن نفس نوع المنتج';

  @override
  String get brandPricesOutdated =>
      'الأسعار دي محتاجة مراجعة جديدة. الترتيب والاقتراحات مخفية لحد ما تتوفر أسعار حديثة.';

  @override
  String get brandPricesPickReason =>
      'اختيارنا حسب السعر هو الأقل في سعر الوحدة لنفس نوع المنتج. الأسعار المتساوية بتاخد نفس العلامة. السعر مش تقييم للجودة.';

  @override
  String get brandPricesSingleBrand => 'عندنا اختيار واحد بس بسعر للنوع ده.';

  @override
  String get brandPricesLowest => 'أقل سعر وحدة مرصود';

  @override
  String get brandPricesHighest => 'أعلى سعر وحدة مرصود';

  @override
  String get brandPricesPick => 'اختيارنا حسب السعر';

  @override
  String get brandPricesRecheck => 'محتاج مراجعة جديدة';

  @override
  String get brandPricesOffer => 'عرض وقت المراجعة';

  @override
  String get brandPricesKg => 'كجم';

  @override
  String get brandPricesLitre => 'لتر';

  @override
  String get brandPricesPiece => 'قطعة';

  @override
  String brandPricesPack(String quantity, String unit, String price) {
    return 'الكمية: $quantity $unit · $price';
  }

  @override
  String brandPricesPerUnit(String price, String unit) {
    return '$price / $unit';
  }

  @override
  String brandPricesChecked(String date) {
    return 'تمت المراجعة: $date';
  }

  @override
  String brandPricesSource(String seller) {
    return 'المصدر: $seller';
  }

  @override
  String get brandPricesOpen => 'شوف المتاجر';

  @override
  String get brandPricesClose => 'إغلاق';

  @override
  String get brandPricesLinkError => 'معرفناش نفتح اللينك. جرّب تاني.';

  @override
  String get brandPricesSafety =>
      'قبل ما تشتري، راجع السعر النهائي والبائع والكمية وتاريخ الصلاحية وبيان مسببات الحساسية. وجود الماركة هنا مش ضمان إنها مناسبة لاحتياجاتك الغذائية.';

  @override
  String get brandPricesStoreNote =>
      'المتاجر دي عارضة نفس الماركة والكمية اللي مكتوب سعرها هنا. اتأكد من السعر النهائي والتوفر قبل ما تشتري.';

  @override
  String get brandPricesUnbranded => 'من غير ماركة';

  @override
  String get brandPricesEstimated => 'سعر تقديري للمكون';

  @override
  String get brandPricesEstimateNote =>
      'ده تقدير لسعر المكون، مش عرض مؤكد لماركة. روابط المتاجر هتظهر لما تتوفر قوائم مطابقة.';

  @override
  String brandPricesEstimateUnit(String price) {
    return '$price / ١٠٠ جم';
  }

  @override
  String get authForgotPassword => 'نسيت كلمة السر؟';

  @override
  String get authResetInstructions =>
      'اكتب إيميلك وهنبعت لك لينك تختار منه كلمة سر جديدة.';

  @override
  String get authResetSend => 'ابعت اللينك';

  @override
  String get authResetSending => 'بنبعت اللينك…';

  @override
  String get authResetSentTitle => 'بص على إيميلك';

  @override
  String get authResetSentMessage =>
      'لو الإيميل ده ينفع نغيّر له كلمة السر، هيوصلك لينك قريب. بص في رسائل السبام كمان. ولو بتدخل بحساب Google أو Apple، تقدر تستخدم نفس الزرار عشان تدخل.';

  @override
  String get authResetRateLimited =>
      'طلبات كتير في وقت قصير. استنى شوية وحاول تاني.';

  @override
  String get authResetNetworkError => 'اتأكد إن النت شغال وجرّب تاني.';

  @override
  String get authResetFailed => 'معرفناش نبعت اللينك. جرّب تاني.';

  @override
  String get authResetCancel => 'إلغاء';

  @override
  String get authResetDone => 'ارجع وسجّل دخول';

  @override
  String get brandPricesVariantsNote =>
      'دي أسعار الكميات المعروضة. الخلطات أو التجهيز أو الوزن بعد التصفية مختلف أو مش مؤكد، فمش بنرتب الاختيارات دي.';

  @override
  String get brandPricesGram => 'جم';

  @override
  String get brandPricesMillilitre => 'مل';

  @override
  String brandPricesQuantity(String quantity, String unit) {
    return 'الكمية: $quantity $unit';
  }

  @override
  String brandPricesUnitRate(String price, String unit) {
    return '$price لكل $unit';
  }

  @override
  String get priceRefresh => 'تحديث الأسعار';

  @override
  String get priceRefreshing => 'بنحدّث الأسعار…';

  @override
  String get priceRefreshUpdated => 'الأسعار اتحدّثت.';

  @override
  String get priceRefreshUnchanged => 'معاك أحدث الأسعار المتاحة عندنا.';

  @override
  String get priceRefreshUnavailable =>
      'لسه مفيش أسعار أحدث. بنعرض لك الأسعار المحفوظة.';

  @override
  String get priceRefreshFailed =>
      'معرفناش نحدّث الأسعار. الأسعار المحفوظة لسه موجودة.';

  @override
  String get increaseServings => 'زوّد عدد الأفراد';

  @override
  String get decreaseServings => 'قلّل عدد الأفراد';

  @override
  String get authInvalidCredentials => 'راجع الإيميل وكلمة السر وجرّب تاني.';

  @override
  String get authEmailInUse =>
      'الإيميل ده مستخدم قبل كده. سجّل دخول أو غيّر كلمة السر.';

  @override
  String get authNetworkError => 'اتأكد إن النت شغال وجرّب تاني.';

  @override
  String get authTooManyAttempts =>
      'المحاولات كتير دلوقتي. استنى شوية وجرّب تاني.';

  @override
  String get authAccountDisabled => 'الحساب ده متوقف. كلّم الدعم عشان يساعدك.';

  @override
  String get authSignInFailed => 'معرفناش ندخّلك دلوقتي. جرّب تاني.';

  @override
  String get dataLoadError =>
      'معرفناش نعرض البيانات دلوقتي. جرّب تاني بعد شوية.';

  @override
  String get subscriptionLoadError =>
      'معرفناش نعرض اختيارات الاشتراك دلوقتي. جرّب تاني بعد شوية.';

  @override
  String get deleteAccountError => 'معرفناش نمسح حسابك دلوقتي. جرّب تاني.';

  @override
  String get purchaseVerifying => 'بنتأكد من عملية الشراء…';

  @override
  String get purchaseVerificationPending =>
      'لسه معرفناش نكمّل التأكد من عملية الشراء. جرّب استعادة المشتريات قبل ما تشتري تاني.';

  @override
  String get restorePurchasesRequested =>
      'طلبنا استعادة المشتريات. أي مشتريات نلاقيها هتظهر بعد ما نتأكد منها.';

  @override
  String get emailVerificationTitle => 'أكد إيميلك';

  @override
  String get emailVerificationBody =>
      'أكد إن الإيميل بتاعك عشان نقدر نراجع مكافأة قائمة الانتظار لحسابك بأمان.';

  @override
  String get emailVerificationSend => 'ابعت لينك التأكيد';

  @override
  String get emailVerificationCheck => 'أكدت إيميلي';

  @override
  String get emailVerificationSent =>
      'بص على إيميلك وفي رسائل السبام، وافتح لينك التأكيد وبعدين ارجع هنا.';

  @override
  String get emailVerificationVerified => 'إيميلك اتأكد.';

  @override
  String get emailVerificationNotYet =>
      'الإيميل لسه ما اتأكدش. افتح اللينك اللي وصلك وبعدين جرّب تاني.';

  @override
  String get emailVerificationFailed =>
      'معرفناش نكمّل الخطوة دي دلوقتي. جرّب تاني بعد شوية.';

  @override
  String get emailVerificationRewardPending =>
      'إيميلك اتأكد، بس لسه معرفناش نراجع المكافأة. جرّب تاني من الإعدادات لما النت يرجع.';

  @override
  String get waitlistRewardCheck => 'راجع مكافأة قائمة الانتظار';

  @override
  String get waitlistRewardUnavailable =>
      'مفيش مكافأة جديدة من قائمة الانتظار للحساب ده.';

  @override
  String get homeExploreMeals => 'اكتشف أكلات';

  @override
  String get homeExploreSubtitle =>
      'أكلات على قد الميزانية، ومطابخ مختلفة، ومفضلاتك';

  @override
  String get homeTodayMealTitle => 'أكلة النهارده';

  @override
  String get homeMealIdeaTitle => 'فكرة لأكلة النهارده';

  @override
  String get homeNoMealIdea =>
      'أفكار الأكل هتظهر هنا أول ما الوصفات تبقى متاحة.';

  @override
  String get homeClearSearch => 'امسح البحث';

  @override
  String homePlannedMeals(int count) {
    return '$count أكلة في الخطة';
  }

  @override
  String get assistantConsentTitle => 'استخدام مساعد ملوخية؟';

  @override
  String get assistantConsentBody =>
      'للإجابة، تُرسَل رسائلك إلى شركة Anthropic، وهي شركة ذكاء اصطناعي، عبر خدمتنا. وإذا كنت من مشتركي ملوخية+ فتُرسَل أيضًا خطة وجباتك وأهدافك اليومية. ولا نرسل اسمك أو بريدك الإلكتروني أو عمرك أو وزنك أو حساسياتك، ولا نحتفظ بمحادثاتك. من فضلك لا تكتب أي معلومات خاصة.';

  @override
  String get assistantConsentAgree => 'موافق ومتابعة';

  @override
  String get assistantConsentDecline => 'ليس الآن';

  @override
  String get assistantWithdraw => 'سحب الإذن';

  @override
  String get assistantReport => 'بلّغ عن الرد ده';

  @override
  String get assistantReportTitle => 'بلّغ عن الرد';

  @override
  String get assistantReportIntro =>
      'قولنا إيه المشكلة. هيوصلنا الرد وسؤالك وملاحظتك، وهنحتفظ بيهم لحد ما نراجعهم.';

  @override
  String get assistantReportOffensive => 'مسيء أو مش مناسب';

  @override
  String get assistantReportWrong => 'غلط أو مش آمن، زي الحساسية أو الصحة';

  @override
  String get assistantReportOther => 'حاجة تانية';

  @override
  String get assistantReportNoteHint => 'ضيف ملاحظة (اختياري)';

  @override
  String get assistantReportSend => 'ابعت البلاغ';

  @override
  String get assistantReportCancel => 'إلغاء';

  @override
  String get assistantReportThanks => 'شكرًا. هنراجعه.';

  @override
  String get assistantReportFailed =>
      'معرفناش نبعت البلاغ. اتأكد من النت وجرّب تاني.';

  @override
  String get authContinueAsGuest => 'كمّل كضيف';

  @override
  String get authGuestNoticeLead => 'بالمتابعة إنت موافق على';

  @override
  String get guestCardTitle => 'إنت داخل كضيف';

  @override
  String get guestCardBody =>
      'اعمل حساب مجاني عشان خطتك تفضل معاك لو بدلت التليفون، وعشان تستخدم ملوخية+ والمساعد.';

  @override
  String get guestCreateAccountCta => 'اعمل حساب مجاني';

  @override
  String get guestAccountRequiredPlus =>
      'اعمل حساب مجاني عشان تشترك أو تستخدم كود.';

  @override
  String get guestAccountRequiredPlusNoCode => 'اعمل حساب مجاني عشان تشترك.';

  @override
  String get guestAccountRequiredAssistant =>
      'اعمل حساب مجاني عشان تستخدم المساعد.';

  @override
  String get guestSignOutWarning =>
      'لو خرجت كضيف خطتك على التليفون هتتمسح. اعمل حساب الأول عشان تحتفظ بيها.';

  @override
  String get authLinkSuccess => 'حسابك جاهز. خطتك اتحفظت فيه.';

  @override
  String get promoCodeAlreadyActive =>
      'عندك أيام مجانية شغالة دلوقتي. تقدر تستخدم كود تاني لما تخلص.';

  @override
  String get promoCodeNotEligible => 'أكواد الدعوة للحسابات الجديدة بس.';

  @override
  String get promoCodeOwnInvite => 'ده كود الدعوة بتاعك. ابعته لصاحبك.';

  @override
  String inviteTitle(int days) {
    return 'ادعو صاحبك، وانتوا الاتنين تاخدوا $days يوم مجانًا';
  }

  @override
  String inviteBody(int days, int max) {
    return 'صاحبك يكتب كودك في خانة الكود في ملوخية+. كل واحد فيكم ياخد $days يوم ملوخية+ مجانًا. لحد $max أصحاب.';
  }

  @override
  String get inviteYourCode => 'كود الدعوة بتاعك';

  @override
  String get inviteShareCta => 'شارك الكود';

  @override
  String get inviteCopyCta => 'انسخ';

  @override
  String get inviteCopied => 'الكود اتنسخ';

  @override
  String get budgetWeekTitle => 'أسبوع على قد ميزانيتي';

  @override
  String get budgetWeekIntro =>
      'اكتب هتصرف كام على العشا الأسبوع ده. هنختار لك وجبة رئيسية لكل يوم تناسبك، بأسعار التطبيق التقديرية.';

  @override
  String get budgetWeekAmountLabel => 'ميزانية الأسبوع (جنيه)';

  @override
  String get budgetWeekBuildCta => 'اعمل لي أسبوعي';

  @override
  String get budgetWeekRamadan => 'أسبوع رمضان';

  @override
  String get budgetWeekRamadanHint => 'فطار وسحور كل يوم';

  @override
  String get budgetWeekShuffle => 'غيّر';

  @override
  String get budgetWeekUse => 'استخدم الأسبوع ده';

  @override
  String budgetWeekTotal(String cost) {
    return 'حوالي $cost للأسبوع';
  }

  @override
  String budgetWeekTooSmall(String cost) {
    return 'المبلغ ده قليل لسبع عشوات. أرخص أسبوع نقدر نعمله حوالي $cost.';
  }

  @override
  String get budgetWeekNote =>
      'كل سعر هو سعر الطبق كله، نفس الرقم اللي بيظهر في المخطط. الأسعار تقديرية.';

  @override
  String get budgetWeekReplaceTitle => 'تستبدل خطتك؟';

  @override
  String get budgetWeekReplaceBody =>
      'الأسبوع ده فيه وجبات بالفعل. استخدام الأسبوع الجديد هيستبدلها.';

  @override
  String get budgetWeekCancel => 'إلغاء';

  @override
  String get budgetWeekReplace => 'استبدل';

  @override
  String get budgetWeekDone => 'أسبوعك جاهز في المخطط.';

  @override
  String get budgetWeekSaveError => 'مقدرناش نحفظ الأسبوع. جرّب تاني.';

  @override
  String get budgetWeekTooltip => 'أسبوع على قد ميزانيتي';

  @override
  String get fillMyWeekTitle => 'أسبوعك لسه فاضي';

  @override
  String get fillMyWeekBody =>
      'أكلة مصري لكل يوم بسعرها، وتقدر تغيّر أي يوم براحتك.';

  @override
  String get fillMyWeekCta => 'خطط لي الأسبوع';

  @override
  String get fillMyWeekBudgetLink => 'أو خطط على قد ميزانيتي';

  @override
  String get fillMyWeekOrTapDay => 'أو دوس على أي يوم تحت وضيف أكلة بنفسك.';

  @override
  String get fillMyWeekDone => 'أسبوعك اتخطط. غيّر أي يوم براحتك.';

  @override
  String get shareWeekTitle => 'أسبوعي من الأكل المصري';

  @override
  String shareWeekTotal(String cost) {
    return 'حوالي $cost للأسبوع';
  }

  @override
  String get shareWeekFooter => 'متخطط بملوخية. الأسعار تقديرية.';

  @override
  String get shareWeekCta => 'شارك أسبوعي';

  @override
  String get shareWeekTooltip => 'شارك أسبوعي';

  @override
  String get shareWeekError => 'مقدرناش نشارك الصورة. جرّب تاني.';

  @override
  String get shareWeekMessage =>
      'أسبوعي من الأكل المصري، متخطط بملوخية. ابدأ مجانًا، على Google Play (أندرويد): https://play.google.com/store/apps/details?id=com.molokheya.app';

  @override
  String inviteCount(int count, int max) {
    return '$count من $max أصحاب انضموا';
  }

  @override
  String inviteShareMessage(String code, int days) {
    return 'جرّب ملوخية، تطبيق تخطيط الوجبات المصري. اكتب كودي $code في خانة الكود في ملوخية+ وانتوا الاتنين تاخدوا $days يوم مجانًا. حمّله من Google Play (أندرويد): https://play.google.com/store/apps/details?id=com.molokheya.app';
  }
}
