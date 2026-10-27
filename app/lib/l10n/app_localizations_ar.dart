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
  String get onboardingSubtitle => 'خطط أسبوعك بأشهر الأكلات المصرية.';

  @override
  String get featuredMealsTitle => 'الاختيار صعب؟';

  @override
  String get featuredMealsSubtitle => 'هنختارلك طبق يناسبك.';

  @override
  String get browseByCategoryTitle => 'تصفح حسب القسم';

  @override
  String get searchMealsHint => 'دوّر على أي حاجة…';

  @override
  String get noMealSearchResults => 'مفيش نتائج مطابقة.';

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
    return 'مخطط $meal ليوم $day.';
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
    return 'ناقصك $count مكونات.';
  }

  @override
  String get suggestionFindIngredientsCta => 'دور على المكونات';

  @override
  String suggestionNearRecipeTitle(int count, String meal) {
    return 'ناقصك $count مكونات بس عشان تعمل $meal.';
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
  String get suggestionDiscoveryCta => 'استكشف';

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
      'اختار بعض المكونات عشان تشوف الأكلات اللي تقدر تعملها.';

  @override
  String get surpriseRevealTitle => 'اختيار النهاردة';

  @override
  String get surpriseViewMealCta => 'يلا نطبخها';

  @override
  String get surpriseNoMatchMessage =>
      'لا يوجد طبق هنا يناسب ملفك. جرّب قسمًا آخر.';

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
    return 'بقالك $weeks أسابيع ما عملتهاش';
  }

  @override
  String rouletteReasonRatedHighly(int stars) {
    return 'إديتها $stars نجوم';
  }

  @override
  String get rouletteReasonFavorite => 'من أطباقك المفضلة';

  @override
  String rouletteReasonCheap(String cost) {
    return '$cost للطبق';
  }

  @override
  String rouletteNoMatchForBudget(String amount) {
    return 'مفيش هنا أقل من $amount. جرّب سعر أعلى.';
  }

  @override
  String get whatCanICookReadyBadge => 'جاهزة للطبخ';

  @override
  String whatCanICookMissingBadge(int count) {
    return 'ناقصها $count';
  }

  @override
  String get chooseLanguage => 'اختر لغتك';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get continueButton => 'متابعة';

  @override
  String get searchTooltip => 'ابحث عن مكون';

  @override
  String get authSignInTitle => 'تسجيل الدخول';

  @override
  String get authSignUpTitle => 'إنشاء حساب';

  @override
  String get authEmailLabel => 'البريد الإلكتروني';

  @override
  String get authPasswordLabel => 'كلمة المرور';

  @override
  String get authConfirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get authSignInButton => 'تسجيل الدخول';

  @override
  String get authSignUpButton => 'إنشاء حساب';

  @override
  String get authContinueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get authContinueWithApple => 'المتابعة باستخدام Apple';

  @override
  String get authOrDivider => 'أو';

  @override
  String get authNoAccountPrompt => 'معندكش حساب؟ سجّل دلوقتي';

  @override
  String get authHaveAccountPrompt => 'عندك حساب بالفعل؟ سجّل دخول';

  @override
  String get authPasswordMismatch => 'كلمة المرور مش متطابقة';

  @override
  String get authInvalidEmail => 'اكتب إيميل صحيح من فضلك';

  @override
  String get authPasswordTooShort => 'كلمة المرور لازم تكون 8 أحرف على الأقل';

  @override
  String get authPasswordNeedsLetterAndNumber =>
      'كلمة المرور لازم تحتوي على حرف ورقم';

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
      'لازم الموافقة على الشروط وسياسة الخصوصية قبل إنشاء الحساب';

  @override
  String get settingsDeleteAccount => 'حذف حسابي';

  @override
  String get deleteAccountTitle => 'حذف حسابك؟';

  @override
  String get deleteAccountBody =>
      'ده هيمسح خطتك وقائمة التسوق والمفضلة وسجل الطبخ والملف الغذائي والتقدم، والحساب نفسه كمان. مش هينفع ترجع فيه، ولو عندك اشتراك ملوخية+ شغال فالحذف مش بيلغيه: الغيه من جوجل بلاي أو متجر أبل الأول، وإلا هيفضل الخصم شغال.';

  @override
  String get deleteAccountConfirmHint => 'اكتب DELETE للتأكيد';

  @override
  String get deleteAccountConfirmWord => 'DELETE';

  @override
  String get deleteAccountCta => 'حذف الحساب';

  @override
  String get deleteAccountNeedsRecentLogin =>
      'لأمان حسابك، سجل خروج ثم دخول تاني وحاول مرة أخرى.';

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
  String get legalContactCta => 'تواصل معنا';

  @override
  String get authMarketingOptIn =>
      'ابعتولي إيميلات من وقت للتاني عن وصفات ومميزات جديدة. اختياري، وتقدر توقفها في أي وقت.';

  @override
  String authGenericError(String message) {
    return 'حصل خطأ: $message';
  }

  @override
  String get settingsSignOut => 'تسجيل الخروج';

  @override
  String settingsSignedInAs(String email) {
    return 'مسجل دخول باسم $email';
  }

  @override
  String get emptyMealsMessage =>
      'لسه مفيش وجبات. هتظهر هنا لما نجهز الكتالوج.';

  @override
  String get seeMore => 'عرض المزيد';

  @override
  String get seeLess => 'عرض أقل';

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
    return '$minutes دقيقة تحضير';
  }

  @override
  String cookTimeMinutes(int minutes) {
    return '$minutes دقيقة طهي';
  }

  @override
  String get servingsLabel => 'عدد الأفراد';

  @override
  String get ingredientsHeading => 'المكونات';

  @override
  String get stepsHeading => 'خطوات التحضير';

  @override
  String get viewFullRecipeCta => 'عرض الوصفة كاملة';

  @override
  String get addToPlanButton => 'أضف لخطة الأسبوع';

  @override
  String get chooseDayTitle => 'أضف لأي يوم؟';

  @override
  String get clearDay => 'امسح اليوم ده';

  @override
  String mealAddedToDay(String day) {
    return 'اتضافت ليوم $day';
  }

  @override
  String get planTitle => 'هذا الأسبوع';

  @override
  String get tapToChoose => 'اضغط لاختيار وجبة';

  @override
  String get addMealToDay => 'أضف وجبة';

  @override
  String get chooseCategoryPrompt => 'اختار قسم';

  @override
  String get generateShoppingListButton => 'إنشاء قائمة التسوق';

  @override
  String get selectAllDaysLabel => 'كل الأيام';

  @override
  String get selectAllDaysHint =>
      'امسح علامة اليوم عشان تشيله من قائمة التسوق.';

  @override
  String get emptyPlanMessage =>
      'لسه مفيش وجبات مخططة. دوس على يوم عشان تضيف وجبة.';

  @override
  String get autoManagedPlanBanner =>
      'بيتخطط لك أسبوعيًا تلقائيًا حسب ملف الدايت المصري بتاعك. عدّل ملفك عشان تغيّر الوجبات.';

  @override
  String get premiumNoPlanYetMessage =>
      'أنشئ ملف الدايت المصري بتاعك عشان تحصل على خطة أسبوعية شخصية تلقائيًا.';

  @override
  String get regeneratePlanTooltip => 'إعادة تخطيط هذا الأسبوع';

  @override
  String get noSuitableMealForDayMessage =>
      'مفيش وجبة مناسبة لملفك في اليوم ده.';

  @override
  String get rerollMealTooltip => 'اختار حاجة تانية';

  @override
  String get changeMealCta => 'تغيير';

  @override
  String get noAlternativeMealMessage =>
      'مفيش وجبة تانية مناسبة لملفك هنا دلوقتي.';

  @override
  String get shoppingListTitle => 'قائمة التسوق';

  @override
  String get addItemButton => 'إضافة عنصر';

  @override
  String get addItemDialogTitle => 'إضافة عنصر';

  @override
  String get addItemHint => 'مثال: مناديل ورقية';

  @override
  String get shareListButton => 'مشاركة';

  @override
  String get emptyShoppingListMessage =>
      'قائمة التسوق فاضية. اعملها من خطة الأسبوع.';

  @override
  String get removeItem => 'إزالة';

  @override
  String get shoppingListEstimatedTotalLabel => 'التكلفة التقريبية الإجمالية';

  @override
  String get shoppingListTotalCaption =>
      'للمكونات اللي في القائمة دي، بالكميات المحددة لكل أكلة';

  @override
  String get shoppingListCostIncomplete =>
      'بعض العناصر لسه مالهاش سعر، فالإجمالي ده تقريبي مش نهائي.';

  @override
  String get searchIngredientTitle => 'ابحث عن مكون';

  @override
  String get searchIngredientHint => 'اكتب اسم المكون…';

  @override
  String get usuallyAvailableAt => 'بيتلاقى عادة في';

  @override
  String get noIngredientResults => 'مفيش نتائج.';

  @override
  String get searchStartPrompt =>
      'ابدأ الكتابة عشان تدور على مكون وتعرف تلاقيه فين.';

  @override
  String get openInMaps => 'فتح في الخرائط';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get languageSectionTitle => 'اللغة';

  @override
  String get aboutSectionTitle => 'عن التطبيق';

  @override
  String get aboutBody =>
      'ملوخية بيساعدك تخطط أسبوع كامل من أشهر الأكلات المصرية، ويحوّل خطتك لقائمة تسوق أوتوماتيك، عشان متقفش في المطبخ متسائل هتعمل إيه النهارده أو ناقصك إيه.';

  @override
  String get aboutBodyPremium =>
      'ومع ملوخية+، بنروح لأبعد من كده: قولنا هدفك وهنبني لك خطة تغذية أسبوعية شخصية بسعرات وماكروز وكميات مظبوطة لكل وجبة، وهنحدّثها كل ما احتياجاتك تتغير.';

  @override
  String get aboutBodyPrivacy =>
      'كل وصفة أكل مصري حقيقي بيتعمل في البيت، مفيش أي حاجة مولّدة بالذكاء الاصطناعي. بياناتك وتقدمك يفضلوا خاصين بحسابك بس.';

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
  String get save => 'حفظ';

  @override
  String get delete => 'حذف';

  @override
  String get doneButton => 'تم';

  @override
  String get storeCategorySupermarket => 'سوبر ماركت';

  @override
  String get storeCategorySouk => 'سوق / محل خضار';

  @override
  String get storeCategoryButcher => 'جزار';

  @override
  String get storeCategorySpiceShop => 'محل عطارة وبهارات';

  @override
  String get storeCategoryBakery => 'مخبز';

  @override
  String get storeCategoryFishmonger => 'سمّاك';

  @override
  String get sectionProduce => 'خضروات وفاكهة';

  @override
  String get sectionMeatPoultry => 'لحوم ودواجن';

  @override
  String get sectionFish => 'أسماك';

  @override
  String get sectionDairy => 'ألبان';

  @override
  String get sectionPantry => 'مؤن';

  @override
  String get sectionSpice => 'بهارات';

  @override
  String get sectionLegume => 'بقوليات';

  @override
  String get sectionBreadGrain => 'عيش وحبوب';

  @override
  String get sectionOther => 'أخرى';

  @override
  String get addSheetHiddenNote => 'الأكلات اللي مش مناسبة لملفك مخفية.';

  @override
  String get addSheetFitsDay => 'مناسبة لهدف اليوم';

  @override
  String get addSheetOverDay => 'أكتر من هدف اليوم';

  @override
  String addSheetRemainingCalories(String amount) {
    return 'باقي لك اليوم $amount';
  }

  @override
  String addSheetOverCalories(String amount) {
    return 'زيادة عن هدف اليوم $amount';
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
  String get progressSaveFailed => 'تعذّر حفظ القياس. حاول مرة أخرى.';

  @override
  String progressWaistRangeError(int min, int max) {
    return 'أدخل محيط خصر بين $min و$max سم';
  }

  @override
  String progressBodyFatRangeError(int min, int max) {
    return 'أدخل نسبة دهون بين $min٪ و$max٪';
  }

  @override
  String get nutritionProfileTitle => 'ملفي الغذائي';

  @override
  String get nutritionCreateCta => 'أنشئ ملفي الغذائي';

  @override
  String get nutritionEditCta => 'تعديل الملف';

  @override
  String get viewProgressTooltip => 'عرض التقدم';

  @override
  String get nutritionResetCta => 'إعادة تعيين الملف';

  @override
  String get nutritionDeleteCta => 'حذف الملف الغذائي';

  @override
  String get nutritionDeleteConfirmMessage =>
      'ده هيمسح ملفك الغذائي بس. أكلك المحفوظ وخطة أسبوعك مش هيتأثروا.';

  @override
  String get nutritionSaveCta => 'حفظ الملف';

  @override
  String get nutritionSectionBasicInfo => 'معلومات أساسية';

  @override
  String get nutritionAge => 'العمر';

  @override
  String get nutritionHeightCm => 'الطول (سم)';

  @override
  String get nutritionCurrentWeightKg => 'الوزن الحالي (كجم)';

  @override
  String get nutritionTargetWeightKg => 'الوزن المستهدف (كجم، اختياري)';

  @override
  String get nutritionFieldRequired => 'الحقل ده مطلوب';

  @override
  String nutritionAgeRangeError(int min, int max) {
    return 'اكتب عمر ما بين $min و$max';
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
  String get nutritionSexNote => 'بنستخدمه بس عشان نحسب السعرات';

  @override
  String get nutritionSexMale => 'ذكر';

  @override
  String get nutritionSexFemale => 'أنثى';

  @override
  String get nutritionActivityLevelTitle => 'مستوى النشاط';

  @override
  String get activitySedentary => 'قليل الحركة';

  @override
  String get activitySedentaryDesc => 'حركة قليلة أو معدومة، شغل مكتبي';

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
  String get activityVeryActiveDesc => 'تمرين شاق من 6 لـ7 أيام في الأسبوع';

  @override
  String get activityExtremelyActive => 'نشاط مكثف جدًا';

  @override
  String get activityExtremelyActiveDesc =>
      'تدريب مكثف جدًا أو شغل مجهود بدني، وأحيانًا مرتين في اليوم';

  @override
  String get nutritionGoalTitle => 'هدفك';

  @override
  String get goalMaintain => 'الحفاظ على الوزن';

  @override
  String get goalLoseGradually => 'خسارة وزن تدريجية';

  @override
  String get goalGainGradually => 'زيادة وزن تدريجية';

  @override
  String get goalCustom => 'استخدام أهداف غذائية مخصصة';

  @override
  String get nutritionCalculatedTargetTitle => 'الهدف اليومي التقديري';

  @override
  String get nutritionCalculationExplanationTitle => 'تفصيل السعرات';

  @override
  String get nutritionSeeCalculationSubtitle =>
      'شوف الأرقام اللي بنينا عليها التقدير';

  @override
  String get nutritionAdvancedLimitsTitle => 'حدود إضافية (اختياري)';

  @override
  String get nutritionRestingCalories => 'احتياج السعرات وقت الراحة (تقديري)';

  @override
  String get nutritionActivityAdjustment => 'التقدير بعد تعديل النشاط';

  @override
  String get nutritionGoalAdjustment => 'تعديل الهدف';

  @override
  String get nutritionFinalEstimate => 'الهدف اليومي التقديري للسعرات';

  @override
  String get nutritionBelowSafetyFloorWarning =>
      'الرقم اللي طلع منخفض جدًا، فاقترحنا حد أدنى أأمن بدل منه. يا ريت تستخدم هدف يدوي أو تستشير أخصائي تغذية أو دكتور.';

  @override
  String get nutritionEstimateNotPrescription =>
      'دي تقديرات للمعلومات العامة بس، مش وصفة طبية.';

  @override
  String get nutritionManualModeToggle => 'أحدد أهدافي بنفسي يدويًا';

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
      'اختار أي حاجة لازم تتجنبها. سيبها لو مفيش حاجة تنطبق عليك.';

  @override
  String get nutritionPreferencesTitle => 'التفضيلات الغذائية';

  @override
  String get nutritionPreferencesSubtitle =>
      'اختياري، اختار أي حاجة تشبه طريقتك في الأكل.';

  @override
  String get nutritionReligiousTitle => 'التفضيلات الدينية والمكونات';

  @override
  String get nutritionReligiousSubtitle =>
      'قواعد غذائية اختيارية بيتبعها بعض الناس.';

  @override
  String get nutritionNoneSelected => 'مفيش حاجة متختارة';

  @override
  String nutritionSelectedCount(int count) {
    return 'اتختار $count';
  }

  @override
  String get allergyLactoseIntolerance => 'عدم تحمل اللاكتوز';

  @override
  String get allergyMilkAllergy => 'حساسية الحليب';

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
  String get prefVegan => 'نباتي صرف';

  @override
  String get prefPescatarian => 'نباتي مع أسماك';

  @override
  String get prefNoRedMeat => 'بدون لحوم حمراء';

  @override
  String get prefNoPoultry => 'بدون دواجن';

  @override
  String get prefNoSeafood => 'بدون مأكولات بحرية';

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
  String get religHalalOnly => 'مكونات حلال فقط';

  @override
  String get religNoPork => 'بدون مكونات مشتقة من الخنزير';

  @override
  String get religSyamiFasting => 'صيامي (الصيام القبطي)';

  @override
  String get nutritionExcludedIngredientsTitle => 'مكونات مستبعدة';

  @override
  String get nutritionExcludedIngredientsSubtitle => 'مش هنحطها في خطتك أبدًا.';

  @override
  String get nutritionDislikedIngredientsTitle => 'مكونات لا تفضلها';

  @override
  String get nutritionDislikedIngredientsSubtitle =>
      'برضه هتتشال من خطتك، دي قايمة منفصلة للحاجات اللي مش بتحبها بس.';

  @override
  String get nutritionAddIngredient => 'إضافة مكون';

  @override
  String get nutritionDisclaimerTitle => 'يُرجى الملاحظة';

  @override
  String get nutritionDisclaimerBody =>
      'القيم الغذائية والأهداف اليومية دي تقديرات لأغراض المعلومات العامة بس، ومش نصيحة طبية. اللي عنده حالة صحية أو حساسية غذائية أو حمل أو اضطرابات أكل أو احتياجات غذائية خاصة يا ريت يستشير مختص صحي مؤهل.';

  @override
  String get nutritionUnder18Label => 'عمري أقل من 18 سنة';

  @override
  String get nutritionPregnantLabel => 'أنا حامل أو مرضعة';

  @override
  String get nutritionMedicalDietLabel => 'بتبع نظام غذائي موصوف طبيًا';

  @override
  String get nutritionSafetyRedirectMessage =>
      'بناءً على اللي قولته لنا، ننصحك تستخدم أهداف يدوية وتستشير مختص مؤهل بدل الحساب التلقائي.';

  @override
  String get nutritionNoProfileTitle => 'يلا نجهز خطتك';

  @override
  String get nutritionNoProfileBody =>
      'قولنا هدفك، مستوى نشاطك، وأي احتياجات غذائية عندك، وهنحولها لخطة أسبوعية شخصية بسعرات وماكروز وكميات مظبوطة، جاهزة في دقيقتين.';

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
  String get nutritionDataIncomplete => 'القيم الغذائية لسه قيد المراجعة.';

  @override
  String get nutritionPerServing => 'لكل حصة';

  @override
  String get nutritionForYourServing => 'لحصتك المختارة';

  @override
  String get costLabel => 'التكلفة';

  @override
  String get costSectionTitle => 'التكلفة التقريبية';

  @override
  String get costForYourServing => 'لحصتك المختارة';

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
      'كل وصفة مكتوب عليها تكلفة الحصة التقريبية، ومجانًا في البداية.';

  @override
  String get nutritionBudgetSectionTitle => 'الميزانية (اختياري)';

  @override
  String get nutritionBudgetSubtitle =>
      'حدد سقف مصاريف، وهنحافظ على خطتك في حدوده.';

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
      'ممكن يتحضر في نفس المطبخ أطباق تانية فيها مسببات حساسية مش مذكورة هنا.';

  @override
  String get whyThisFitsYouTitle => 'ليه الوجبة دي تناسبك';

  @override
  String get doesNotFitProfileTitle => 'مش مناسبة لملفك الغذائي';

  @override
  String get reasonFitsCalorieTarget => 'تناسب هدف السعرات بتاعك';

  @override
  String get reasonHighProtein => 'غنية بالبروتين';

  @override
  String get reasonGoodFiber => 'مصدر جيد للألياف';

  @override
  String get reasonWithinFatLimit => 'ضمن حد الدهون اللي اخترته';

  @override
  String get reasonWithinSatFatLimit => 'ضمن حد الدهون المشبعة بتاعك';

  @override
  String get reasonWithinSodiumLimit => 'ضمن حد الصوديوم بتاعك';

  @override
  String get reasonWithinSugarLimit => 'ضمن حد السكر بتاعك';

  @override
  String get reasonNutritionDataIncomplete => 'القيم الغذائية لسه قيد المراجعة';

  @override
  String violatesStrictAllergyReason(String allergy) {
    return 'بيها $allergy';
  }

  @override
  String violatesStrictPreferenceReason(String preference) {
    return 'بيتعارض مع تفضيلك $preference';
  }

  @override
  String violatesExcludedIngredientReason(String ingredient) {
    return 'بيها $ingredient اللي مستبعده';
  }

  @override
  String violatesDislikedIngredientReason(String ingredient) {
    return 'بيها $ingredient اللي مش بتحبه';
  }

  @override
  String get plannerNutritionSummaryTitle => 'القيم الغذائية المخططة';

  @override
  String get plannerTargetBelow => 'أقل من الهدف';

  @override
  String get plannerTargetNear => 'قريب من الهدف';

  @override
  String get plannerTargetAbove => 'أعلى من الهدف';

  @override
  String get substituteIngredientCta => 'استبدال هذا المكون';

  @override
  String get substituteIngredientTitle => 'استبدال المكون';

  @override
  String get substituteUseOriginal => 'استخدام المكون الأصلي';

  @override
  String get substituteMayChangeTasteNote => 'ممكن يغيّر الطعم أو القوام';

  @override
  String get substitutedBadge => 'تم الاستبدال';

  @override
  String get premiumLockedTitle => 'افتحها مع ملوخية+';

  @override
  String get premiumLockedGenericDescription => 'الميزة دي جزء من ملوخية+.';

  @override
  String get premiumUnlockCta => 'الترقية لملوخية+';

  @override
  String get subscriptionScreenTitle => 'ملوخية+';

  @override
  String get subscriptionHeroTitle => 'ملوخية';

  @override
  String get subscriptionHeroTagline =>
      'نظامك الغذائي المصري، مخصص ليك: سعرات وماكروز ووجبات تناسبك بالظبط.';

  @override
  String get subscriptionBenefitsTitle => 'هتاخد إيه';

  @override
  String get benefitNutritionProfile => 'سعرات وماكروز مخصصة ليك';

  @override
  String get benefitSmartRecommendations => 'اقتراحات وجبات ذكية تناسب هدفك';

  @override
  String get benefitAllergyFiltering => 'فلترة الحساسية والقيود الغذائية';

  @override
  String get benefitDashboardTracking => 'لوحة غذائية أسبوعية ومتابعة الماكروز';

  @override
  String get benefitFiltersSubstitutions =>
      'فلاتر غذائية متقدمة واستبدال المكونات';

  @override
  String get benefitFutureFeatures => 'كل الميزات الجديدة اللي هتيجي';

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
  String get purchaseErrorGeneric =>
      'حصل خطأ في إتمام عملية الشراء، حاول تاني.';

  @override
  String get purchaseInProgress => 'بنعالج طلبك...';

  @override
  String get termsOfServiceLabel => 'شروط الاستخدام';

  @override
  String get privacyPolicyLabel => 'سياسة الخصوصية';

  @override
  String get faqTitle => 'أسئلة شائعة';

  @override
  String get faqQ1 => 'أقدر ألغي الاشتراك في أي وقت؟';

  @override
  String get faqA1 =>
      'أيوه، تقدر تلغي في أي وقت من إعدادات الاشتراكات في جهازك. هتفضل مستخدم ملوخية+ لحد ما فترة الفوترة الحالية تخلص.';

  @override
  String get faqQ2 => 'هيحصل إيه لبياناتي لو لغيت الاشتراك؟';

  @override
  String get faqA2 =>
      'مفيش حاجة هتتمسح. ملفك الغذائي وخطتك الأسبوعية وتفضيلاتك المحفوظة هتفضل زي ما هي. الميزات المدفوعة بس هتتوقف لحد ما تشترك تاني.';

  @override
  String get faqQ3 => 'ده استشارة طبية؟';

  @override
  String get faqA3 =>
      'لأ. ملوخية+ بيقدملك تقديرات غذائية عامة للتخطيط اليومي، مش استشارة طبية. شوف التنويه في ملفك الغذائي.';

  @override
  String get faqQ4 => 'إيه طرق الدفع المتاحة؟';

  @override
  String get faqA4 =>
      'أي وسيلة دفع مسجلة بالفعل في حساب جوجل بلاي أو آب ستور بتاعك.';

  @override
  String get comparisonTitle => 'قارن بين الخطط';

  @override
  String get comparisonSubtitle => 'دوس عشان تشوف كل حاجة موجودة في كل خطة';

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
  String get compareIngredientsDb => 'قاعدة بيانات المكونات';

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
  String get compareFutureFeatures => 'كل الميزات الجديدة اللي هتيجي';

  @override
  String get currentPlanFreeTitle => 'ملوخية';

  @override
  String get currentPlanFreeSubtitle => 'خطة مجانية';

  @override
  String get currentPlanPremiumTitle => 'ملوخية';

  @override
  String get upgradeCta => 'ترقية';

  @override
  String get activeSubscriptionLabel => 'اشتراك فعّال';

  @override
  String renewalDateLabel(String date) {
    return 'بيتجدد $date';
  }

  @override
  String get manageSubscriptionCta => 'إدارة الاشتراك';

  @override
  String get subscriptionSectionTitle => 'الاشتراك';

  @override
  String get promoCodeSectionTitle => 'عندك كود خصم؟';

  @override
  String get promoCodeHint => 'اكتب الكود';

  @override
  String get promoCodeRedeemCta => 'استخدام الكود';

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
  String get promoCodeAlreadyRedeemed => 'انت استخدمت الكود ده قبل كده.';

  @override
  String get promoCodeGenericError => 'حصل خطأ في استخدام الكود، حاول تاني.';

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
      'معرفناش نجهز خطتك دلوقتي. بياناتك اتحفظت، حاول تاني.';

  @override
  String get retryCta => 'حاول تاني';

  @override
  String get todaysMealsTitle => 'وجبات النهارده';

  @override
  String get weeklyPlanTitle => 'الخطة الأسبوعية';

  @override
  String get editProfileCta => 'تعديل البيانات';

  @override
  String get portionLabel => 'الكمية';

  @override
  String get noMealsPlannedTodayMessage => 'مفيش وجبات متخططة النهارده لسه.';

  @override
  String get progressTitle => 'التقدم';

  @override
  String get addProgressCta => 'إضافة تقدم';

  @override
  String get progressDateLabel => 'التاريخ';

  @override
  String get dailyTargetsSectionTitle => 'اللي بنستهدفه كل يوم';

  @override
  String get progressWeightLabel => 'الوزن (كجم)';

  @override
  String get progressMoreDetailsTitle => 'تفاصيل إضافية (اختياري)';

  @override
  String get progressWaistLabel => 'محيط الخصر (سم، اختياري)';

  @override
  String get progressBodyFatLabel => 'نسبة الدهون % (اختياري)';

  @override
  String get progressNoteLabel => 'ملاحظة (اختياري)';

  @override
  String get progressSaveCta => 'حفظ التقدم';

  @override
  String get progressEmptyMessage =>
      'لسه معملتش تسجيل للتقدم. سجّل أول قياس عشان تبدأ المتابعة.';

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
      'تم الوصول إلى الوزن المستهدف: لا يُطبَّق أي عجز في السعرات.';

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
  String get progressCelebrationTitle => 'تقدم رائع!';

  @override
  String progressCloserToGoalMessage(String kg) {
    return 'قربت $kg كجم من هدفك.';
  }

  @override
  String get progressSteadyMessage => 'ثابت وبإتزان، بالظبط زي ما إنت عايز.';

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
  String get markCookedCta => 'تحديد كمطبوخ';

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
  String get rateMealPrompt => 'اضغط على نجمة عشان تقيّم الأكلة';

  @override
  String get yourRatingLabel => 'تقييمك';

  @override
  String get skipRatingCta => 'تخطي';

  @override
  String get saveRatingCta => 'حفظ';

  @override
  String get cookAgainCta => 'اطبخها تاني';

  @override
  String get historyTitle => 'السجل';

  @override
  String get historyEmptyMessage =>
      'لسه معملتش أي أكلة. حدد أكلة كمطبوخة عشان تبدأ سجلك.';

  @override
  String ratingStarSemanticLabel(int rating) {
    return '$rating من 5 نجوم';
  }

  @override
  String get addPhotoCta => 'أضف صورة';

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
  String get photoUploadFailedMessage => 'الأكلة اتسجلت. الصورة مرفعتش.';

  @override
  String get photoUnreadableMessage => 'الملف ده مش صورة نقدر نقراها.';

  @override
  String get cookedPhotoSemanticLabel => 'صورة الأكلة اللي طبختها';

  @override
  String get deleteEntryCta => 'امسح السجل';

  @override
  String get deleteEntryTitle => 'تمسح السجل ده؟';

  @override
  String get deleteEntryMessage => 'ده هيشيل الأكلة من سجلك، ومعاها صورتها.';

  @override
  String get entryOptionsSemanticLabel => 'خيارات السجل ده';

  @override
  String get reminderChannelName => 'التذكيرات';

  @override
  String get reminderChannelDescription =>
      'أفكار أكلات وتذكير بتسجيل الأكل والتقدم الأسبوعي';

  @override
  String get reminderIdeaTitle => 'الأكل النهارده إيه؟';

  @override
  String get reminderIdeaBody => 'اختيار أكلة بضغطة واحدة.';

  @override
  String get reminderCookedTitle => 'طبخت إيه النهارده؟';

  @override
  String get reminderCookedBody => 'تسجيلها بياخد ثواني وبيكمّل سجلّ طبخك.';

  @override
  String get reminderProgressTitle => 'وقت تسجيل تقدمك';

  @override
  String get reminderProgressBody => 'المتابعة الأسبوعية بتخلي أهدافك مظبوطة.';

  @override
  String get remindersSectionTitle => 'التذكيرات';

  @override
  String get remindersSectionSubtitle =>
      'تنبيهات خفيفة، ومش بتشتغل غير لما تفعّلها. بتتجدول على موبايلك ومفيش حاجة بتتبعت لأي مكان.';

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
  String get reminderOpenSettings => 'فتح الإعدادات';

  @override
  String get reminderSendTest => 'إرسال تذكير تجريبي';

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
  String get assistantCooking5 => 'سيبه يستوي شوية…';

  @override
  String get assistantWelcome =>
      'أهلاً! اسألني على أي حاجة في التطبيق وأنا أساعدك.';

  @override
  String get assistantWelcomePlus =>
      'وتقدر كمان تسألني عن خطتك ووجباتك والسعرات.';

  @override
  String get assistantNotice =>
      'الردود بتيجي من خدمة ذكاء اصطناعي. من فضلك متكتبش أي معلومات خاصة.';

  @override
  String assistantRemaining(int count) {
    return 'الرسائل المتبقية النهارده: $count';
  }

  @override
  String get assistantLimitReached => 'خلصت رسائل النهارده. ارجع بكرة.';

  @override
  String get assistantPlusRequiredTitle => 'ده في ملوخية+';

  @override
  String get assistantPlusRequiredBody =>
      'الأسئلة عن خطتك ووجباتك والسعرات جزء من ملوخية+.';

  @override
  String get assistantSeePlus => 'شوف ملوخية+';

  @override
  String get assistantUnavailable => 'مش قادر أرد دلوقتي. جرب تاني بعد شوية.';

  @override
  String get assistantOffline => 'مفيش اتصال. اتأكد من النت وجرب تاني.';

  @override
  String get assistantBadRequest => 'معرفتش أقرا ده. جرب سؤال أقصر.';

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
  String get internationalKitchensTitle => 'أكل أجنبي';

  @override
  String get internationalKitchensSubtitle =>
      'أكلات إيطالية ومكسيكية وآسيوية ولبنانية، سهلة ومكوناتها موجودة في أي محل في مصر.';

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
  String get planKitchensTitle => 'الأكل الأجنبي في خطتي الأسبوعية';

  @override
  String get planKitchensSubtitle =>
      'الأكل المصري موجود في خطتك دايمًا. اختار مطبخ عشان أكلاته تدخل كمان، حوالي تلت الأسبوع.';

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
      'مقدرناش نعرف الأكلة دي. دوّر عليها بالاسم.';
}
