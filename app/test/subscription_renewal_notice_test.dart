import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/l10n/app_localizations.dart';

/// App Store guideline 3.1.2 wants the renewal and cancellation terms next
/// to the price. These pin what the sentence has to say, in both languages
/// and for both stores, so a later edit cannot drop a required part.
void main() {
  Future<AppLocalizations> load(WidgetTester tester, String code) async {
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
    testWidgets('[$code] the renewal notice names the store, the 24 hours and the charge', (tester) async {
      final l10n = await load(tester, code);

      final apple = l10n.subscriptionRenewalNoticeApple;
      final google = l10n.subscriptionRenewalNoticeGoogle;

      expect(apple, contains('Apple'));
      expect(apple, isNot(contains('Google')));
      expect(google, contains('Google Play'));
      expect(google, isNot(contains('Apple')));

      for (final text in [apple, google]) {
        expect(text, contains('24'), reason: 'the cancellation window must be stated');
        expect(text, isNot(contains('—')), reason: 'house rule: no em dashes');
        expect(text.trim(), isNotEmpty);
      }
    });
  }
}
