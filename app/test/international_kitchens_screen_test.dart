import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/repositories/cooked_meal_repository.dart';
import 'package:molokheya/data/repositories/favorites_repository.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/nutrition_profile_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/features/home/international_kitchens_card.dart';
import 'package:molokheya/features/international_kitchens/international_kitchens_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';

// 375x812: the width that matters, since Android is most Egyptian handsets.
const Size _phone = Size(375, 812);

/// The real 40 dishes, so the longest real names and descriptions are what
/// get laid out rather than short stand-ins.
List<Meal> _worldMeals() {
  final raw = jsonDecode(
          File('../seed/world_seed_data/world_meals.json').readAsStringSync())
      as List<dynamic>;
  return [
    for (final r in raw)
      Meal.fromJson((r as Map<String, dynamic>)['id'] as String, r)
  ];
}

Widget _app(Widget home, {Locale locale = const Locale('en')}) => ProviderScope(
      overrides: [
        mealsProvider.overrideWith((ref) async => const <Meal>[]),
        worldMealsProvider.overrideWith((ref) async => _worldMeals()),
        nutritionProfileProvider.overrideWith((ref) => Stream.value(null)),
        cookedMealsProvider.overrideWith((ref) => Stream.value(const [])),
        favoritesProvider.overrideWith((ref) => Stream.value(const <String>{})),
        currentUidProvider.overrideWithValue('uid1'),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

void main() {
  for (final locale in [const Locale('en'), const Locale('ar')]) {
    group('World Kitchens screen at 375x812 (${locale.languageCode})', () {
      testWidgets('opens on Italian and lays out with no overflow',
          (tester) async {
        tester.view.physicalSize = _phone;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
            _app(const InternationalKitchensScreen(), locale: locale));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final dropdown = tester.widget<DropdownButton<Cuisine?>>(
            find.byType(DropdownButton<Cuisine?>));
        expect(dropdown.value, Cuisine.italian);
        expect(find.textContaining('🇮🇹'), findsWidgets);
      });

      testWidgets(
          'every kitchen, and all of them together, lay out with no overflow',
          (tester) async {
        tester.view.physicalSize = _phone;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
            _app(const InternationalKitchensScreen(), locale: locale));
        await tester.pumpAndSettle();

        final choices = <Cuisine?>[
          Cuisine.mexican,
          Cuisine.asian,
          Cuisine.lebanese,
          Cuisine.egyptian,
          null
        ];
        for (final choice in choices) {
          tester
              .widget<DropdownButton<Cuisine?>>(
                  find.byType(DropdownButton<Cuisine?>))
              .onChanged!(choice);
          await tester.pumpAndSettle();
          final shown = tester
              .widget<DropdownButton<Cuisine?>>(
                  find.byType(DropdownButton<Cuisine?>))
              .value;
          expect(shown, choice, reason: 'the dropdown follows the choice');
          expect(tester.takeException(), isNull,
              reason: 'kitchen ${choice?.name ?? 'all'}');
        }
      });
    });
  }

  testWidgets('the Home card lays out at phone width in both languages',
      (tester) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final locale in [const Locale('en'), const Locale('ar')]) {
      await tester.pumpWidget(
        _app(
          Scaffold(
              body: Padding(
                  padding: const EdgeInsets.all(20),
                  child: InternationalKitchensCard(onTap: () {}))),
          locale: locale,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: locale.languageCode);
    }
  });

  testWidgets(
      'a failed first read of the world dishes is asked again, so a kitchen is never stuck empty',
      (tester) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var reads = 0;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        mealsProvider.overrideWith((ref) async => const <Meal>[]),
        // The first read fails soft (empty), the way fetchWorld does before sign-in is ready.
        worldMealsProvider.overrideWith(
            (ref) async => ++reads == 1 ? const <Meal>[] : _worldMeals()),
        nutritionProfileProvider.overrideWith((ref) => Stream.value(null)),
        cookedMealsProvider.overrideWith((ref) => Stream.value(const [])),
        favoritesProvider.overrideWith((ref) => Stream.value(const <String>{})),
        currentUidProvider.overrideWithValue('uid1'),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: InternationalKitchensScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(find.text('No dishes to show for this kitchen yet.'), findsNothing);
  });
}
