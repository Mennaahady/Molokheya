import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/features/assistant/assistant_client.dart';
import 'package:molokheya/features/assistant/assistant_consent.dart';
import 'package:molokheya/features/assistant/assistant_controller.dart';
import 'package:molokheya/features/assistant/assistant_overlay.dart';
import 'package:molokheya/features/assistant/assistant_providers.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/molokheya_logo.dart';

class _Transport implements AssistantTransport {
  int sent = 0;
  Future<AssistantReply> Function() next = () async =>
      const AssistantReply(reply: 'Open the Shopping tab.', used: 1, limit: 8);

  @override
  Future<AssistantReply> send({
    required String message,
    required List<AssistantTurn> history,
    required String locale,
    Map<String, dynamic>? snapshot,
  }) {
    sent++;
    return next();
  }
}

class _FixedConsentStore implements AssistantConsentStore {
  _FixedConsentStore(this.granted);
  bool granted;

  @override
  Future<bool> read(String uid) async => granted;

  @override
  Future<void> write(String uid, bool value) async => granted = value;
}

Widget _app({
  required _Transport transport,
  bool enabled = true,
  bool plus = false,
  bool consent = true,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [
      assistantEnabledProvider.overrideWithValue(enabled),
      assistantIsPlusProvider.overrideWithValue(plus),
      assistantConsentProvider.overrideWith(
        (ref) => AssistantConsentController(store: _FixedConsentStore(consent), uid: 'test'),
      ),
      assistantControllerProvider.overrideWith(
        (ref) => AssistantController(transport: transport, snapshot: () => null, locale: () => locale.languageCode),
      ),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => AssistantOverlay(child: child!),
      home: const Scaffold(body: Center(child: Text('page'))),
    ),
  );
}

// Finds the button by its Semantics label without needing a semantics handle.
Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label);

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('shows no button when the assistant is disabled', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport(), enabled: false));
    expect(_button('Ask Molokheya'), findsNothing);
    expect(find.text('page'), findsOneWidget);
  });

  for (final (locale, onRight) in [(const Locale('en'), true), (const Locale('ar'), false)]) {
    testWidgets('the button starts on the ${onRight ? 'right' : 'left'} in ${locale.languageCode}', (tester) async {
      await tester.pumpWidget(_app(transport: _Transport(), locale: locale));
      // The locale loads asynchronously; the button has an idle animation, so
      // pumpAndSettle would never finish.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final x = tester.getCenter(find.byType(MolokheyaLogo).first).dx;
      expect(x > width / 2, onRight, reason: 'button centre at $x of $width');
    });
  }

  testWidgets('the layer lets taps and scrolls reach the page underneath', (tester) async {
    var taps = 0;
    final controller = ScrollController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          assistantEnabledProvider.overrideWithValue(true),
          assistantIsPlusProvider.overrideWithValue(false),
          assistantConsentProvider.overrideWith(
            (ref) => AssistantConsentController(store: _FixedConsentStore(true), uid: 'test'),
          ),
          assistantControllerProvider.overrideWith(
            (ref) => AssistantController(transport: _Transport(), snapshot: () => null, locale: () => 'en'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => AssistantOverlay(child: child!),
          home: Scaffold(
            body: Column(
              children: [
                ElevatedButton(onPressed: () => taps++, child: const Text('underneath')),
                Expanded(
                  child: ListView(
                    controller: controller,
                    children: [for (var i = 0; i < 40; i++) SizedBox(height: 80, child: Text('row $i'))],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('underneath'));
    expect(taps, 1);

    await tester.drag(find.text('row 3'), const Offset(0, -200));
    await tester.pump();
    expect(controller.offset, greaterThan(0));
  });

  testWidgets('the floating button is a circle, not a rounded square', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport()));
    await tester.pump();
    final logo = tester.widget<MolokheyaLogo>(find.byType(MolokheyaLogo));
    expect(logo.rounded, isFalse, reason: 'rounded: true draws a squircle; the button is a circle');
    expect(find.descendant(of: find.byType(MolokheyaLogo), matching: find.byType(ClipOval)), findsOneWidget);
  });

  testWidgets('shows the button over the page when enabled', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport()));
    await tester.pump();
    expect(_button('Ask Molokheya'), findsOneWidget);
    expect(find.text('page'), findsOneWidget);
  });

  testWidgets('dragging moves the button and it snaps to a side edge', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport()));
    await tester.pump();
    final finder = _button('Ask Molokheya');
    final start = tester.getCenter(finder);

    await tester.drag(finder, const Offset(-200, -150));
    // pumpAndSettle would never return: the button's idle bob repeats forever.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    final end = tester.getCenter(finder);
    expect(end.dy, lessThan(start.dy));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final nearLeft = end.dx < 8 + 56 + 1;
    final nearRight = end.dx > screen.width - 8 - 56 - 1;
    expect(nearLeft || nearRight, isTrue, reason: 'ended at x=${end.dx}');
  });

  testWidgets('tapping opens the panel; sending shows the reply', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport()));
    await tester.pump();

    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();
    expect(find.text('Hi! Ask me where to find something or how to use the app.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'where is my list?');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(find.text('where is my list?'), findsOneWidget);
    expect(find.text('Open the Shopping tab.'), findsOneWidget);
    expect(find.text('Free questions left: 7'), findsOneWidget);
  });

  testWidgets('free allowance used up shows the subscribe card with a Molokheya+ button', (tester) async {
    final transport = _Transport()
      ..next = () async => throw const AssistantException(AssistantErrorCode.plusRequired);
    await tester.pumpWidget(_app(transport: transport));
    await tester.pump();
    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'what is my plan?');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(find.text("You've used your free questions"), findsOneWidget);
    expect(find.text('See Molokheya+'), findsOneWidget);
  });

  testWidgets('the limit error is shown in words', (tester) async {
    final transport = _Transport()
      ..next = () async => throw const AssistantException(AssistantErrorCode.limitReached);
    await tester.pumpWidget(_app(transport: transport));
    await tester.pump();
    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'hi');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text("You've used today's messages. Come back tomorrow."), findsOneWidget);
  });

  testWidgets('the Arabic panel lays out right to left with Arabic labels', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport(), locale: const Locale('ar')));
    await tester.pump();
    await tester.tap(_button('اسأل ملوخية'));
    await tester.pumpAndSettle();

    expect(find.text('أهلاً! محتاج تلاقي حاجة في ملوخية أو تعرف تستخدمها إزاي؟ اسألني وأنا أساعدك.'), findsOneWidget);
    final direction = Directionality.of(tester.element(find.byType(TextField)));
    expect(direction, TextDirection.rtl);
  });

  testWidgets('while waiting it cooks: kitchen phrases rotate, then the reply replaces them',
      (tester) async {
    final gate = Completer<AssistantReply>();
    final transport = _Transport()..next = () => gate.future;
    await tester.pumpWidget(_app(transport: transport));
    await tester.pump();
    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'where is my list?');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();

    expect(find.text('Simmering…'), findsOneWidget);
    expect(find.text('Thinking…'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.text('Stirring the pot…'), findsOneWidget);
    expect(find.text('Simmering…'), findsNothing);

    gate.complete(const AssistantReply(reply: 'Open the Shopping tab.', used: 1, limit: 8));
    await tester.pumpAndSettle();
    expect(find.text('Open the Shopping tab.'), findsOneWidget);
    expect(find.text('Stirring the pot…'), findsNothing);
  });

  testWidgets('the Arabic waiting phrases are kitchen phrases too', (tester) async {
    final gate = Completer<AssistantReply>();
    final transport = _Transport()..next = () => gate.future;
    await tester.pumpWidget(_app(transport: transport, locale: const Locale('ar')));
    await tester.pump();
    await tester.tap(_button('اسأل ملوخية'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'فين القايمة؟');
    await tester.tap(find.byTooltip('ابعت'));
    await tester.pump();

    expect(find.text('بسوّي الأكل على نار هادية…'), findsOneWidget);
    expect(find.text('بفكر…'), findsNothing);

    gate.complete(const AssistantReply(reply: 'افتح قائمة التسوق', used: 1, limit: 8));
    await tester.pumpAndSettle();
  });

  testWidgets('with reduced motion the phrase stays put instead of rotating', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final gate = Completer<AssistantReply>();
    final transport = _Transport()..next = () => gate.future;
    await tester.pumpWidget(_app(transport: transport));
    await tester.pump();
    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'hi');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 4000));
    expect(find.text('Simmering…'), findsOneWidget);

    gate.complete(const AssistantReply(reply: 'ok', used: 1, limit: 8));
    await tester.pumpAndSettle();
  });

  group('one-time consent before anything is sent to the AI service', () {
    testWidgets('the first open asks permission and offers no input', (tester) async {
      final transport = _Transport();
      await tester.pumpWidget(_app(transport: transport, consent: false));
      await tester.pump();
      await tester.tap(_button('Ask Molokheya'));
      await tester.pumpAndSettle();

      expect(find.text('Use the Molokheya assistant?'), findsOneWidget);
      expect(find.textContaining('your messages are sent to Anthropic'), findsOneWidget);
      expect(find.text('Agree and continue'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(transport.sent, 0);
    });

    testWidgets('Not now closes the panel and sends nothing', (tester) async {
      final transport = _Transport();
      await tester.pumpWidget(_app(transport: transport, consent: false));
      await tester.pump();
      await tester.tap(_button('Ask Molokheya'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Not now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Use the Molokheya assistant?'), findsNothing);
      expect(_button('Ask Molokheya'), findsOneWidget);
      expect(transport.sent, 0);
    });

    testWidgets('Agree and continue opens the chat', (tester) async {
      await tester.pumpWidget(_app(transport: _Transport(), consent: false));
      await tester.pump();
      await tester.tap(_button('Ask Molokheya'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Agree and continue'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Hi! Ask me where to find something or how to use the app.'), findsOneWidget);
      expect(find.text('Use the Molokheya assistant?'), findsNothing);
    });

    testWidgets('a user who already agreed goes straight to the chat', (tester) async {
      await tester.pumpWidget(_app(transport: _Transport(), consent: true));
      await tester.pump();
      await tester.tap(_button('Ask Molokheya'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Use the Molokheya assistant?'), findsNothing);
    });

    testWidgets('permission can be withdrawn from the chat, which asks again', (tester) async {
      await tester.pumpWidget(_app(transport: _Transport(), consent: true));
      await tester.pump();
      await tester.tap(_button('Ask Molokheya'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Withdraw permission'));
      await tester.pumpAndSettle();

      expect(find.text('Use the Molokheya assistant?'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('the consent text is in Arabic for an Arabic user', (tester) async {
      await tester.pumpWidget(_app(transport: _Transport(), consent: false, locale: const Locale('ar')));
      await tester.pump();
      await tester.tap(_button('اسأل ملوخية'));
      await tester.pumpAndSettle();

      expect(find.text('استخدام مساعد ملوخية؟'), findsOneWidget);
      expect(find.text('موافق ومتابعة'), findsOneWidget);
      expect(find.text('ليس الآن'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('the consent card does not clip on a small phone with the keyboard closed', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(transport: _Transport(), consent: false));
      await tester.pump();
      await tester.tap(_button('Ask Molokheya'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'consent card overflowed a 320x568 screen');
      expect(find.text('Agree and continue'), findsOneWidget);
    });
  });

  testWidgets('a free user is not invited to ask about their plan', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport(), plus: false));
    await tester.pump();
    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();
    expect(find.text('Hi! Ask me where to find something or how to use the app.'), findsOneWidget);
    expect(find.text('You can also ask about your plan, your meals and your calories.'), findsNothing);
  });

  testWidgets('a Plus user is told they can ask about their plan', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport(), plus: true));
    await tester.pump();
    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();
    expect(find.text('You can also ask about your plan, your meals and your calories.'), findsOneWidget);
  });

  testWidgets('the panel header stays on screen with the keyboard open on a phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(transport: _Transport()));
    await tester.pump();
    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('Ask Molokheya')).dy, greaterThanOrEqualTo(0));
    expect(tester.getTopLeft(find.byTooltip('Close')).dy, greaterThanOrEqualTo(0));
  });

  testWidgets('the panel closes from its close button', (tester) async {
    await tester.pumpWidget(_app(transport: _Transport()));
    await tester.pump();
    await tester.tap(_button('Ask Molokheya'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TextField), findsNothing);
    expect(_button('Ask Molokheya'), findsOneWidget);
  });
}
