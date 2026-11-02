import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:molokheya/data/services/billing_client.dart';

void main() {
  test('missing and unsafe endpoints cannot receive an authentication token',
      () async {
    var tokenReads = 0;
    for (final endpoint in ['', 'http://outside.example.test/billing']) {
      final client = BillingClient(
          endpoint: endpoint,
          tokenProvider: () async {
            tokenReads++;
            return 'private-id-token';
          });
      await expectLater(
          client.purchaseContext(), throwsA(isA<BillingClientException>()));
    }
    expect(tokenReads, 0);
  });
  test('purchase proof is sent with auth but cannot grant a local entitlement',
      () async {
    final client = BillingClient(
        endpoint: 'https://billing.example.test',
        tokenProvider: () async => 'private-id-token',
        transport: MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer private-id-token');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['action'], 'verify');
          expect(body['proof'], 'private-proof');
          expect(body.containsKey('tier'), isFalse);
          expect(body.containsKey('expires_at'), isFalse);
          return http.Response(
              jsonEncode({
                'entitlement': {'verification_version': 1},
                'activePurchase': true
              }),
              200);
        }));
    await client.verify(
        platform: 'google_play',
        productId: 'molokheya_plus_monthly',
        proof: 'private-proof');
  });
  test('inactive purchases and malformed responses cannot count as verified',
      () async {
    for (final body in [
      {'activePurchase': true},
      {
        'entitlement': {'verification_version': 1},
        'activePurchase': false
      }
    ]) {
      final client = BillingClient(
          endpoint: 'https://billing.example.test',
          tokenProvider: () async => 'token',
          transport:
              MockClient((_) async => http.Response(jsonEncode(body), 200)));
      await expectLater(
          client.verify(
              platform: 'app_store',
              productId: 'molokheya_plus_monthly',
              proof: '123'),
          throwsA(isA<BillingClientException>()));
    }
  });
  test('raw backend errors and private provider details stay out of UI errors',
      () async {
    final client = BillingClient(
        endpoint: 'https://billing.example.test',
        tokenProvider: () async => 'token',
        transport: MockClient((_) async =>
            http.Response(jsonEncode({'error': 'private proof SECRET'}), 503)));
    await expectLater(
        client.purchaseContext(),
        throwsA(isA<BillingClientException>()
            .having((e) => e.code, 'safe error', 'billing_unavailable')));
  });
  test('no signed-in token means no purchase request is sent', () async {
    var requests = 0;
    final client = BillingClient(
        endpoint: 'https://billing.example.test',
        tokenProvider: () async => null,
        transport: MockClient((_) async {
          requests++;
          return http.Response('{}', 200);
        }));
    await expectLater(
        client.purchaseContext(), throwsA(isA<BillingClientException>()));
    expect(requests, 0);
  });
  test('erase sends the token it is given, since the user is already gone',
      () async {
    final client = BillingClient(
        endpoint: 'https://billing.example.test',
        tokenProvider: () async => null,
        transport: MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer saved-token');
          expect((jsonDecode(request.body) as Map)['action'], 'erase');
          return http.Response(jsonEncode({'erased': true}), 200);
        }));
    await client.erase('saved-token');
  });
  test('erase reports anything but a confirmed erase as unavailable',
      () async {
    final client = BillingClient(
        endpoint: 'https://billing.example.test',
        tokenProvider: () async => null,
        transport: MockClient((_) async => http.Response('{}', 200)));
    await expectLater(client.erase('saved-token'),
        throwsA(isA<BillingClientException>()));
  });
}
