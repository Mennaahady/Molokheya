import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/services/auth_service.dart';
import 'package:molokheya/data/services/billing_client.dart';
import 'package:molokheya/features/settings/email_verification_card.dart';
import 'package:molokheya/l10n/app_localizations.dart';

class _User extends Fake implements User {
  @override
  String get uid => 'qa-verify';
}

class _Auth extends Fake implements AuthService {
  final user = _User();
  Completer<void>? sending;
  int sent = 0;
  String? language;
  bool verified = false;
  @override
  User? get currentUser => user;
  @override
  Future<void> sendEmailVerification({required String languageCode}) async {
    sent++;
    language = languageCode;
    await sending?.future;
  }

  @override
  Future<bool> reloadEmailVerification() async => verified;
}

class _Billing extends BillingClient {
  int calls = 0;
  bool failed = false;
  String result = 'success';
  @override
  Future<Map<String, dynamic>> call(String action,
      [Map<String, dynamic> values = const {}, String? idToken]) async {
    expect(action, 'waitlist');
    expect(values, isEmpty);
    calls++;
    if (failed) throw const BillingClientException('billing_unavailable');
    return {'result': result};
  }
}

void main() {
  for (final language in ['en', 'ar']) {
    Future<AppLocalizations> pump(
        WidgetTester tester, _Auth auth, _Billing billing,
        {bool verified = false}) async {
      await tester.pumpWidget(ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(auth),
            billingClientProvider.overrideWithValue(billing),
          ],
          child: MaterialApp(
              locale: Locale(language),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: EmailVerificationCard(verified: verified))))));
      await tester.pumpAndSettle();
      return AppLocalizations.of(
          tester.element(find.byType(EmailVerificationCard)))!;
    }

    testWidgets(
        '$language verification prevents duplicate sends and uses the selected language',
        (tester) async {
      final auth = _Auth()..sending = Completer<void>();
      final billing = _Billing();
      final l10n = await pump(tester, auth, billing);
      await tester.tap(find.text(l10n.emailVerificationSend));
      await tester.pump();
      expect(auth.sent, 1);
      expect(auth.language, language);
      expect(
          tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
          isNull);
      expect(
          tester.widget<TextButton>(find.byType(TextButton)).onPressed, isNull);
      auth.sending!.complete();
      await tester.pumpAndSettle();
      expect(find.text(l10n.emailVerificationSent), findsOneWidget);
      expect(billing.calls, 0);
    });
    testWidgets('$language unverified emails cannot claim a reward',
        (tester) async {
      final auth = _Auth();
      final billing = _Billing();
      final l10n = await pump(tester, auth, billing);
      await tester.tap(find.text(l10n.emailVerificationCheck));
      await tester.pumpAndSettle();
      expect(find.text(l10n.emailVerificationNotYet), findsOneWidget);
      expect(billing.calls, 0);
    });
    testWidgets(
        '$language verified ownership requests only a server-decided reward',
        (tester) async {
      final auth = _Auth()..verified = true;
      final billing = _Billing();
      final l10n = await pump(tester, auth, billing);
      await tester.tap(find.text(l10n.emailVerificationCheck));
      await tester.pumpAndSettle();
      expect(billing.calls, 1);
      expect(find.text(l10n.waitlistRewardGranted(90)), findsOneWidget);
    });
    testWidgets(
        '$language already verified users can retry when reward checking is unavailable',
        (tester) async {
      final auth = _Auth()..verified = true;
      final billing = _Billing()..failed = true;
      final l10n = await pump(tester, auth, billing, verified: true);
      expect(find.text(l10n.emailVerificationSend), findsNothing);
      await tester.tap(find.text(l10n.waitlistRewardCheck));
      await tester.pumpAndSettle();
      expect(find.text(l10n.emailVerificationRewardPending), findsOneWidget);
      expect(tester.widget<TextButton>(find.byType(TextButton).first).onPressed,
          isNotNull);
    });
    testWidgets(
        '$language verification controls fit a narrow screen at large text',
        (tester) async {
      tester.view.physicalSize = const Size(320, 812);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final l10n = await pump(tester, _Auth(), _Billing());
      await tester.ensureVisible(find.text(l10n.emailVerificationCheck));
      expect(tester.takeException(), isNull);
    });
  }
}
