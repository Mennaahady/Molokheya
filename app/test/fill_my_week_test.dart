import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/analytics/analytics.dart';
import 'package:molokheya/core/budget/budget_week_builder.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/models/weekly_plan.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/features/planner/fill_week.dart';
import 'package:molokheya/l10n/app_localizations.dart';

List<Meal> _meals() {
  final raw = jsonDecode(File('../seed/seed_data/meals.json').readAsStringSync())
      as List<dynamic>;
  return [
    for (final r in raw) Meal.fromJson((r as Map<String, dynamic>)['id'] as String, r)
  ];
}

class _Plans extends Fake implements PlanRepository {
  final saved = <WeeklyPlan>[];
  @override
  Future<void> save(String uid, WeeklyPlan plan) async => saved.add(plan);
}

class _Sink implements AnalyticsSink {
  final events = <String, Map<String, Object>>{};
  @override
  Future<void> log(String name, Map<String, Object> parameters) async =>
      events[name] = parameters;
}

void main() {
  final meals = _meals();
  final byId = {for (final m in meals) m.id: m};

  group('buildStarterWeek', () {
    test('fills all seven days with different Egyptian main dishes or soups, for many shuffles', () {
      for (var seed = 0; seed < 40; seed++) {
        final week = buildStarterWeek(meals: meals, random: Random(seed));
        expect(week, isNotNull, reason: 'seed $seed');
        final ids = [for (final d in weekDayOrder) ...week!.plan.days[d]!];
        expect(ids.length, 7, reason: 'seed $seed');
        expect(ids.toSet().length, 7, reason: 'no repeats, seed $seed');
        for (final id in ids) {
          expect(byId[id]!.cuisine, Cuisine.egyptian);
          expect(const {MealCategory.mainDish, MealCategory.soupStew}, contains(byId[id]!.category));
        }
      }
    });

    test('is an everyday week: never above seven median-priced dishes', () {
      final costs = [
        for (final m in meals)
          if (m.cuisine == Cuisine.egyptian &&
              const {MealCategory.mainDish, MealCategory.soupStew}.contains(m.category))
            wholeDishCostEgp(m),
      ].whereType<double>().where((c) => c > 0).toList()
        ..sort();
      final ceiling = costs[costs.length ~/ 2] * 7;
      for (var seed = 0; seed < 40; seed++) {
        expect(buildStarterWeek(meals: meals, random: Random(seed))!.totalEgp,
            lessThanOrEqualTo(ceiling));
      }
    });

    test('says null rather than inventing a week when nothing is priced', () {
      expect(buildStarterWeek(meals: const [], random: Random(0)), isNull);
    });
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets('one tap saves a full week and logs week_filled, in ${locale.languageCode}', (tester) async {
      tester.view.physicalSize = const Size(360, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final plans = _Plans();
      final sink = _Sink();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          mealsProvider.overrideWith((ref) async => meals),
          currentUidProvider.overrideWithValue('uid1'),
          planRepositoryProvider.overrideWithValue(plans),
          analyticsSinkProvider.overrideWithValue(sink),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
              body: SingleChildScrollView(child: FillMyWeekCard(source: 'planner'))),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'no overflow at phone width');
      final l10n = AppLocalizations.of(tester.element(find.byType(FillMyWeekCard)))!;
      expect(find.text(l10n.fillMyWeekCta), findsOneWidget);
      expect(find.text(l10n.fillMyWeekOrTapDay), findsOneWidget);

      await tester.tap(find.byKey(const Key('fill-my-week')));
      await tester.pumpAndSettle();

      expect(plans.saved, hasLength(1));
      final ids = [for (final d in weekDayOrder) ...plans.saved.single.days[d]!];
      expect(ids.length, 7);
      expect(sink.events[AnalyticsEvents.weekFilled], {'source': 'planner'});
      expect(find.text(l10n.fillMyWeekDone), findsOneWidget);
    });
  }

  testWidgets('on home it is compact: the button and budget link, no title and no "tap a day"', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [mealsProvider.overrideWith((ref) async => meals)],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: FillMyWeekCard(source: 'home', compact: true)),
      ),
    ));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(FillMyWeekCard)))!;
    expect(find.text(l10n.fillMyWeekOrTapDay), findsNothing);
    expect(find.text(l10n.fillMyWeekTitle), findsNothing);
    expect(find.text(l10n.fillMyWeekCta), findsOneWidget);
    expect(find.text(l10n.fillMyWeekBudgetLink), findsOneWidget);
  });
}
