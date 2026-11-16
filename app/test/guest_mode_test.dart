import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/analytics/analytics.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/data/services/auth_service.dart';
import 'package:molokheya/features/auth/auth_gate_screen.dart';
import 'package:molokheya/features/auth/guest_prompt.dart';
import 'package:molokheya/l10n/app_localizations.dart';

class _AuthFake extends Fake implements AuthService {
  int guestSignIns = 0;
  final linked = <String>[];

  @override
  Future<void> signInAsGuest() async => guestSignIns++;

  @override
  Future<void> linkWithEmail({required String email, required String password}) async =>
      linked.add(email);
}

class _Sink implements AnalyticsSink {
  final names = <String>[];
  @override
  Future<void> log(String name, Map<String, Object> parameters) async => names.add(name);
}

/// Just enough of a Firebase user for the providers that read isAnonymous.
class _User extends Fake implements User {
  _User(this._anonymous);
  final bool _anonymous;
  @override
  bool get isAnonymous => _anonymous;
}

Widget _app(Widget home, {required List<Override> overrides, String language = 'en'}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: Locale(language),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: home,
      ),
    );

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  group('the sign-in screen', () {
    testWidgets('offers "Continue as a guest", which signs in as a guest and says so', (tester) async {
      phone(tester);
      final auth = _AuthFake();
      final sink = _Sink();
      await tester.pumpWidget(_app(const AuthGateScreen(),
          overrides: [authServiceProvider.overrideWithValue(auth), analyticsSinkProvider.overrideWithValue(sink)]));
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(tester.element(find.byType(AuthGateScreen)))!;

      final guest = find.text(l10n.authContinueAsGuest);
      await tester.ensureVisible(guest);
      await tester.tap(guest);
      await tester.pumpAndSettle();

      expect(auth.guestSignIns, 1);
      expect(sink.names, contains(AnalyticsEvents.guestStarted));
    });

    testWidgets('the guest button is next to the Terms and Privacy links', (tester) async {
      phone(tester);
      await tester.pumpWidget(_app(const AuthGateScreen(),
          overrides: [authServiceProvider.overrideWithValue(_AuthFake())]));
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(tester.element(find.byType(AuthGateScreen)))!;
      expect(find.text(l10n.authGuestNoticeLead), findsOneWidget);
      expect(find.text(l10n.authTermsLink), findsWidgets);
      expect(find.text(l10n.authPrivacyLink), findsWidgets);
    });

    testWidgets('link mode is sign-up only, has no guest button, and links instead of signing up', (tester) async {
      phone(tester);
      final auth = _AuthFake();
      final sink = _Sink();
      await tester.pumpWidget(_app(const AuthGateScreen(linkMode: true),
          overrides: [authServiceProvider.overrideWithValue(auth), analyticsSinkProvider.overrideWithValue(sink)]));
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(tester.element(find.byType(AuthGateScreen)))!;

      expect(find.text(l10n.authContinueAsGuest), findsNothing);
      expect(find.text(l10n.authHaveAccountPrompt), findsNothing);
      expect(find.text(l10n.authNoAccountPrompt), findsNothing);
      expect(find.text(l10n.authSignUpTitle), findsWidgets);

      await tester.enterText(find.byType(TextField).at(0), 'guest@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'abcdefg1');
      await tester.enterText(find.byType(TextField).at(2), 'abcdefg1');
      await tester.tap(find.byType(Checkbox).first);
      await tester.pump();
      final button = find.widgetWithText(FilledButton, l10n.authSignUpButton);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(auth.linked, ['guest@example.com']);
      expect(sink.names, contains(AnalyticsEvents.accountLinked));
    });
  });

  group('GuestAccountCard', () {
    Future<void> pumpCard(WidgetTester tester, User? user) async {
      phone(tester);
      await tester.pumpWidget(_app(
        const Scaffold(body: GuestAccountCard()),
        overrides: [currentUserProvider.overrideWith((ref) => Stream.value(user))],
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('shows for a guest', (tester) async {
      await pumpCard(tester, _User(true));
      final l10n = AppLocalizations.of(tester.element(find.byType(GuestAccountCard)))!;
      expect(find.text(l10n.guestCardTitle), findsOneWidget);
      expect(find.text(l10n.guestCreateAccountCta), findsOneWidget);
    });

    testWidgets('shows nothing for a real account', (tester) async {
      await pumpCard(tester, _User(false));
      final l10n = AppLocalizations.of(tester.element(find.byType(GuestAccountCard)))!;
      expect(find.text(l10n.guestCardTitle), findsNothing);
    });

    testWidgets('shows nothing before anyone is signed in', (tester) async {
      await pumpCard(tester, null);
      final l10n = AppLocalizations.of(tester.element(find.byType(GuestAccountCard)))!;
      expect(find.text(l10n.guestCardTitle), findsNothing);
    });

    testWidgets('says what the screen needs when given a reason', (tester) async {
      phone(tester);
      await tester.pumpWidget(_app(
        const Scaffold(body: GuestAccountCard(reason: 'Because of this.')),
        overrides: [currentUserProvider.overrideWith((ref) => Stream.value(_User(true)))],
      ));
      await tester.pumpAndSettle();
      expect(find.text('Because of this.'), findsOneWidget);
    });
  });

  test('isGuestProvider follows the account', () async {
    final container = ProviderContainer(overrides: [
      currentUserProvider.overrideWith((ref) => Stream.value(_User(true))),
    ]);
    addTearDown(container.dispose);
    await container.read(currentUserProvider.future);
    expect(container.read(isGuestProvider), isTrue);
  });
}
