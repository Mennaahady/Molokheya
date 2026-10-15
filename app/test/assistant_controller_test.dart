import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/features/assistant/assistant_client.dart';
import 'package:molokheya/features/assistant/assistant_controller.dart';
import 'package:molokheya/features/assistant/assistant_text.dart';

class _FakeTransport implements AssistantTransport {
  final calls = <Map<String, Object?>>[];
  Future<AssistantReply> Function()? next;

  @override
  Future<AssistantReply> send({
    required String message,
    required List<AssistantTurn> history,
    required String locale,
    Map<String, dynamic>? snapshot,
  }) {
    calls.add({'message': message, 'history': history, 'locale': locale, 'snapshot': snapshot});
    return next!();
  }
}

AssistantController _controller(_FakeTransport t, {Map<String, dynamic>? snapshot, String locale = 'en'}) =>
    AssistantController(transport: t, snapshot: () => snapshot, locale: () => locale);

void main() {
  group('textDirectionFor', () {
    test('Arabic letters read right to left', () {
      expect(textDirectionFor('افتح قائمة التسوق'), TextDirection.rtl);
    });
    test('Latin reads left to right', () {
      expect(textDirectionFor('Open the Shopping tab'), TextDirection.ltr);
    });
    test('mostly-Arabic with a Latin word stays right to left', () {
      expect(textDirectionFor('افتح تبويب Planner دلوقتي'), TextDirection.rtl);
    });
    test('empty and digits default to left to right', () {
      expect(textDirectionFor(''), TextDirection.ltr);
      expect(textDirectionFor('123'), TextDirection.ltr);
    });
  });

  test('appends the user message and the reply and records usage', () async {
    final t = _FakeTransport()..next = () async => const AssistantReply(reply: 'Tap Shopping.', used: 1, limit: 8);
    final c = _controller(t);

    await c.send('  where is my list?  ');

    expect(c.state.messages.map((m) => m.kind), [AssistantMessageKind.user, AssistantMessageKind.assistant]);
    expect(c.state.messages.first.text, 'where is my list?');
    expect(c.state.messages.last.text, 'Tap Shopping.');
    expect(c.state.used, 1);
    expect(c.state.limit, 8);
    expect(c.state.sending, isFalse);
  });

  test('ignores empty input', () async {
    final t = _FakeTransport();
    final c = _controller(t);
    await c.send('   ');
    expect(t.calls, isEmpty);
    expect(c.state.messages, isEmpty);
  });

  test('a second send while one is in flight is ignored (one request, one decrement)', () async {
    final gate = Completer<AssistantReply>();
    final t = _FakeTransport()..next = () => gate.future;
    final c = _controller(t);

    final first = c.send('one');
    await c.send('two'); // double tap
    expect(t.calls.length, 1);

    gate.complete(const AssistantReply(reply: 'ok', used: 1, limit: 8));
    await first;
    expect(c.state.messages.where((m) => m.kind == AssistantMessageKind.user).length, 1);
  });

  test('sends at most the last 8 turns of history, never error rows', () async {
    final t = _FakeTransport()..next = () async => const AssistantReply(reply: 'r', used: 1, limit: 8);
    final c = _controller(t);
    for (var i = 0; i < 6; i++) {
      await c.send('q$i');
    }
    t.next = () async => throw const AssistantException(AssistantErrorCode.network);
    await c.send('fails');
    t.next = () async => const AssistantReply(reply: 'r', used: 1, limit: 8);
    await c.send('last');

    final history = t.calls.last['history']! as List<AssistantTurn>;
    expect(history.length, lessThanOrEqualTo(8));
    expect(history.every((h) => h.text.isNotEmpty), isTrue);
  });

  test('includes the snapshot and the locale in each request', () async {
    final t = _FakeTransport()..next = () async => const AssistantReply(reply: 'r', used: 1, limit: 40);
    final c = _controller(t, snapshot: {'today': 'mon'}, locale: 'ar');
    await c.send('q');
    expect(t.calls.single['snapshot'], {'today': 'mon'});
    expect(t.calls.single['locale'], 'ar');
  });

  test('plus_required becomes a locked card, not an error line', () async {
    final t = _FakeTransport()..next = () async => throw const AssistantException(AssistantErrorCode.plusRequired);
    final c = _controller(t);
    await c.send('what is my plan?');
    expect(c.state.messages.last.kind, AssistantMessageKind.plusRequired);
    expect(c.state.sending, isFalse);
  });

  test('other failures become error rows carrying the code', () async {
    final t = _FakeTransport()..next = () async => throw const AssistantException(AssistantErrorCode.limitReached);
    final c = _controller(t);
    await c.send('q');
    expect(c.state.messages.last.kind, AssistantMessageKind.error);
    expect(c.state.messages.last.errorCode, AssistantErrorCode.limitReached);
  });

  test('an unexpected exception becomes an unavailable error row', () async {
    final t = _FakeTransport()..next = () async => throw StateError('boom');
    final c = _controller(t);
    await c.send('q');
    expect(c.state.messages.last.errorCode, AssistantErrorCode.unavailable);
  });

  test('clear empties the conversation', () async {
    final t = _FakeTransport()..next = () async => const AssistantReply(reply: 'r', used: 1, limit: 8);
    final c = _controller(t);
    await c.send('q');
    c.clear();
    expect(c.state.messages, isEmpty);
  });
}
