import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:molokheya/core/router/push_once.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/data/services/auth_service.dart';
import 'package:molokheya/features/auth/auth_gate_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/gradient_app_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Records what the login form asks for, without Firebase.
class _FakeAuth implements AuthService {
  final signIns = <(String, String)>[];
  final signUps = <(String, String)>[];

  @override
  Future<void> signInWithEmail(
      {required String email, required String password}) async {
    signIns.add((email, password));
  }

  @override
  Future<void> signUpWithEmail(
      {required String email, required String password}) async {
    signUps.add((email, password));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrap(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the settings gear', () {
    GoRouter makeRouter() => GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, __) => const Scaffold(
                appBar: GradientAppBar(title: Text('Home')),
              ),
            ),
            GoRoute(
              path: '/settings',
              builder: (_, __) => const Scaffold(
                appBar: GradientAppBar(title: Text('Settings')),
              ),
            ),
          ],
        );

    Future<GoRouter> pump(WidgetTester tester) async {
      final router = makeRouter();
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp.router(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('opens Settings once, and one back returns to where it was',
        (tester) async {
      final router = await pump(tester);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(router.canPop(), isFalse,
          reason: 'nothing else is stacked under it');
    });

    testWidgets('Settings has no gear of its own to stack another copy',
        (tester) async {
      await pump(tester);
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.settings_outlined), findsNothing);
    });

    testWidgets('tapping the gear fast, three times, still opens it once',
        (tester) async {
      final router = await pump(tester);
      final gear = find.byIcon(Icons.settings_outlined);
      final gearSpot = tester.getCenter(gear);
      await tester.tap(gear);
      await tester.pump(const Duration(milliseconds: 20));
      // Two more taps land on the same spot while the page is still sliding
      // in. They must not stack more copies.
      for (var i = 0; i < 2; i++) {
        await tester.tapAt(gearSpot);
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('pushOnce is a no-op for the screen already on top',
        (tester) async {
      final router = await pump(tester);
      // push's future only completes when the page is popped, so none of
      // these are awaited.
      final context = tester.element(find.text('Home'));
      unawaited(context.pushOnce('/settings'));
      await tester.pumpAndSettle();
      final onSettings = tester.element(find.text('Settings'));
      unawaited(onSettings.pushOnce('/settings'));
      unawaited(onSettings.pushOnce('/settings'));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    });
  });

  test('no header action hardcodes a white icon: the header is cream now', () {
    // The favourite heart on a dish was white for the old green bar, which
    // left an empty white circle on the cream header.
    final source = File('lib/features/meal_detail/meal_detail_screen.dart')
        .readAsStringSync();
    expect(source,
        isNot(contains('isFavorite ? AppTheme.flagRed : Colors.white')));
    expect(
        source, contains('isFavorite ? AppTheme.flagRed : AppTheme.darkColor'));
  });

  group('the login form', () {
    Future<_FakeAuth> pumpGate(WidgetTester tester) async {
      final auth = _FakeAuth();
      await tester.pumpWidget(_wrap(
        const AuthGateScreen(),
        overrides: [authServiceProvider.overrideWithValue(auth)],
      ));
      await tester.pumpAndSettle();
      return auth;
    }

    testWidgets('tags the fields so the phone can fill and save them',
        (tester) async {
      await pumpGate(tester);
      final fields =
          tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].autofillHints, [AutofillHints.email]);
      expect(fields[1].autofillHints, [AutofillHints.password]);
      expect(find.byType(AutofillGroup), findsWidgets);
    });

    testWidgets('the keyboard moves email to password, then signs in',
        (tester) async {
      final auth = await pumpGate(tester);
      final fields = find.byType(TextField);
      expect(tester.widget<TextField>(fields.at(0)).textInputAction,
          TextInputAction.next);
      expect(tester.widget<TextField>(fields.at(1)).textInputAction,
          TextInputAction.done);

      await tester.enterText(fields.at(0), 'cook@example.com');
      await tester.enterText(fields.at(1), 'hunter22');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(auth.signIns, [('cook@example.com', 'hunter22')]);
    });

    testWidgets('the keyboard does not submit a bad email', (tester) async {
      final auth = await pumpGate(tester);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'not-an-email');
      await tester.enterText(fields.at(1), 'hunter22');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(auth.signIns, isEmpty);
    });

    testWidgets(
        'sign-up asks for a new password and submits from the last field',
        (tester) async {
      final auth = await pumpGate(tester);
      final l10n =
          AppLocalizations.of(tester.element(find.byType(AuthGateScreen)))!;
      final signUpLink =
          find.widgetWithText(TextButton, l10n.authNoAccountPrompt);
      await tester.ensureVisible(signUpLink);
      await tester.tap(signUpLink);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(3));
      expect(tester.widget<TextField>(fields.at(1)).autofillHints,
          [AutofillHints.newPassword]);
      expect(tester.widget<TextField>(fields.at(1)).textInputAction,
          TextInputAction.next);
      expect(tester.widget<TextField>(fields.at(2)).textInputAction,
          TextInputAction.done);

      // The terms box is still required, so Enter must not sidestep it.
      await tester.enterText(fields.at(0), 'cook@example.com');
      await tester.enterText(fields.at(1), 'hunter22');
      await tester.enterText(fields.at(2), 'hunter22');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(auth.signUps, isEmpty);
    });
  });
}
