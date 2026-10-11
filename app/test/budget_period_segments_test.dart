import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/l10n/app_localizations.dart';

/// The budget "Per" selector is four segments across a phone. In build 15
/// the last one read "Month (4 weeks)", the row ran out of room, and "Week"
/// came out as "Wee / k" on a 1080-wide Pixel. Found on the Play
/// closed-test walkthrough, 2026-10-11.
///
/// The subtitle above the selector already spells the choice out as
/// "500 EGP / Week", so the segment label only has to be the period's
/// name. This pins that: every label in both languages fits one line in a
/// quarter of a phone width, measured with the test font, which is wider
/// than the real one, so a pass here is conservative.
///
/// The selector has showSelectedIcon off: with the check icon the selected
/// segment lost about 26px and Arabic "أسبوع" still wrapped on device even
/// though it passes the quarter-width measure below.
void main() {
  // 375 wide, 20px horizontal padding each side, the card's own 24px, then
  // four segments. Generous rounding down.
  const double segmentWidth = (375 - 40 - 48) / 4;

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

  String label(AppLocalizations l10n, BudgetPeriod p) => switch (p) {
        BudgetPeriod.perMeal => l10n.nutritionBudgetPeriodMeal,
        BudgetPeriod.perDay => l10n.nutritionBudgetPeriodDay,
        BudgetPeriod.perWeek => l10n.nutritionBudgetPeriodWeek,
        BudgetPeriod.perMonth => l10n.nutritionBudgetPeriodMonth,
      };

  for (final code in ['en', 'ar']) {
    testWidgets('[$code] every budget period label fits one line in a quarter of a phone',
        (tester) async {
      final l10n = await l10nFor(tester, code);
      for (final period in BudgetPeriod.values) {
        final text = label(l10n, period);
        expect(text.trim(), isNot(contains(' ')),
            reason: '"$text" has a space, so it can wrap; the segment label is the period name only');
        final painter = TextPainter(
          text: TextSpan(text: text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          textDirection: code == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          maxLines: 1,
        )..layout(maxWidth: segmentWidth);
        expect(painter.didExceedMaxLines, isFalse,
            reason: '"$text" does not fit ${segmentWidth.round()}px on one line');
      }
    });
  }
}
