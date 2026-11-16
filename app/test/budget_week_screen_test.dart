import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/features/budget_week/budget_week_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';

List<Meal> _meals() {
  final raw =
      jsonDecode(File('../seed/seed_data/meals.json').readAsStringSync())
          as List<dynamic>;
  return [
    for (final r in raw)
      Meal.fromJson((r as Map<String, dynamic>)['id'] as String, r)
  ];
}

Widget _app(Locale locale) => ProviderScope(
      overrides: [
        mealsProvider.overrideWith((ref) async => _meals()),
        weeklyPlanProvider
            .overrideWith((ref) => Stream.value(WeeklyPlan.empty())),
        currentUidProvider.overrideWithValue('uid1'),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const BudgetWeekScreen(),
      ),
    );

void main() {
  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets(
        'typing a budget builds a week with a total, in ${locale.languageCode}',
        (tester) async {
      tester.view.physicalSize = const Size(375, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(locale));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '3000');
      await tester.tap(find.byType(FilledButton).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(Card), findsNWidgets(7));
      expect(find.byIcon(Icons.shuffle), findsOneWidget);
    });
  }

  testWidgets('a budget that is too small says what the cheapest week costs',
      (tester) async {
    tester.view.physicalSize = const Size(375, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const Locale('en')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '20');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('too small for seven dinners'), findsOneWidget);
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('the Ramadan switch builds two meals a day', (tester) async {
    tester.view.physicalSize = const Size(375, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '4000');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(Card), findsNWidgets(14));
  });
}
