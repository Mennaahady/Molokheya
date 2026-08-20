import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/recipe_nutrition_section.dart';

const _nutritionPerServing = RecipeNutritionPerServing(
  calories: 500,
  proteinGrams: 20,
  carbsGrams: 60,
  fatGrams: 15,
  satFatGrams: 5,
  fiberGrams: 5,
  sugarGrams: 5,
  sodiumMg: 400,
  servingSizeGrams: 300,
);

// servingsDefault deliberately != 1 — this is exactly the case that exposed
// the bug: nutritionPerServing is always "per one serving" regardless of
// what the recipe's own default batch size is.
const _meal = Meal(
  id: 'test_meal',
  nameAr: 'test',
  nameEn: 'test',
  category: MealCategory.mainDish,
  prepTimeMin: 10,
  cookTimeMin: 10,
  servingsDefault: 4,
  steps: [],
  ingredients: [],
  nutritionPerServing: _nutritionPerServing,
  nutritionDataComplete: true,
);

Widget _wrap(Widget child) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('at servings == 1, shows exactly the per-serving values (no scaling)', (tester) async {
    await tester.pumpWidget(_wrap(const RecipeNutritionSection(meal: _meal, servings: 1)));

    expect(find.text('500 kcal'), findsOneWidget);
    expect(find.text('20 g'), findsOneWidget); // protein
    expect(find.text('400 mg'), findsOneWidget); // sodium
  });

  testWidgets(
      'at servings == servingsDefault (4), scales by the absolute serving count, not by 1x '
      '(regression guard for the servings/servingsDefault double-division bug)', (tester) async {
    await tester.pumpWidget(_wrap(const RecipeNutritionSection(meal: _meal, servings: 4)));

    // Correct: 500 kcal/serving * 4 servings = 2000 kcal. The buggy formula
    // (servings / servingsDefault = 4/4 = 1) would instead show 500 kcal,
    // silently under-reporting by 4x.
    expect(find.text('2000 kcal'), findsOneWidget);
    expect(find.text('80 g'), findsOneWidget); // protein: 20 * 4
    expect(find.text('1600 mg'), findsOneWidget); // sodium: 400 * 4
  });

  testWidgets('at servings == 2 (half of servingsDefault), still scales by the absolute count', (tester) async {
    await tester.pumpWidget(_wrap(const RecipeNutritionSection(meal: _meal, servings: 2)));

    // Correct: 500 * 2 = 1000. The buggy formula (2/4 = 0.5) would show 250.
    expect(find.text('1000 kcal'), findsOneWidget);
    expect(find.text('40 g'), findsOneWidget); // protein: 20 * 2
  });
}
