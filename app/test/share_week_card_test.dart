import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/features/planner/share_week_card.dart';
import 'package:molokheya/l10n/app_localizations.dart';

Map<String, Meal> _meals() {
  final raw =
      jsonDecode(File('../seed/seed_data/meals.json').readAsStringSync())
          as List<dynamic>;
  return {
    for (final r in raw)
      (r as Map<String, dynamic>)['id'] as String:
          Meal.fromJson(r['id'] as String, r)
  };
}

Widget _app(Locale locale, Widget child) => MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  final meals = _meals();
  final plan = WeeklyPlan(days: {
    for (final d in weekDayOrder) d: const <String>[],
    'sat': const ['koshari'],
    'sun': const ['ful_medames'],
    'mon': const ['taameya', 'om_ali'],
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets(
        'the week card lays out in its fixed shape without overflow (${locale.languageCode})',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
          _app(locale, WeekShareCard(plan: plan, mealsById: meals)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final size = tester.getSize(find.byType(WeekShareCard));
      expect([size.width, size.height],
          [WeekShareCard.width, WeekShareCard.height]);
      final koshari = meals['koshari']!;
      expect(
          find.textContaining(
              locale.languageCode == 'ar' ? koshari.nameAr : koshari.nameEn),
          findsOneWidget);
    });
  }

  testWidgets('a full seven-day week still fits the card', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final ids = meals.keys.take(14).toList();
    final week = WeeklyPlan(days: {
      for (var i = 0; i < weekDayOrder.length; i++)
        weekDayOrder[i]: [ids[i * 2], ids[i * 2 + 1]],
    });
    await tester.pumpWidget(
        _app(const Locale('ar'), WeekShareCard(plan: week, mealsById: meals)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
