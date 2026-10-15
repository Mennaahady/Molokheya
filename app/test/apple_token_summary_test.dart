import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/services/auth_service.dart';

String _jwt(Map<String, Object?> claims) {
  String b64(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${b64({'alg': 'RS256'})}.${b64(claims)}.signature';
}

void main() {
  final now = DateTime.utc(2026, 10, 15, 12);
  final exp = now.add(const Duration(minutes: 9)).millisecondsSinceEpoch ~/ 1000;

  test('reports audience, issuer, nonce match and time left, never the token', () {
    final token = _jwt({
      'aud': 'com.molokheya.app',
      'iss': 'https://appleid.apple.com',
      'nonce': 'abc123',
      'exp': exp,
    });
    final summary = appleTokenSummary(token, 'abc123', now: now);

    expect(summary, contains('aud com.molokheya.app'));
    expect(summary, contains('iss https://appleid.apple.com'));
    expect(summary, contains('nonce matches'));
    expect(summary, contains('expires in 9 min'));
    expect(summary, isNot(contains('signature')));
  });

  test('says when the nonce differs', () {
    final token = _jwt({'aud': 'x', 'iss': 'y', 'nonce': 'other', 'exp': exp});
    expect(appleTokenSummary(token, 'abc123', now: now), contains('nonce differs'));
  });

  test('copes with a missing or malformed token', () {
    expect(appleTokenSummary(null, 'n'), 'no identity token');
    expect(appleTokenSummary('', 'n'), 'no identity token');
    expect(appleTokenSummary('not-a-jwt', 'n'), 'identity token is not a JWT');
    expect(appleTokenSummary('a.%%%.c', 'n'), 'identity token could not be read');
  });

  test('the diagnostic prints exactly its message', () {
    expect(const AppleSignInDiagnostic('hello').toString(), 'hello');
  });
}
