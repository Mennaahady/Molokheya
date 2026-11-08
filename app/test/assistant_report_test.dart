import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/features/assistant/assistant_client.dart';
import 'package:molokheya/features/assistant/assistant_consent.dart';
import 'package:molokheya/features/assistant/assistant_controller.dart';
import 'package:molokheya/features/assistant/assistant_overlay.dart';
import 'package:molokheya/features/assistant/assistant_providers.dart';
import 'package:molokheya/features/assistant/assistant_report.dart';
import 'package:molokheya/l10n/app_localizations.dart';

class _Transport implements AssistantTransport {
  @override
  Future<AssistantReply> send({
    required String message,
    required List<AssistantTurn> history,
    required String locale,
    Map<String, dynamic>? snapshot,
  }) async =>
      const AssistantReply(reply: 'Open the Shopping tab.', used: 1, limit: 8);
}

class _GrantedStore implements AssistantConsentStore {
  @override
  Future<bool> read(String uid) async => true;

  @override
  Future<void> write(String uid, bool granted) async {}
}

class _Sink implements AssistantReportSink {
  _Sink({this.fail = false});
  final bool fail;
  final List<AssistantReport> sent = [];

  @override
  Future<void> submit(AssistantReport report) async {
    if (fail) throw StateError('offline');
    sent.add(report);
  }
}

Widget _app(_Sink sink, {Locale locale = const Locale('en')}) {
  return ProviderScope(
    overrides: [
      assistantEnabledProvider.overrideWithValue(true),
      assistantIsPlusProvider.overrideWithValue(false),
      assistantReportSinkProvider.overrideWithValue(sink),
      assistantConsentProvider.overrideWith(
        (ref) => AssistantConsentController(store: _GrantedStore(), uid: 'test'),
      ),
      assistantControllerProvider.overrideWith(
        (ref) => AssistantController(transport: _Transport(), snapshot: () => null, locale: () => locale.languageCode),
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

Future<void> _askAndGetReply(WidgetTester tester, String label) async {
  await tester.pump();
  await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'where is my list?');
  await tester.tap(find.byTooltip(label == 'Ask Molokheya' ? 'Send' : 'إرسال'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => TestWidgetsFlutterBinding.ensureInitialized());

  testWidgets('a reply can be reported with a reason and a note, and the report names question and answer',
      (tester) async {
    final sink = _Sink();
    await tester.pumpWidget(_app(sink));
    await _askAndGetReply(tester, 'Ask Molokheya');

    await tester.tap(find.byKey(const ValueKey('report-answer')));
    await tester.pumpAndSettle();
    expect(find.text('Report this answer'), findsWidgets);

    // Nothing can be sent until a reason is chosen.
    final send = find.widgetWithText(FilledButton, 'Send report');
    expect(tester.widget<FilledButton>(send).onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('report-reason-wrongOrUnsafe')));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'it ignored my allergy');
    await tester.pump();
    expect(tester.widget<FilledButton>(send).onPressed, isNotNull);

    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(sink.sent, hasLength(1));
    final report = sink.sent.single;
    expect(report.question, 'where is my list?');
    expect(report.answer, 'Open the Shopping tab.');
    expect(report.reason, AssistantReportReason.wrongOrUnsafe);
    expect(report.note, 'it ignored my allergy');
    expect(report.locale, 'en');
    expect(find.text("Thanks. We'll review it."), findsOneWidget);
    expect(find.text('Send report'), findsNothing);
    // Back in the chat, with the input again.
    expect(find.byTooltip('Send'), findsOneWidget);
  });

  testWidgets('a failed send keeps the dialog open and says so', (tester) async {
    final sink = _Sink(fail: true);
    await tester.pumpWidget(_app(sink));
    await _askAndGetReply(tester, 'Ask Molokheya');

    await tester.tap(find.byKey(const ValueKey('report-answer')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-reason-offensive')));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send report'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't send the report. Check your connection and try again."), findsOneWidget);
    expect(find.text('Send report'), findsOneWidget);
    expect(sink.sent, isEmpty);
  });

  testWidgets('cancel sends nothing', (tester) async {
    final sink = _Sink();
    await tester.pumpWidget(_app(sink));
    await _askAndGetReply(tester, 'Ask Molokheya');

    await tester.tap(find.byKey(const ValueKey('report-answer')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(sink.sent, isEmpty);
    expect(find.text('Send report'), findsNothing);
  });

  testWidgets('the report dialog reads in Arabic', (tester) async {
    final sink = _Sink();
    await tester.pumpWidget(_app(sink, locale: const Locale('ar')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byWidgetPredicate((w) => w is Semantics && (w.properties.label ?? '').contains('ملوخية')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'فين القايمة؟');
    await tester.tap(find.byType(IconButton).last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('report-answer')));
    await tester.pumpAndSettle();
    expect(find.text('بلّغ عن الرد'), findsOneWidget);
    expect(find.text('ابعت البلاغ'), findsOneWidget);
  });

  test('a long answer is cut to the limits the Firestore rule enforces', () {
    final report = AssistantReport(
      question: 'q' * 900,
      answer: 'a' * 9000,
      reason: AssistantReportReason.other,
      locale: 'fr',
      note: ' ${'n' * 500}',
    );
    final data = report.toData('uid1');
    expect((data['question'] as String).length, AssistantReport.maxQuestion);
    expect((data['answer'] as String).length, AssistantReport.maxAnswer);
    expect((data['note'] as String).length, AssistantReport.maxNote);
    expect(data['locale'], 'en');
    expect(data['uid'], 'uid1');
    expect(data['reason'], 'other');
  });
}
