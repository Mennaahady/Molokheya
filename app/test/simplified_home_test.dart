import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/ingredient_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/data/repositories/shopping_list_repository.dart';
import 'package:molokheya/data/repositories/favorites_repository.dart';
import 'package:molokheya/data/repositories/cooked_meal_repository.dart';
import 'package:molokheya/data/repositories/nutrition_profile_repository.dart';
import 'package:molokheya/features/home/home_screen.dart';
import 'package:molokheya/features/home/meal_discovery_screen.dart';
import 'package:molokheya/features/home/budget_meal_finder_card.dart';
import 'package:molokheya/features/home/food_roulette_section.dart';
import 'package:molokheya/features/home/category_browse_buttons.dart';
import 'package:molokheya/features/home/international_kitchens_card.dart';
import 'package:molokheya/core/services/home_recommendation_service.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

Meal meal(String id, String en, String ar) => Meal(
    id: id,
    nameEn: en,
    nameAr: ar,
    category: MealCategory.mainDish,
    prepTimeMin: 10,
    cookTimeMin: 20,
    servingsDefault: 4,
    steps: const [],
    ingredients: const [],
    tags: const IngredientTags());
final meals = [
  meal('koshari', 'Koshari', 'كشري'),
  meal('molokhia_chicken', 'Chicken Molokheya', 'ملوخية بالفراخ')
];

Future<GoRouter> pumpHome(WidgetTester tester,
    {String language = 'en',
    double scale = 1,
    WeeklyPlan? plan,
    String location = '/home',
    List<Meal> worldMeals = const [],
    Stream<NutritionProfile?>? profiles,
    bool settle = true,
    double width = 375}) async {
  SharedPreferences.setMockInitialValues({'locale_code': language});
  await tester.binding.setSurfaceSize(Size(width, 812));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(initialLocation: location, routes: [
    GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/explore', builder: (_, __) => const ExploreMealsScreen()),
    GoRoute(path: '/surprise', builder: (_, __) => const SurpriseMealScreen()),
    for (final path in [
      '/favorites',
      '/history',
      '/budget-meal-finder',
      '/kitchens'
    ])
      GoRoute(
          path: path,
          builder: (_, __) => Scaffold(body: Text('$path destination'))),
    GoRoute(
        path: '/planner',
        builder: (_, __) => const Scaffold(body: Text('Planner destination'))),
    GoRoute(
        path: '/what-can-i-cook',
        builder: (_, __) =>
            const Scaffold(body: Text('Ingredients destination'))),
    GoRoute(
        path: '/meal/:id',
        builder: (_, state) =>
            Scaffold(body: Text('Recipe ${state.pathParameters['id']}'))),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(
      overrides: [
        mealsProvider.overrideWith((ref) async => meals),
        worldMealsProvider.overrideWith((ref) async => worldMeals),
        ingredientsProvider.overrideWith((ref) async => []),
        weeklyPlanProvider
            .overrideWith((ref) => Stream.value(plan ?? WeeklyPlan.empty())),
        shoppingListProvider.overrideWith((ref) => const Stream.empty()),
        nutritionProfileProvider
            .overrideWith((ref) => profiles ?? Stream.value(null)),
        favoritesProvider.overrideWith((ref) => Stream.value(<String>{})),
        cookedMealsProvider.overrideWith((ref) => Stream.value([])),
        isPremiumProvider.overrideWithValue(false),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: Locale(language),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!),
      )));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }
  return router;
}

void main() {
  for (final location in ['/home', '/surprise']) {
    testWidgets('$location waits for resolved dietary preferences',
        (tester) async {
      final profiles = StreamController<NutritionProfile?>();
      addTearDown(profiles.close);
      await pumpHome(tester,
          location: location, profiles: profiles.stream, settle: false);
      expect(find.byKey(const ValueKey('home-today-meal')), findsNothing);
      expect(find.byType(FoodRouletteSection), findsNothing);
      profiles.add(null);
      await tester.pumpAndSettle();
      if (location == '/home') {
        expect(find.byKey(const ValueKey('home-today-meal')), findsOneWidget);
      } else {
        expect(find.text("Tonight's pick"), findsOneWidget);
      }
    });
  }

  testWidgets('Home presents one meal and the compact discovery entry',
      (tester) async {
    await pumpHome(tester);
    expect(find.byKey(const ValueKey('home-today-meal')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-explore')), findsOneWidget);
  });

  testWidgets(
      'search replaces the dashboard and clearing it restores the shortcuts',
      (tester) async {
    await pumpHome(tester);
    await tester.enterText(find.byType(TextField), 'Koshari');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-today-meal')), findsNothing);
    expect(find.byKey(const ValueKey('home-shortcuts')), findsNothing);
    expect(find.byKey(const ValueKey('home-week-summary')), findsNothing);
    expect(
        find
            .text('Koshari', findRichText: false)
            .evaluate()
            .where((e) => e.widget is Text),
        hasLength(1));
    expect(find.text('Chicken Molokheya'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('home-clear-search')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-shortcuts')), findsOneWidget);
  });

  testWidgets(
      'today planned meal is the primary recipe even for a free account',
      (tester) async {
    final today = upcomingDayOrder(DateTime.now()).first;
    await pumpHome(tester,
        plan:
            WeeklyPlan.empty().addMeal(day: today, mealId: 'molokhia_chicken'));
    expect(find.text("Today's meal"), findsOneWidget);
    expect(find.text('Chicken Molokheya'), findsOneWidget);
    await tester.tap(find.text('View full recipe'));
    await tester.pumpAndSettle();
    expect(find.text('Recipe molokhia_chicken'), findsOneWidget);
  });

  testWidgets(
      'Explore keeps budget and category browsing available outside Home',
      (tester) async {
    await pumpHome(tester);
    expect(find.byType(BudgetMealFinderCard), findsNothing);
    expect(find.byType(CategoryBrowseButtons), findsNothing);
    // An empty week now shows the fill-my-week button above Explore, so the
    // row sits below the first screen: scroll the list to it, then tap.
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('home-explore')), 120,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-explore')));
    await tester.pumpAndSettle();
    expect(find.byType(ExploreMealsScreen), findsOneWidget);
    expect(find.byType(BudgetMealFinderCard), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(CategoryBrowseButtons), 180);
    expect(find.byType(CategoryBrowseButtons), findsOneWidget);
  });

  testWidgets('the week row opens the full Planner', (tester) async {
    await pumpHome(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('home-week-summary')));
    await tester.tap(find.byKey(const ValueKey('home-week-summary')));
    await tester.pumpAndSettle();
    expect(find.text('Planner destination'), findsOneWidget);
  });

  for (final destination in [
    '/favorites',
    '/history',
    '/budget-meal-finder',
    '/kitchens'
  ]) {
    testWidgets('Explore preserves the $destination entry point',
        (tester) async {
      await pumpHome(tester,
          location: '/explore', worldMeals: [meal('pasta', 'Pasta', 'مكرونة')]);
      final context = tester.element(find.byType(ExploreMealsScreen));
      final l10n = AppLocalizations.of(context)!;
      final target = switch (destination) {
        '/favorites' => find.text(l10n.favoritesTitle),
        '/history' => find.text(l10n.historyTitle),
        '/kitchens' => find.descendant(
            of: find.byType(InternationalKitchensCard),
            matching: find.byType(FilledButton)),
        _ => find.descendant(
            of: find.byType(BudgetMealFinderCard),
            matching: find.byType(FilledButton)),
      };
      await tester.scrollUntilVisible(target.hitTestable(), 180);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(find.text('$destination destination'), findsOneWidget);
    });
  }

  testWidgets('Surprise shortcut opens the existing roulette reveal',
      (tester) async {
    await pumpHome(tester);
    expect(find.byType(FoodRouletteSection), findsNothing);
    await tester.tap(find.text('Surprise me'));
    await tester.pumpAndSettle();
    expect(find.byType(SurpriseMealScreen), findsOneWidget);
    expect(find.text("Tonight's pick"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notification surprise link still opens a single roulette reveal',
      (tester) async {
    final router =
        await pumpHome(tester, location: '/home?surprise=reminder-123');
    expect(find.byType(SurpriseMealScreen), findsOneWidget);
    expect(find.text("Tonight's pick"), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(SurpriseMealScreen), findsOneWidget);
    expect(find.text("Tonight's pick"), findsNothing);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SurpriseMealScreen), findsNothing);
  });

  for (final language in ['en', 'ar']) {
    testWidgets(
        '$language: narrow Home supports large text and RTL without overflow',
        (tester) async {
      final report = FlutterError.onError;
      FlutterError.onError = (details) {
        debugPrint(details.toString());
        report?.call(details);
      };
      addTearDown(() => FlutterError.onError = report);
      await pumpHome(tester, language: language, scale: 2, width: 320);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('home-explore')), 180,
          scrollable: find.byWidgetPredicate((widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down));
      expect(Directionality.of(tester.element(find.byType(HomeScreen))),
          language == 'ar' ? TextDirection.rtl : TextDirection.ltr);
      expect(tester.takeException(), isNull);
    });
  }
}
