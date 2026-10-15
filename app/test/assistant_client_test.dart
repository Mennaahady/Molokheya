import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:molokheya/features/assistant/assistant_client.dart';

http.Response _json(int status, Object body) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'}, // no charset, like a bare proxy
    );

AssistantClient _client(
  MockClient mock, {
  List<bool>? refreshes,
  String? token = 'tok',
}) {
  return AssistantClient(
    baseUrl: 'https://assistant.example',
    httpClient: mock,
    tokenProvider: ({required bool forceRefresh}) async {
      refreshes?.add(forceRefresh);
      return token == null ? null : (forceRefresh ? 'fresh' : 'tok');
    },
  );
}

Future<AssistantReply> _send(AssistantClient c) => c.send(
      message: 'hi',
      history: const [AssistantTurn(fromUser: true, text: 'earlier')],
      locale: 'en',
    );

void main() {
  test('posts the message, history, locale and bearer token', () async {
    late http.Request seen;
    final client = _client(MockClient((request) async {
      seen = request;
      return _json(200, {'reply': 'ok', 'used': 1, 'limit': 8});
    }));

    final reply = await _send(client);

    expect(reply.reply, 'ok');
    expect(reply.used, 1);
    expect(reply.limit, 8);
    expect(seen.url.toString(), 'https://assistant.example/chat');
    expect(seen.headers['authorization'], 'Bearer tok');
    final body = jsonDecode(seen.body) as Map<String, dynamic>;
    expect(body['message'], 'hi');
    expect(body['locale'], 'en');
    expect(body['history'], [
      {'role': 'user', 'content': 'earlier'},
    ]);
    expect(body.containsKey('snapshot'), isFalse);
  });

  test('includes the snapshot when one is given', () async {
    late Map<String, dynamic> body;
    final client = _client(MockClient((request) async {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json(200, {'reply': 'ok', 'used': 1, 'limit': 40});
    }));
    await client.send(message: 'q', history: const [], locale: 'ar', snapshot: {'today': 'mon'});
    expect(body['snapshot'], {'today': 'mon'});
  });

  test('decodes Arabic as UTF-8 even without a charset header', () async {
    final client =
        _client(MockClient((_) async => _json(200, {'reply': 'افتح قائمة التسوق', 'used': 2, 'limit': 8})));
    expect((await _send(client)).reply, 'افتح قائمة التسوق');
  });

  test('refreshes the token and retries once on 401', () async {
    final refreshes = <bool>[];
    var calls = 0;
    final client = _client(
      MockClient((request) async {
        calls++;
        if (request.headers['authorization'] == 'Bearer tok') return _json(401, {'error': 'unauthorized'});
        return _json(200, {'reply': 'ok', 'used': 1, 'limit': 8});
      }),
      refreshes: refreshes,
    );
    expect((await _send(client)).reply, 'ok');
    expect(calls, 2);
    expect(refreshes, [false, true]);
  });

  test('gives up after one retry', () async {
    var calls = 0;
    final client = _client(MockClient((_) async {
      calls++;
      return _json(401, {'error': 'unauthorized'});
    }));
    await expectLater(
      _send(client),
      throwsA(isA<AssistantException>().having((e) => e.code, 'code', AssistantErrorCode.unauthorized)),
    );
    expect(calls, 2);
  });

  test('maps status codes to error codes', () async {
    final cases = <int, Map<String, Object?>>{
      429: {'error': 'limit_reached'},
      403: {'error': 'plus_required'},
      400: {'error': 'bad_request'},
      503: {'error': 'unavailable'},
      500: {'error': 'whatever'},
    };
    final expected = {
      429: AssistantErrorCode.limitReached,
      403: AssistantErrorCode.plusRequired,
      400: AssistantErrorCode.badRequest,
      503: AssistantErrorCode.unavailable,
      500: AssistantErrorCode.unavailable,
    };
    for (final entry in cases.entries) {
      final client = _client(MockClient((_) async => _json(entry.key, entry.value)));
      await expectLater(
        _send(client),
        throwsA(isA<AssistantException>().having((e) => e.code, 'code', expected[entry.key])),
        reason: 'status ${entry.key}',
      );
    }
  });

  test('a network failure becomes the network code', () async {
    final client = _client(MockClient((_) async => throw http.ClientException('offline')));
    await expectLater(
      _send(client),
      throwsA(isA<AssistantException>().having((e) => e.code, 'code', AssistantErrorCode.network)),
    );
  });

  test('no token means unauthorized without any request', () async {
    var calls = 0;
    final client = _client(
      MockClient((_) async {
        calls++;
        return _json(200, {});
      }),
      token: null,
    );
    await expectLater(
      _send(client),
      throwsA(isA<AssistantException>().having((e) => e.code, 'code', AssistantErrorCode.unauthorized)),
    );
    expect(calls, 0);
  });

  test('a 200 with a malformed body is unavailable, not a crash', () async {
    final client = _client(MockClient((_) async => http.Response('not json', 200)));
    await expectLater(
      _send(client),
      throwsA(isA<AssistantException>().having((e) => e.code, 'code', AssistantErrorCode.unavailable)),
    );
  });
}
