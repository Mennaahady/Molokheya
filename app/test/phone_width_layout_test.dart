import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/services/home_recommendation_service.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/features/home/week_planner_preview.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/meta_line.dart';

// 375x812 — the size these faults were found at, and the width that
// matters: Android is 88% of Egyptian handsets.
const Size _phone = Size(375, 812);

Meal _meal(String id, String nameEn) => Meal(
      id: id,
      nameAr: nameEn,
      nameEn: nameEn,
      category: MealCategory.mainDish,
      prepTimeMin: 20,
      cookTimeMin: 50,
      servingsDefault: 4,
      steps: const [],
      ingredients: const [],
    );

Widget _wrap(Widget child) => MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: child),
      ),
    );

/// Width of the longest single word in [text] at [style]. If a line box is
/// narrower than this, that word cannot help but break mid-word.
double _longestWordWidth(String text, TextStyle style) {
  var widest = 0.0;
  for (final word in text.split(' ')) {
    final painter = TextPainter(text: TextSpan(text: word, style: style), textDirection: TextDirection.ltr)..layout();
    if (painter.width > widest) widest = painter.width;
  }
  return widest;
}

void main() {
  group('WeekPlannerPreview at 375x812', () {
    const upcoming = [
      UpcomingPlannedMeal(day: 'sun', mealId: 'alexandrian'),
      UpcomingPlannedMeal(day: 'mon', mealId: 'molokhia_chicken'),
      UpcomingPlannedMeal(day: 'tue', mealId: 'mahshi'),
    ];
    final mealsById = {
      'alexandrian': _meal('alexandrian', 'Alexandrian Molokheya in Oil'),
      'molokhia_chicken': _meal('molokhia_chicken', 'Molokheya with Chicken'),
      'mahshi': _meal('mahshi', 'Mixed Stuffed Vegetables'),
    };

    testWidgets('lays out with no overflow', (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap(WeekPlannerPreview(
        upcoming: upcoming,
        mealsById: mealsById,
        onMealTap: (_) {},
        onViewPlanner: () {},
      )));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('shows three distinct days', (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap(WeekPlannerPreview(
        upcoming: upcoming,
        mealsById: mealsById,
        onMealTap: (_) {},
        onViewPlanner: () {},
      )));

      expect(find.text('Sunday'), findsOneWidget);
      expect(find.text('Monday'), findsOneWidget);
      expect(find.text('Tuesday'), findsOneWidget);
    });

    testWidgets('gives every dish name room for its longest word, so nothing breaks mid-word',
        (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap(WeekPlannerPreview(
        upcoming: upcoming,
        mealsById: mealsById,
        onMealTap: (_) {},
        onViewPlanner: () {},
      )));

      for (final meal in mealsById.values) {
        final name = meal.nameEn;
        final paragraph = tester.renderObject<RenderParagraph>(find.text(name));

        // The reported bug: the line box was narrower than the word
        // "Alexandrian" (~70 logical px of room), so Flutter split it.
        expect(
          _longestWordWidth(name, paragraph.text.style ?? const TextStyle()),
          lessThanOrEqualTo(paragraph.size.width),
          reason: '"$name" has a word wider than its ${paragraph.size.width}px line box',
        );

        // Deliberately no assertion on line count here: flutter_test
        // swaps in a fixed-width test font much wider than Roboto, so a
        // name that wraps to two lines on a device spills to three in a
        // test. The longest-word check above is safe from that because it
        // measures the word and the line box in that same font.
      }
    });
  });

  group('metaLine', () {
    test('keeps each fact together and separates with a middle dot', () {
      expect(metaLine(['20 min prep', '50 min cook', '64 EGP']),
          '20 min prep · 50 min cook · 64 EGP');
    });

    test('never leaves a bare space inside a fact for Flutter to break on', () {
      final line = metaLine(['20 min prep', '50 min cook', '64 EGP']);
      for (final segment in line.split(' · ')) {
        expect(segment.contains(' '), isFalse, reason: '"$segment" can still break apart');
      }
    });

    test('drops cleanly to two facts when a meal has no cost on file', () {
      expect(metaLine(['20 min prep', '50 min cook']), '20 min prep · 50 min cook');
    });
  });
}
