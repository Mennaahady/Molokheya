import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/cooked_meal_entry.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/repositories/cooked_meal_repository.dart';
import 'package:molokheya/features/planner/premium_meal_card.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/meal_card.dart';

// 375x812 — Android is 88% of Egyptian handsets, and this is the width
// the cost line was seen wrapping at.
const Size _phone = Size(375, 812);

/// A long name on purpose: "Alexandrian Molokheya in Oil" is the real
/// catalogue entry that has broken every layout on this screen so far.
Meal _meal({
  String nameEn = 'Alexandrian Molokheya in Oil',
  double? costPerServingEgp = 16,
  bool costDataComplete = true,
}) =>
    Meal(
      id: 'alexandrian',
      nameAr: 'ملوخية إسكندراني بالزيت',
      nameEn: nameEn,
      category: MealCategory.mainDish,
      prepTimeMin: 20,
      cookTimeMin: 50,
      servingsDefault: 4,
      steps: const [],
      ingredients: const [],
      costPerServing:
          costPerServingEgp == null ? null : RecipeCostPerServing(egp: costPerServingEgp),
      costDataComplete: costDataComplete,
    );

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) => ProviderScope(
      overrides: [
        // The card watches these for its heart and its cooked tick; none
        // of that is under test here, and the real ones want Firestore.
        cookedMealsProvider.overrideWith((ref) => Stream.value(const <CookedMealEntry>[])),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child),
        ),
      ),
    );

void main() {
  group('MealCard at 375x812', () {
    testWidgets('shows the cost as a green figure, out of the grey timings run',
        (tester) async {
      await tester.binding.setSurfaceSize(_phone);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap(MealCard(meal: _meal(), onTap: () {})));
      await tester.pump();

      // The cost is its own widget now, not a third fact concatenated
      // into "20 min prep · 50 min cook · 64 EGP".
      expect(find.textContaining('16 EGP'), findsOneWidget);
      final timings = find.textContaining('prep');
      expect(timings, findsOneWidget);
      expect(tester.widget<Text>(timings).data, isNot(contains('EGP')));

      expect(tester.takeException(), isNull, reason: 'no overflow at phone width');
    });

    testWidgets('sits below the timings rather than beside them', (tester) async {
      await tester.binding.setSurfaceSize(_phone);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap(MealCard(meal: _meal(), onTap: () {})));
      await tester.pump();

      final timings = tester.getRect(find.textContaining('prep'));
      final cost = tester.getRect(find.textContaining('16 EGP'));
      expect(cost.top, greaterThan(timings.top),
          reason: 'its own line, so the meal name keeps the full column width');
    });

    testWidgets('renders without a cost figure when the recipe has no price', (tester) async {
      await tester.binding.setSurfaceSize(_phone);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(MealCard(meal: _meal(costPerServingEgp: null), onTap: () {})),
      );
      await tester.pump();

      expect(find.textContaining('EGP'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('holds up in Arabic, which is the market default', (tester) async {
      await tester.binding.setSurfaceSize(_phone);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(MealCard(meal: _meal(), onTap: () {}), locale: const Locale('ar')),
      );
      await tester.pump();

      // The Arabic unit, not EGP. This assertion used to read '16 EGP',
      // which pinned the bug in place: formatCostEgp hard-coded the Latin
      // unit, and a Latin run after a number inside an RTL paragraph is
      // reordered by bidi, so Arabic rendered the unit ahead of its own
      // number. Asserting the Arabic unit is what keeps it from returning.
      // The space stays non-breaking: CostFigure substitutes one so the
      // amount and its unit can never be split across lines.
      expect(find.textContaining('16 جنيه'), findsOneWidget);
      expect(find.textContaining('EGP'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('PremiumMealCard at 375x812', () {
    testWidgets('shows the whole-dish cost as a figure, with a reroll button present',
        (tester) async {
      await tester.binding.setSurfaceSize(_phone);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap(PremiumMealCard(
        meal: _meal(),
        ingredientsById: const {},
        // The widest configuration: the reroll button takes the most
        // horizontal space of anything that can appear in this row.
        onReroll: () {},
      )));
      await tester.pump();

      // 16 EGP a serving x 4 default servings.
      expect(find.textContaining('64 EGP'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'no overflow at phone width');
    });

    testWidgets('leaves the cost out when its data is incomplete', (tester) async {
      await tester.binding.setSurfaceSize(_phone);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap(PremiumMealCard(
        meal: _meal(costDataComplete: false),
        ingredientsById: const {},
      )));
      await tester.pump();

      // A partial sum is never shown as the price, matching
      // RecipeCostSection and the weekly total.
      expect(find.textContaining('EGP'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
