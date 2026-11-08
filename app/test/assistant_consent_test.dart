import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/features/assistant/assistant_client.dart';
import 'package:molokheya/features/assistant/assistant_consent.dart';
import 'package:molokheya/features/assistant/assistant_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryStore implements AssistantConsentStore {
  final values = <String, bool>{};
  bool failReads = false;
  bool failWrites = false;

  @override
  Future<bool> read(String uid) async {
    if (failReads) throw StateError('disk unavailable');
    return values[uid] ?? false;
  }

  @override
  Future<void> write(String uid, bool granted) async {
    if (failWrites) throw StateError('disk full');
    values[uid] = granted;
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

class _CountingTransport implements AssistantTransport {
  int calls = 0;

  @override
  Future<AssistantReply> send({
    required String message,
    required List<AssistantTurn> history,
    required String locale,
    Map<String, dynamic>? snapshot,
  }) async {
    calls++;
    return const AssistantReply(reply: 'ok', used: 1, limit: 8);
  }
}

void main() {
  group('AssistantConsentController', () {
    test('starts unknown, then not granted when nothing was ever stored', () async {
      final c = AssistantConsentController(store: _MemoryStore(), uid: 'a');
      expect(c.state, AssistantConsentState.unknown);
      await _settle();
      expect(c.state, AssistantConsentState.notGranted);
    });

    test('reads a stored grant for this account', () async {
      final store = _MemoryStore()..values['a'] = true;
      final c = AssistantConsentController(store: store, uid: 'a');
      await _settle();
      expect(c.state, AssistantConsentState.granted);
    });

    test('a grant for one account does not cover another account on the same device', () async {
      final store = _MemoryStore()..values['a'] = true;
      final other = AssistantConsentController(store: store, uid: 'b');
      await _settle();
      expect(other.state, AssistantConsentState.notGranted);
    });

    test('grant() stores it and withdraw() takes it back', () async {
      final store = _MemoryStore();
      final c = AssistantConsentController(store: store, uid: 'a');
      await _settle();

      await c.grant();
      expect(c.state, AssistantConsentState.granted);
      expect(store.values['a'], isTrue);

      await c.withdraw();
      expect(c.state, AssistantConsentState.notGranted);
      expect(store.values['a'], isFalse);
    });

    test('fails closed when storage cannot be read', () async {
      final store = _MemoryStore()
        ..values['a'] = true
        ..failReads = true;
      final c = AssistantConsentController(store: store, uid: 'a');
      await _settle();
      expect(c.state, AssistantConsentState.notGranted);
    });

    test('withdrawing still takes effect for this session when storage cannot be written', () async {
      final store = _MemoryStore()..values['a'] = true;
      final c = AssistantConsentController(store: store, uid: 'a');
      await _settle();
      store.failWrites = true;
      await c.withdraw();
      expect(c.state, AssistantConsentState.notGranted);
    });

    test('a grant that could not be saved is not treated as given', () async {
      final store = _MemoryStore()..failWrites = true;
      final c = AssistantConsentController(store: store, uid: 'a');
      await _settle();
      await c.grant();
      expect(c.state, AssistantConsentState.notGranted);
    });
  });

  group('PrefsAssistantConsentStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('round-trips per account', () async {
      final store = PrefsAssistantConsentStore();
      expect(await store.read('a'), isFalse);
      await store.write('a', true);
      expect(await store.read('a'), isTrue);
      expect(await store.read('b'), isFalse);
      await store.write('a', false);
      expect(await store.read('a'), isFalse);
    });
  });

  group('AssistantController consent guard', () {
    test('sends nothing while consent is not granted', () async {
      final transport = _CountingTransport();
      final controller = AssistantController(
        transport: transport,
        snapshot: () => null,
        locale: () => 'en',
        hasConsent: () => false,
      );
      await controller.send('hello');
      expect(transport.calls, 0);
      expect(controller.state.messages, isEmpty);
    });

    test('sends normally once consent is granted', () async {
      final transport = _CountingTransport();
      var granted = false;
      final controller = AssistantController(
        transport: transport,
        snapshot: () => null,
        locale: () => 'en',
        hasConsent: () => granted,
      );
      await controller.send('first');
      granted = true;
      await controller.send('second');
      expect(transport.calls, 1);
      expect(controller.state.messages.first.text, 'second');
    });
  });
}
