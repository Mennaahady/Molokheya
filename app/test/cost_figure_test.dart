import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/cost_figure.dart';
import 'package:molokheya/widgets/recipe_cost_section.dart';

// 375x812 — the width that matters, since Android is 88% of Egyptian
// handsets, and the size the stranded-"EGP" wrap was found at.
const Size _phone = Size(375, 812);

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

Meal _meal({double? costPerServingEgp = 16, bool costDataComplete = true}) => Meal(
      id: 'koshari',
      nameAr: 'كشري',
      nameEn: 'Koshari',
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

/// Lays [text] out at [width] and returns the number of distinct lines the
/// substring [part] lands on. 1 means it survived the wrap intact.
int _linesSpannedBy(String text, String part, {required double width}) {
  final start = text.indexOf(part);
  expect(start, isNonNegative, reason: '"$part" is not in "$text"');
  final painter = TextPainter(
    text: TextSpan(text: text, style: const TextStyle(fontSize: 14)),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  return painter
      .getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + part.length),
      )
      .map((box) => box.top.round())
      .toSet()
      .length;
}

void main() {
  group('CostFigure', () {
    testWidgets('binds the amount to its currency so EGP cannot be stranded', (tester) async {
      await tester.pumpWidget(_wrap(const CostFigure(egp: 64)));

      // The mechanism: a non-breaking space, never an ordinary one. This
      // is what stops Flutter breaking "64 EGP" at the last plain space
      // it finds and pushing EGP onto a line of its own.
      expect(find.text('64 EGP'), findsOneWidget);
      expect(find.text('64 EGP'), findsNothing);
    });

    test('the bound amount survives a wrap that splits an unbound one', () {
      // The fault as seen on the live build: a line just wide enough to
      // need two rows broke at the last ordinary space, which was the one
      // inside "64 EGP", leaving EGP alone on row two.
      const line = '20 min prep · 50 min cook · ';
      // The test font advances one fontSize per glyph, so at 14px this
      // width fits the run through "64" but not through "EGP" — placing
      // the break opportunity exactly where the live build put it.
      const width = 450.0;

      expect(_linesSpannedBy('${line}64 EGP', '64 EGP', width: width), 2,
          reason: 'an ordinary space is a break opportunity, so this is the bug');
      expect(_linesSpannedBy('${line}64 EGP', '64 EGP', width: width), 1,
          reason: 'a non-breaking space is not, so the amount moves as one unit');
    });

    testWidgets('rounds to whole pounds, since the figure is an estimate', (tester) async {
      await tester.pumpWidget(_wrap(const CostFigure(egp: 63.7)));

      expect(find.text('64 EGP'), findsOneWidget);
    });

    testWidgets('sets the amount in the green text variant, not the fill green', (tester) async {
      await tester.pumpWidget(_wrap(const CostFigure(egp: 64)));

      final style = tester.widget<Text>(find.text('64 EGP')).style!;
      // #1E8449 scores 4.47 on cream and misses the AA floor for small
      // text, so green *words* use #1C7A43. See AppTheme.greenText.
      expect(style.color, AppTheme.greenText);
      expect(style.color, isNot(AppTheme.primaryGreen));
      expect(style.fontWeight, FontWeight.w700);
    });

    testWidgets('outweighs the grey timings it sits under', (tester) async {
      await tester.pumpWidget(_wrap(
        Builder(
          builder: (context) => Column(
            children: [
              // The grey metadata run the cost used to be buried inside.
              Text('20 min prep · 50 min cook',
                  style: Theme.of(context).textTheme.bodySmall),
              const CostFigure(egp: 64),
            ],
          ),
        ),
      ));

      final costStyle = tester.widget<Text>(find.text('64 EGP')).style!;
      final timingsStyle = tester.widget<Text>(find.text('20 min prep · 50 min cook')).style!;
      expect(costStyle.fontSize, greaterThan(timingsStyle.fontSize!));
    });

    testWidgets('inline layout keeps the amount and its caption on one row', (tester) async {
      await tester.binding.setSurfaceSize(_phone);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap(
        const CostFigure(
          egp: 64,
          layout: CostFigureLayout.inline,
          caption: 'per serving',
        ),
      ));

      final amount = tester.getRect(find.text('64 EGP'));
      final caption = tester.getRect(find.text('per serving'));
      expect(caption.left, greaterThan(amount.right - 1));
      expect(caption.top, lessThan(amount.bottom));
      expect(tester.takeException(), isNull);
    });
  });

  group('RecipeCostSection at 375x812', () {
    testWidgets('presents the cost as a figure with its heading above it', (tester) async {
      await tester.binding.setSurfaceSize(_phone);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap(RecipeCostSection(meal: _meal(), servings: 1)));

      final heading = tester.getRect(find.text('Estimated Cost'));
      final figure = tester.getRect(find.text('16 EGP'));
      // A figure under its heading, not a label-value row sharing a line.
      expect(figure.top, greaterThan(heading.bottom - 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('scales with the servings stepper', (tester) async {
      await tester.pumpWidget(_wrap(RecipeCostSection(meal: _meal(), servings: 3)));

      expect(find.text('48 EGP'), findsOneWidget);
    });

    testWidgets('says so rather than showing a partial sum as the price', (tester) async {
      await tester.pumpWidget(_wrap(
        RecipeCostSection(meal: _meal(costDataComplete: false), servings: 1),
      ));

      expect(find.text('16 EGP'), findsNothing);
      expect(find.text('Cost estimate not yet available for this recipe.'), findsOneWidget);
    });

    testWidgets('handles a recipe with no cost data at all', (tester) async {
      await tester.pumpWidget(_wrap(
        RecipeCostSection(meal: _meal(costPerServingEgp: null), servings: 1),
      ));

      expect(find.text('Cost estimate not yet available for this recipe.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
