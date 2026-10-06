import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/meal_randomizer.dart';
import 'package:molokheya/data/models/cooked_meal_entry.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/repositories/cooked_meal_repository.dart';
import 'package:molokheya/data/repositories/favorites_repository.dart';
import 'package:molokheya/features/home/food_roulette_section.dart';
import 'package:molokheya/l10n/app_localizations.dart';

Meal _meal(String id, String nameEn, MealCategory category, {double? egp}) => Meal(
      id: id,
      nameAr: nameEn,
      nameEn: nameEn,
      category: category,
      prepTimeMin: 15,
      cookTimeMin: 30,
      servingsDefault: 4,
      steps: const [],
      ingredients: const [],
      tags: const IngredientTags(),
      costPerServing: egp == null ? null : RecipeCostPerServing(egp: egp),
    );

final _meals = [
  _meal('koshari', 'Koshari', MealCategory.mainDish, egp: 21),
  _meal('om_ali', 'Om Ali', MealCategory.dessert, egp: 18),
];

Future<void> _pumpSection(
  WidgetTester tester, {
  List<CookedMealEntry> cooked = const [],
  Set<String> favorites = const {},
  List<Meal>? meals,
}) async {
  // A phone, because that is what 88% of this market holds.
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      cookedMealsProvider.overrideWith((ref) => Stream.value(cooked)),
      favoritesProvider.overrideWith((ref) => Stream.value(favorites)),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: SingleChildScrollView(
          child: FoodRouletteSection(
            allMeals: meals ?? _meals,
            onMealTap: (_) {},
            randomizer: MealRandomizer.seeded(4),
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _spin(WidgetTester tester) async {
  await tester.tap(find.text('Surprise me'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('one action, not a row of dice discs', (tester) async {
    await _pumpSection(tester);

    expect(find.text('Surprise me'), findsOneWidget);
    // The category is a secondary control now, and "Anything" is the
    // default so the user is never made to choose a category first.
    expect(find.text('Anything'), findsOneWidget);
    expect(find.text('Any price'), findsOneWidget);
  });

  testWidgets('the reveal reads the cooked log, not an empty default', (tester) async {
    // The regression this pins: the history providers used to be read at
    // the moment of the spin rather than watched, so a StreamProvider that
    // nothing had subscribed to came back AsyncLoading. Every first spin
    // therefore behaved as though the user had never cooked anything, and
    // the reveal said so.
    await _pumpSection(tester, cooked: [
      CookedMealEntry(
        id: 'e1',
        mealId: 'koshari',
        cookedAt: DateTime.now().subtract(const Duration(days: 35)),
      ),
      CookedMealEntry(
        id: 'e2',
        mealId: 'om_ali',
        cookedAt: DateTime.now().subtract(const Duration(days: 36)),
      ),
    ]);

    await _spin(tester);

    expect(find.textContaining('5 weeks'), findsOneWidget);
    expect(find.text("You haven't made this one yet"), findsNothing);
  });

  testWidgets('a dish with no history is offered as one never made', (tester) async {
    await _pumpSection(tester);

    await _spin(tester);

    expect(find.text("You haven't made this one yet"), findsOneWidget);
  });

  testWidgets('the reveal offers the dish and a way to re-roll', (tester) async {
    await _pumpSection(tester);

    await _spin(tester);

    expect(find.text("Let's cook it"), findsOneWidget);
    expect(find.text('Spin again'), findsOneWidget);
    // The name is shown once, as the hero. It used to be repeated by a
    // meal card underneath, which at this width is a line of height spent
    // saying nothing new.
    expect(find.textContaining('EGP'), findsOneWidget);
  });

  testWidgets('spinning again replaces the pick without closing the sheet', (tester) async {
    await _pumpSection(tester);
    await _spin(tester);

    await tester.tap(find.text('Spin again'));
    await tester.pumpAndSettle();

    expect(find.text("Let's cook it"), findsOneWidget);
  });

  testWidgets('a budget cap that nothing satisfies says so instead of spinning', (tester) async {
    await _pumpSection(tester, meals: [_meal('pricey', 'Pricey Dish', MealCategory.mainDish, egp: 90)]);

    await tester.tap(find.text('Any price'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Under 15 EGP a serving').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Surprise me'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing here under'), findsOneWidget);
    // No sheet: a cap is a promise, so an over-cap dish is not offered.
    expect(find.text("Let's cook it"), findsNothing);
  });

  // PopupMenuButton drops a null selection on the floor as a cancel, so
  // with null standing for "any price" the cap could be set but never
  // cleared (tester, 2026-09-23).
  testWidgets('a price cap can be cleared again from the menu', (tester) async {
    await _pumpSection(tester);

    await tester.tap(find.text('Any price'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Under 15 EGP a serving').last);
    await tester.pumpAndSettle();
    expect(find.text('Any price'), findsNothing);

    await tester.tap(find.text('Under 15 EGP a serving'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Any price').last);
    await tester.pumpAndSettle();
    expect(find.text('Any price'), findsOneWidget);
  });

  testWidgets('lays out at 375 without overflowing', (tester) async {
    // Asserted as "no overflow was reported", not as a line count:
    // flutter_test substitutes a font much wider than the real face, so
    // any assertion about how text wraps would be measuring the test
    // font rather than a phone.
    await _pumpSection(tester);
    expect(tester.takeException(), isNull);

    await _spin(tester);
    expect(tester.takeException(), isNull);
  });
}
