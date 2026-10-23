import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/core/nutrition/dish_recognition.dart';
import 'package:molokheya/data/models/cooked_meal_entry.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/nutrition_profile.dart';
import 'package:molokheya/data/repositories/cooked_meal_repository.dart';
import 'package:molokheya/data/repositories/favorites_repository.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/features/nutrition_hub/eaten_today_card.dart';
import 'package:molokheya/features/nutrition_hub/log_meal_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';

const Size _phone = Size(375, 812);

Meal _meal(
  String id,
  String name, {
  double? calories,
  Cuisine cuisine = Cuisine.egyptian,
  bool complete = true,
}) =>
    Meal(
      id: id,
      nameAr: name,
      nameEn: name,
      category: MealCategory.mainDish,
      cuisine: cuisine,
      prepTimeMin: 10,
      cookTimeMin: 10,
      servingsDefault: 4,
      steps: const [],
      ingredients: const [],
      nutritionDataComplete: complete,
      nutritionPerServing: calories == null
          ? null
          : RecipeNutritionPerServing(
              calories: calories,
              proteinGrams: 20,
              carbsGrams: 50,
              fatGrams: 10,
              satFatGrams: 3,
              fiberGrams: 5,
              sugarGrams: 4,
              sodiumMg: 500,
              servingSizeGrams: 340,
            ),
    );

final _egyptian = [
  _meal('koshari', 'Koshari', calories: 500),
  _meal('ful', 'Ful Medames', calories: 300),
  _meal('mystery', 'Mystery Stew'),
];
final _world = [_meal('pomodoro', 'Pasta Pomodoro', calories: 520, cuisine: Cuisine.italian)];

class _LoggedPortion {
  final String uid;
  final String mealId;
  final double servings;
  _LoggedPortion(this.uid, this.mealId, this.servings);
}

class _FakeRepository implements CookedMealRepository {
  final List<_LoggedPortion> logged = [];

  @override
  Future<CookedMealEntry> logEaten(String uid, String mealId, double servings, {DateTime? at}) async {
    logged.add(_LoggedPortion(uid, mealId, servings));
    return CookedMealEntry(id: '1', mealId: mealId, cookedAt: DateTime.now(), servings: servings);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRecognition implements DishRecognition {
  final Object? result;
  _FakeRecognition(this.result);

  @override
  Future<List<DishMatch>> recognize(Uint8List photo) async {
    final r = result;
    if (r is List<DishMatch>) return r;
    throw r ?? const DishRecognitionUnavailable();
  }
}

Widget _app(
  Widget home, {
  required _FakeRepository repository,
  bool premium = true,
  bool photo = false,
  DishRecognition? recognition,
  List<CookedMealEntry> entries = const [],
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [
      mealsProvider.overrideWith((ref) async => _egyptian),
      worldMealsProvider.overrideWith((ref) async => _world),
      isPremiumProvider.overrideWithValue(premium),
      currentUidProvider.overrideWithValue('uid1'),
      cookedMealRepositoryProvider.overrideWithValue(repository),
      cookedMealsProvider.overrideWith((ref) => Stream.value(entries)),
      favoritesProvider.overrideWith((ref) => Stream.value(const <String>{})),
      dishPhotoEnabledProvider.overrideWithValue(photo),
      dishPhotoSourceProvider.overrideWithValue(() async => Uint8List.fromList([1, 2, 3])),
      if (recognition != null) dishRecognitionProvider.overrideWithValue(recognition),
    ],
    child: MaterialApp.router(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: GoRouter(routes: [GoRoute(path: '/', builder: (context, state) => home)]),
    ),
  );
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pumpAndSettle();
}

void main() {
  group('LogMealScreen', () {
    testWidgets('finds a dish, shows the calories we computed at the chosen portion, and logs it', (tester) async {
      final repo = _FakeRepository();
      await tester.pumpWidget(_app(const LogMealScreen(), repository: repo));
      await tester.pumpAndSettle();

      await _search(tester, 'kosh');
      await tester.tap(find.text('Koshari'));
      await tester.pumpAndSettle();

      // One serving by default.
      expect(find.textContaining('500'), findsWidgets);
      await tester.tap(find.text('1½ servings'));
      await tester.pumpAndSettle();
      expect(find.textContaining('750'), findsWidgets);
      expect(find.textContaining('340'), findsWidgets);

      await tester.tap(find.text('Log it'));
      await tester.pumpAndSettle();

      expect(repo.logged, hasLength(1));
      expect(repo.logged.single.uid, 'uid1');
      expect(repo.logged.single.mealId, 'koshari');
      expect(repo.logged.single.servings, 1.5);
    });

    testWidgets('finds a dish from another kitchen, with its flag', (tester) async {
      final repo = _FakeRepository();
      await tester.pumpWidget(_app(const LogMealScreen(), repository: repo));
      await tester.pumpAndSettle();

      await _search(tester, 'pomodoro');
      expect(find.text('Pasta Pomodoro'), findsOneWidget);
      expect(find.textContaining('🇮🇹'), findsOneWidget);
    });

    testWidgets('a dish with no calorie data says so and cannot be logged', (tester) async {
      final repo = _FakeRepository();
      await tester.pumpWidget(_app(const LogMealScreen(), repository: repo));
      await tester.pumpAndSettle();

      await _search(tester, 'mystery');
      await tester.tap(find.text('Mystery Stew'));
      await tester.pumpAndSettle();

      expect(find.text('This dish has no calorie data yet.'), findsOneWidget);
      final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Log it'));
      expect(button.onPressed, isNull);
      expect(repo.logged, isEmpty);
    });

    testWidgets('a search with no match says so', (tester) async {
      await tester.pumpWidget(_app(const LogMealScreen(), repository: _FakeRepository()));
      await tester.pumpAndSettle();
      await _search(tester, 'zzzz');
      expect(find.text('No meals match your search.'), findsOneWidget);
    });

    testWidgets('a free account sees the upsell and cannot log', (tester) async {
      await tester.pumpWidget(_app(const LogMealScreen(), repository: _FakeRepository(), premium: false));
      await tester.pumpAndSettle();
      // The upsell is shown, and the form behind it is blurred and cannot be touched.
      expect(find.text('Upgrade to Molokheya+'), findsOneWidget);
      expect(find.byType(ImageFiltered), findsOneWidget);
      final blockers = tester.widgetList<IgnorePointer>(
        find.ancestor(of: find.byType(TextField), matching: find.byType(IgnorePointer)),
      );
      expect(blockers.any((w) => w.ignoring), isTrue);
    });

    testWidgets('there is no camera button in a shipped build', (tester) async {
      await tester.pumpWidget(_app(const LogMealScreen(), repository: _FakeRepository()));
      await tester.pumpAndSettle();
      expect(find.text('Photograph the plate'), findsNothing);
    });

    for (final locale in [const Locale('en'), const Locale('ar')]) {
      testWidgets('lays out at 375x812 with a dish chosen (${locale.languageCode})', (tester) async {
        tester.view.physicalSize = _phone;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_app(const LogMealScreen(), repository: _FakeRepository(), locale: locale));
        await tester.pumpAndSettle();
        await _search(tester, 'Koshari');
        await tester.tap(find.widgetWithText(ListTile, 'Koshari'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  });

  group('LogMealScreen with the photo flow on (a fake recognizer)', () {
    testWidgets('offers the dishes the recognizer found, drops any it invented, and never auto-selects', (tester) async {
      final repo = _FakeRepository();
      await tester.pumpWidget(
        _app(
          const LogMealScreen(),
          repository: repo,
          photo: true,
          recognition: _FakeRecognition(const [
            DishMatch(mealId: 'sushi_from_nowhere', confidence: 0.99),
            DishMatch(mealId: 'koshari', confidence: 0.6),
            DishMatch(mealId: 'ful', confidence: 0.3),
          ]),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Photograph the plate'));
      await tester.pumpAndSettle();

      expect(find.text('Looks like one of these'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Koshari'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Ful Medames'), findsOneWidget);
      expect(find.textContaining('sushi'), findsNothing);
      // Nothing is chosen until the person chooses it.
      expect(find.text('Pick a dish to log.'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Koshari'));
      await tester.pumpAndSettle();
      // The button sits below the fold on the default test screen.
      await tester.ensureVisible(find.text('Log it'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log it'));
      await tester.pumpAndSettle();
      expect(repo.logged.single.mealId, 'koshari');
    });

    testWidgets('when it cannot tell, says so and the search still works', (tester) async {
      await tester.pumpWidget(
        _app(
          const LogMealScreen(),
          repository: _FakeRepository(),
          photo: true,
          recognition: _FakeRecognition(const <DishMatch>[]),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Photograph the plate'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't tell what this is. Search for it by name instead."), findsOneWidget);
      await _search(tester, 'ful');
      expect(find.text('Ful Medames'), findsOneWidget);
    });

    testWidgets('an unavailable recognizer (no signal, limit, nothing connected) fails softly', (tester) async {
      await tester.pumpWidget(
        _app(
          const LogMealScreen(),
          repository: _FakeRepository(),
          photo: true,
          recognition: _FakeRecognition(const DishRecognitionUnavailable()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Photograph the plate'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining("Couldn't tell"), findsOneWidget);
    });
  });

  group('EatenTodayCard', () {
    final profile = NutritionProfile(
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

    Widget card(List<CookedMealEntry> entries, {Locale locale = const Locale('en')}) => _app(
          Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: EatenTodayCard(profile: profile))),
          repository: _FakeRepository(),
          entries: entries,
          locale: locale,
        );

    testWidgets('says nothing is logged before anything is', (tester) async {
      await tester.pumpWidget(card(const []));
      await tester.pumpAndSettle();
      expect(find.text('Nothing logged yet today.'), findsOneWidget);
    });

    testWidgets('counts only logged portions, today, against the target', (tester) async {
      final now = DateTime.now();
      await tester.pumpWidget(
        card([
          CookedMealEntry(id: '1', mealId: 'koshari', cookedAt: now, servings: 1),
          CookedMealEntry(id: '2', mealId: 'ful', cookedAt: now, servings: 1.5),
          // Cooked but not logged as eaten: not counted.
          CookedMealEntry(id: '3', mealId: 'koshari', cookedAt: now),
          // Yesterday: not counted.
          CookedMealEntry(id: '4', mealId: 'koshari', cookedAt: now.subtract(const Duration(days: 1)), servings: 2),
        ]),
      );
      await tester.pumpAndSettle();

      // 500 + 300 * 1.5 = 950, of a 2000 target.
      expect(find.textContaining('950'), findsOneWidget);
      expect(find.textContaining('2000'), findsOneWidget);
      expect(find.text('Nothing logged yet today.'), findsNothing);
    });

    testWidgets('says the total is partial when a logged dish has no calorie data', (tester) async {
      final now = DateTime.now();
      await tester.pumpWidget(
        card([
          CookedMealEntry(id: '1', mealId: 'koshari', cookedAt: now, servings: 1),
          CookedMealEntry(id: '2', mealId: 'mystery', cookedAt: now, servings: 1),
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.text('Some dishes have no calorie data yet, so this total is partial.'), findsOneWidget);
    });

    for (final locale in [const Locale('en'), const Locale('ar')]) {
      testWidgets('lays out at 375x812 (${locale.languageCode})', (tester) async {
        tester.view.physicalSize = _phone;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          card([CookedMealEntry(id: '1', mealId: 'koshari', cookedAt: DateTime.now(), servings: 1)], locale: locale),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
