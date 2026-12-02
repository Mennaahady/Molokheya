import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/analytics/analytics.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/services/auth_service.dart';
import 'package:molokheya/data/services/firestore_service.dart';
import 'package:molokheya/features/auth/auth_gate_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';

/// In the real app, a successful sign-up makes currentUserProvider emit and
/// app.dart replaces AuthGateScreen with the main shell. By the time
/// `await signUpWithEmail` returns, the screen is disposed. Everything the
/// screen does after that await (consent record, waitlist reward, the
/// sign_up_done event) used to go through `ref` and was silently lost: in
/// production no new account had a consent doc and GA4 never saw a sign-up.
/// This test reproduces the swap and checks that all three still happen.

final _signedIn = ValueNotifier<bool>(false);

class _User extends Fake implements User {
  @override
  String? get email => 'new@example.com';
}

class _Auth extends Fake implements AuthService {
  /// Held open by the test until the gate has really left the tree, which is
  /// the order the real app sees: the user stream fires, app.dart rebuilds,
  /// and only then does the awaited sign-up future resume the screen's code.
  final done = Completer<void>();

  @override
  Future<void> signUpWithEmail({required String email, required String password}) {
    // What app.dart does when the account appears: the gate leaves the tree.
    _signedIn.value = true;
    return done.future;
  }

  @override
  String get currentUid => 'uid-1';

  @override
  User? get currentUser => _User();
}

class _Firestore extends Fake implements FirestoreService {
  final consents = <String>[];
  final rewardChecks = <String>[];

  @override
  Future<void> recordSignUpConsent({required String uid, required bool marketingOptIn}) async =>
      consents.add(uid);

  @override
  Future<bool> grantWaitlistRewardIfOwed({required String uid, String? email}) async {
    rewardChecks.add(uid);
    return false;
  }
}

class _Sink implements AnalyticsSink {
  final names = <String>[];
  @override
  Future<void> log(String name, Map<String, Object> parameters) async => names.add(name);
}

void main() {
  testWidgets('sign-up still records consent, checks the waitlist and logs sign_up_done after the screen is swapped out',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    _signedIn.value = false;

    final firestore = _Firestore();
    final sink = _Sink();
    final auth = _Auth();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        firestoreServiceProvider.overrideWithValue(firestore),
        analyticsSinkProvider.overrideWithValue(sink),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ValueListenableBuilder<bool>(
          valueListenable: _signedIn,
          builder: (_, signedIn, __) =>
              signedIn ? const Scaffold(body: Text('main shell')) : const AuthGateScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(AuthGateScreen)))!;

    final toSignUp = find.text(l10n.authNoAccountPrompt);
    await tester.ensureVisible(toSignUp);
    await tester.tap(toSignUp);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'new@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'abcdefg1');
    await tester.enterText(find.byType(TextField).at(2), 'abcdefg1');
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    final button = find.widgetWithText(FilledButton, l10n.authSignUpButton);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump(); // the swap: the gate is disposed here
    expect(find.byType(AuthGateScreen), findsNothing, reason: 'the gate must be gone before sign-up resumes');
    auth.done.complete();
    await tester.pumpAndSettle();

    expect(find.text('main shell'), findsOneWidget);
    expect(firestore.consents, ['uid-1']);
    expect(firestore.rewardChecks, ['uid-1']);
    expect(sink.names, contains(AnalyticsEvents.signUpDone));
  });
}
