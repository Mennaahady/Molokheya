import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/nutrition/meal_randomizer.dart';
import 'package:molokheya/core/nutrition/personalized_weekly_plan_generator.dart';
import 'package:molokheya/core/nutrition/plan_kitchens.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/cuisine_labels.dart';
import 'package:shared_preferences/shared_preferences.dart';

Meal _meal(String id, MealCategory category, {Cuisine cuisine = Cuisine.egyptian}) => Meal(
      id: id,
      nameAr: id,
      nameEn: id,
      category: category,
      cuisine: cuisine,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 2,
      steps: const [],
      ingredients: const [],
      nutritionPerServing: const RecipeNutritionPerServing(
        calories: 500,
        proteinGrams: 20,
        carbsGrams: 60,
        fatGrams: 15,
        satFatGrams: 5,
        fiberGrams: 5,
        sugarGrams: 5,
        sodiumMg: 400,
        servingSizeGrams: 300,
      ),
    );

NutritionProfile _profile() => NutritionProfile(
      age: 30,
      heightCm: 175,
      currentWeightKg: 75,
      sex: BiologicalSex.male,
      activityLevel: ActivityLevel.moderatelyActive,
      goal: NutritionGoal.maintain,
      targetsAreManual: true,
      targets: const NutritionTargets(
        calories: 2000,
        proteinGrams: 100,
        carbsGrams: 250,
        fatGrams: 65,
        fiberGrams: 30,
      ),
      dietaryPreferences: const DietaryPreferences(
        allergiesAndIntolerances: {},
        dietaryPreferenceKinds: {},
        religiousPreferences: {},
        excludedIngredientIds: [],
        dislikedIngredientIds: [],
      ),
      mealSlotShare: const {},
      lastUpdated: DateTime(2026, 1, 1),
    );

/// Four Egyptian dishes and four Italian ones in every category, so that if
/// the generator ignored kitchens entirely, half of every pick would be
/// foreign. The share the weights are meant to hold it to is a third.
List<Meal> _egyptian() => [
      for (final category in MealCategory.values)
        for (var i = 0; i < 4; i++) _meal('eg_${category.name}_$i', category),
    ];

List<Meal> _italian() => [
      for (final category in MealCategory.values)
        for (var i = 0; i < 4; i++) _meal('it_${category.name}_$i', category, cuisine: Cuisine.italian),
    ];

double _foreignShare(List<WeeklyPlan> plans) {
  var foreign = 0;
  var total = 0;
  for (final plan in plans) {
    for (final id in plan.plannedMealIds) {
      total++;
      if (id.startsWith('it_')) foreign++;
    }
  }
  return foreign / total;
}

void main() {
  group('Meal cuisine', () {
    Map<String, dynamic> json() => {
          'name_ar': 'x',
          'name_en': 'x',
          'category': 'mainDish',
          'prep_time_min': 1,
          'cook_time_min': 1,
          'servings_default': 2,
        };

    test('a record with no cuisine is Egyptian, so the original catalogue needs no migration', () {
      expect(Meal.fromJson('a', json()).cuisine, Cuisine.egyptian);
    });

    test('reads the cuisine and writes it back', () {
      final meal = Meal.fromJson('a', {...json(), 'cuisine': 'lebanese'});
      expect(meal.cuisine, Cuisine.lebanese);
      expect(meal.toJson()['cuisine'], 'lebanese');
    });

    test('an unknown cuisine falls back to Egyptian rather than throwing', () {
      expect(Meal.fromJson('a', {...json(), 'cuisine': 'martian'}).cuisine, Cuisine.egyptian);
    });

    test('a substitution preview keeps the dish in its kitchen', () {
      final meal = _meal('it_main', MealCategory.mainDish, cuisine: Cuisine.italian);
      expect(meal.withIngredients(const []).cuisine, Cuisine.italian);
    });
  });

  group('catalogue providers', () {
    ProviderContainer container({List<Meal>? world, bool worldThrows = false}) => ProviderContainer(
          overrides: [
            mealsProvider.overrideWith((ref) async => _egyptian()),
            if (worldThrows)
              mealRepositoryProvider.overrideWith((ref) => throw StateError('no firebase'))
            else
              worldMealsProvider.overrideWith((ref) async => world ?? _italian()),
          ],
        );

    test('mealsProvider stays the Egyptian catalogue only', () async {
      final c = container();
      addTearDown(c.dispose);
      final meals = await c.read(mealsProvider.future);
      expect(meals.every((m) => m.cuisine == Cuisine.egyptian), isTrue);
    });

    test('allMealsProvider joins both catalogues', () async {
      final c = container();
      addTearDown(c.dispose);
      final all = await c.read(allMealsProvider.future);
      expect(all.length, _egyptian().length + _italian().length);
      expect(all.any((m) => m.cuisine == Cuisine.italian), isTrue);
    });

    test('a meal is found by id whichever kitchen it is from', () async {
      final c = container();
      addTearDown(c.dispose);
      await c.read(allMealsProvider.future);
      expect(c.read(mealByIdProvider('it_mainDish_0'))?.cuisine, Cuisine.italian);
      expect(c.read(mealByIdProvider('eg_mainDish_0'))?.cuisine, Cuisine.egyptian);
      expect(c.read(mealByIdProvider('missing')), isNull);
    });

    test('an unreadable world collection leaves the Egyptian app exactly as it was', () async {
      final c = container(worldThrows: true);
      addTearDown(c.dispose);
      expect(await c.read(worldMealsProvider.future), isEmpty);
      final all = await c.read(allMealsProvider.future);
      expect(all.length, _egyptian().length);
    });

    test('the default pool never contains a foreign dish', () async {
      final c = container();
      addTearDown(c.dispose);
      await c.read(allMealsProvider.future);
      final pool = c.read(mealPoolProvider(null));
      expect(pool, isNotEmpty);
      expect(pool.every((m) => m.cuisine == Cuisine.egyptian), isTrue);
    });

    test('a kitchen pool holds only that kitchen, and all holds everything', () async {
      final c = container();
      addTearDown(c.dispose);
      await c.read(allMealsProvider.future);
      expect(c.read(mealPoolProvider('italian')).every((m) => m.cuisine == Cuisine.italian), isTrue);
      expect(c.read(mealPoolProvider('mexican')), isEmpty);
      expect(c.read(mealPoolProvider('all')).length, _egyptian().length + _italian().length);
    });
  });

  group('buildPlanPool', () {
    test('with no kitchens chosen it changes nothing', () {
      final pool = buildPlanPool(
        egyptian: _egyptian(),
        world: _italian(),
        kitchens: const {},
        ratingWeights: const {'eg_mainDish_0': 1.4},
      );
      expect(pool.meals.every((m) => m.cuisine == Cuisine.egyptian), isTrue);
      expect(pool.weights, {'eg_mainDish_0': 1.4});
    });

    test('only the chosen kitchens are added', () {
      final world = [..._italian(), _meal('mx_main', MealCategory.mainDish, cuisine: Cuisine.mexican)];
      final pool = buildPlanPool(egyptian: _egyptian(), world: world, kitchens: {Cuisine.italian});
      expect(pool.meals.any((m) => m.cuisine == Cuisine.mexican), isFalse);
      expect(pool.meals.where((m) => m.cuisine == Cuisine.italian).length, _italian().length);
    });

    test('egypt cannot be smuggled in as a chosen kitchen', () {
      final pool = buildPlanPool(
        egyptian: _egyptian(),
        world: [_meal('eg_dupe', MealCategory.mainDish)],
        kitchens: {Cuisine.egyptian},
      );
      expect(pool.meals.length, _egyptian().length);
    });

    test('the foreign dishes of each category carry a third of that category by weight', () {
      final pool = buildPlanPool(egyptian: _egyptian(), world: _italian(), kitchens: {Cuisine.italian});
      for (final category in MealCategory.values) {
        double weightOf(bool foreign) => pool.meals
            .where((m) => m.category == category && (m.cuisine != Cuisine.egyptian) == foreign)
            .fold(0.0, (sum, m) => sum + (pool.weights[m.id] ?? 1.0));
        final share = weightOf(true) / (weightOf(true) + weightOf(false));
        expect(share, closeTo(1 / 3, 1e-9), reason: category.name);
      }
    });

    test('a rating still makes a foreign dish more or less likely', () {
      final pool = buildPlanPool(
        egyptian: _egyptian(),
        world: _italian(),
        kitchens: {Cuisine.italian},
        ratingWeights: const {'it_mainDish_0': 0.5},
      );
      expect(pool.weights['it_mainDish_0']! < pool.weights['it_mainDish_1']!, isTrue);
    });
  });

  group('a generated week', () {
    List<WeeklyPlan> weeks(Set<Cuisine> kitchens) {
      final pool = buildPlanPool(egyptian: _egyptian(), world: _italian(), kitchens: kitchens);
      return [
        for (var seed = 0; seed < 60; seed++)
          generatePersonalizedWeeklyPlan(
            meals: pool.meals,
            profile: _profile(),
            randomizer: MealRandomizer.seeded(seed),
            mealRatingWeights: pool.weights,
          ),
      ];
    }

    test('holds no foreign dish unless a kitchen is chosen', () {
      expect(_foreignShare(weeks(const {})), 0);
    });

    test('choosing a kitchen brings its dishes in, as a minority of the week', () {
      final share = _foreignShare(weeks({Cuisine.italian}));
      // Aimed at a third. The generator's variety rules move the exact figure
      // a little, so this asserts the shape: clearly present, never the
      // majority, and well under the half that unweighted picking would give.
      expect(share, greaterThan(0.2));
      expect(share, lessThan(0.45));
    });
  });

  group('PlanKitchensController', () {
    test('restores the saved kitchens and ignores Egypt and unknown names', () async {
      SharedPreferences.setMockInitialValues({
        'plan_kitchens': ['italian', 'egyptian', 'bogus', 'asian'],
      });
      final controller = PlanKitchensController();
      await pumpEventQueue();
      expect(controller.state, {Cuisine.italian, Cuisine.asian});
    });

    test('a choice is remembered', () async {
      SharedPreferences.setMockInitialValues({});
      final controller = PlanKitchensController();
      await controller.setKitchen(Cuisine.mexican, on: true);
      await controller.setKitchen(Cuisine.egyptian, on: true);
      expect(controller.state, {Cuisine.mexican});

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('plan_kitchens'), ['mexican']);

      await controller.setKitchen(Cuisine.mexican, on: false);
      expect(controller.state, isEmpty);
    });
  });

  group('KitchenDropdown', () {
    Future<void> pump(WidgetTester tester, {bool includeAll = false, Locale locale = const Locale('en')}) {
      return tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: KitchenDropdown(value: Cuisine.egyptian, includeAll: includeAll, onChanged: (_) {}),
              ),
            ),
          ),
        ),
      );
    }

    test('flags: Egypt, Italy, Mexico and Lebanon have theirs, Asian gets a globe', () {
      expect(flagForCuisine(Cuisine.egyptian), '🇪🇬');
      expect(flagForCuisine(Cuisine.italian), '🇮🇹');
      expect(flagForCuisine(Cuisine.mexican), '🇲🇽');
      expect(flagForCuisine(Cuisine.lebanese), '🇱🇧');
      expect(flagForCuisine(Cuisine.asian), '🌏');
    });

    test('Egypt is first in the picker order', () {
      expect(kitchenPickerOrder.first, Cuisine.egyptian);
      expect(kitchenPickerOrder.toSet(), Cuisine.values.toSet());
    });

    List<String> labelsOf(WidgetTester tester) => tester
        .widget<DropdownButton<Cuisine?>>(find.byType(DropdownButton<Cuisine?>))
        .items!
        .map((item) => (item.child as Text).data!)
        .toList();

    testWidgets('lists every kitchen with Egypt first, then All kitchens when asked', (tester) async {
      await pump(tester, includeAll: true);
      final labels = labelsOf(tester);
      expect(labels, hasLength(6));
      expect(labels.first, contains('Egyptian'));
      expect(labels.first, contains('🇪🇬'));
      expect(labels[3], contains('🌏'));
      expect(labels.last, contains('All kitchens'));
    });

    testWidgets('has no All option unless asked', (tester) async {
      await pump(tester);
      final labels = labelsOf(tester);
      expect(labels, hasLength(5));
      expect(labels.any((l) => l.contains('All kitchens')), isFalse);
    });

    testWidgets('opens and shows the chosen kitchen', (tester) async {
      await pump(tester);
      await tester.tap(find.byType(DropdownButton<Cuisine?>));
      await tester.pumpAndSettle();
      expect(find.textContaining('Italian'), findsWidgets);
    });

    testWidgets('reads in Arabic', (tester) async {
      await pump(tester, locale: const Locale('ar'));
      expect(find.textContaining('مصري'), findsWidgets);
    });
  });
}
