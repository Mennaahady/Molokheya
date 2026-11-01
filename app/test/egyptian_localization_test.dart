import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/services/auth_service.dart';
import 'package:molokheya/features/auth/auth_gate_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/l10n/app_localizations_ar.dart';

class _FailingAuth extends Fake implements AuthService {
  _FailingAuth(this.code);
  final String code;
  @override
  Future<void> signInWithEmail(
          {required String email, required String password}) async =>
      throw FirebaseAuthException(
          code: code, message: 'RAW provider detail person@example.test');
}

void main() {
  test('Arabic quantities use singular, dual, few and larger count forms', () {
    final ar = AppLocalizationsAr();
    expect(ar.suggestionNearRecipeTitle(1, 'كشري'), contains('مكوّن واحد'));
    expect(ar.suggestionNearRecipeTitle(2, 'كشري'), contains('مكوّنين'));
    expect(ar.suggestionNearRecipeTitle(3, 'كشري'), contains('3 مكونات'));
    for (final count in [0, 1, 2, 3, 11, 100]) {
      final text = ar.suggestionMissingIngredientsSubtitleMany(count);
      expect(text, isNot(contains('{')));
      expect(ar.assistantRemaining(count), isNot(contains('{')));
    }
    expect(ar.prepTimeMinutes(1), 'دقيقة تجهيز');
    expect(ar.prepTimeMinutes(2), 'دقيقتين تجهيز');
    expect(ar.prepTimeMinutes(5), '5 دقايق تجهيز');
    expect(ar.rouletteReasonNotCookedInAWhile(2), contains('أسبوعين'));
    expect(ar.rouletteReasonRatedHighly(1), contains('نجمة واحدة'));
  });

  for (final language in ['en', 'ar']) {
    for (final code in [
      'invalid-credential',
      'network-request-failed',
      'unknown'
    ]) {
      testWidgets(
          '$language sign-in $code stays localized and hides provider data',
          (tester) async {
        await tester.pumpWidget(ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(_FailingAuth(code))
          ],
          child: MaterialApp(
            locale: Locale(language),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const AuthGateScreen(),
          ),
        ));
        await tester.pumpAndSettle();
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'person@example.test');
        await tester.enterText(fields.at(1), 'Example123!');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        final l10n =
            AppLocalizations.of(tester.element(find.byType(AuthGateScreen)))!;
        final message = switch (code) {
          'invalid-credential' => l10n.authInvalidCredentials,
          'network-request-failed' => l10n.authNetworkError,
          _ => l10n.authSignInFailed,
        };
        expect(find.text(l10n.authGenericError(message)), findsOneWidget);
        expect(find.textContaining('RAW provider'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
