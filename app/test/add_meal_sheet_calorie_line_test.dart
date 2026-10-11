import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/features/planner/add_meal_sheet.dart';
import 'package:molokheya/l10n/app_localizations.dart';

/// Build 15 showed "-99 kcal left for today" on the add-meal sheet once a
/// day was already past its calorie target. Found on the Play closed-test
/// walkthrough, 2026-10-11. The arithmetic is allowed to go negative; the
/// sentence is not.
void main() {
  Future<AppLocalizations> l10nFor(WidgetTester tester, String code) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(MaterialApp(
      locale: Locale(code),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(builder: (context) {
        l10n = AppLocalizations.of(context)!;
        return const SizedBox();
      }),
    ));
    return l10n;
  }

  for (final code in ['en', 'ar']) {
    testWidgets('[$code] a day under target says how much is left', (tester) async {
      final l10n = await l10nFor(tester, code);
      final line = calorieBudgetLine(l10n, 240);
      expect(line, l10n.addSheetRemainingCalories(l10n.kcalAmount('240')));
      expect(line, isNot(contains('-')));
    });

    testWidgets('[$code] a day over target says so, with a positive figure', (tester) async {
      final l10n = await l10nFor(tester, code);
      final line = calorieBudgetLine(l10n, -99);
      expect(line, l10n.addSheetOverCalories(l10n.kcalAmount('99')));
      expect(line, isNot(contains('-')));
      expect(line, isNot(equals(calorieBudgetLine(l10n, 99))),
          reason: 'over and under must not read the same');
    });

    testWidgets('[$code] exactly on target reads as nothing left, not as over', (tester) async {
      final l10n = await l10nFor(tester, code);
      expect(calorieBudgetLine(l10n, 0), l10n.addSheetRemainingCalories(l10n.kcalAmount('0')));
    });

    testWidgets('[$code] rounding happens before the sign is read', (tester) async {
      final l10n = await l10nFor(tester, code);
      // -0.4 rounds to 0, which is "0 left", not "0 over".
      expect(calorieBudgetLine(l10n, -0.4), l10n.addSheetRemainingCalories(l10n.kcalAmount('0')));
      expect(calorieBudgetLine(l10n, -0.6), l10n.addSheetOverCalories(l10n.kcalAmount('1')));
    });
  }
}
