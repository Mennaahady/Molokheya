import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/nutrition_profile_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/features/planner/add_meal_sheet.dart';
import 'package:molokheya/l10n/app_localizations.dart';

Meal _meal(String id, String name, MealCategory category, Cuisine cuisine) => Meal(
      id: id,
      nameAr: name,
      nameEn: name,
      category: category,
      cuisine: cuisine,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 2,
      steps: const [],
      ingredients: const [],
    );

final _egyptian = [
  _meal('koshari', 'Koshari', MealCategory.mainDish, Cuisine.egyptian),
  _meal('ful', 'Ful Medames', MealCategory.breakfast, Cuisine.egyptian),
];
final _world = [
  _meal('pomodoro', 'Pasta Pomodoro', MealCategory.mainDish, Cuisine.italian),
  _meal('tacos', 'Beef Tacos', MealCategory.mainDish, Cuisine.mexican),
];

Future<void> _openSheet(WidgetTester tester, {required List<Meal> world}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        mealsProvider.overrideWith((ref) async => _egyptian),
        worldMealsProvider.overrideWith((ref) async => world),
        weeklyPlanProvider.overrideWith((ref) => Stream.value(WeeklyPlan.empty())),
        nutritionProfileProvider.overrideWith((ref) => Stream.value(null)),
        currentUidProvider.overrideWithValue('uid1'),
        isPremiumProvider.overrideWithValue(false),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => showAddMealSheet(context, ref, 'sunday'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// Taps the Main Dish chip and returns the dish names its menu offers.
Future<List<String>> _mainDishMenu(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(ActionChip, 'Main Dish'));
  await tester.pumpAndSettle();
  final names = <String>[
    for (final meal in [..._egyptian, ..._world])
      if (find.text(meal.nameEn).evaluate().isNotEmpty) meal.nameEn,
  ];
  // Close the menu again by tapping outside it.
  await tester.tapAt(const Offset(2, 2));
  await tester.pumpAndSettle();
  return names;
}

void main() {
  testWidgets('with no foreign dishes the sheet is exactly as before: no kitchen dropdown', (tester) async {
    await _openSheet(tester, world: const []);
    expect(find.byType(DropdownButton<Cuisine?>), findsNothing);
    expect(await _mainDishMenu(tester), ['Koshari']);
  });

  testWidgets('with foreign dishes there is a dropdown, and it opens on Egypt', (tester) async {
    await _openSheet(tester, world: _world);
    final dropdown = tester.widget<DropdownButton<Cuisine?>>(find.byType(DropdownButton<Cuisine?>));
    expect(dropdown.value, Cuisine.egyptian);
    expect(dropdown.items, hasLength(5));
    // Egypt is the default, so the chips offer Egyptian dishes only.
    expect(await _mainDishMenu(tester), ['Koshari']);
  });

  testWidgets('choosing Italy offers the Italian dishes and none of the others', (tester) async {
    await _openSheet(tester, world: _world);
    await tester.tap(find.byType(DropdownButton<Cuisine?>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Italian').last);
    await tester.pumpAndSettle();

    expect(await _mainDishMenu(tester), ['Pasta Pomodoro']);
  });
}
