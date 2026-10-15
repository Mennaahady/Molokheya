import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The assistant answers from assistant-worker/guide/app_guide.md. A guide
// that names a tab the app no longer has is worse than no guide, and a
// hand-kept description drifts silently (the app once showed a hardcoded
// version string for weeks after it went stale). So every LABEL and ROUTE
// line in the guide is checked against the real strings and router.

String _read(String path) => File(path).readAsStringSync();

void main() {
  final guide = _read('../assistant-worker/guide/app_guide.md');
  final en = jsonDecode(_read('lib/l10n/app_en.arb')) as Map<String, dynamic>;
  final ar = jsonDecode(_read('lib/l10n/app_ar.arb')) as Map<String, dynamic>;
  final router = _read('lib/core/router/app_router.dart');

  final labels = RegExp(r'^LABEL (\w+) = (.+) \| (.+)$', multiLine: true).allMatches(guide).toList();
  // A route line may be a markdown bullet ("- ROUTE /home").
  final routes = RegExp(r'^(?:- )?ROUTE (/\S*)$', multiLine: true).allMatches(guide).toList();

  test('the guide declares labels and routes', () {
    expect(labels, isNotEmpty);
    expect(routes, isNotEmpty);
  });

  test('every LABEL matches the app strings exactly, in both languages', () {
    for (final m in labels) {
      final key = m.group(1)!;
      expect(en[key], m.group(2)!.trim(), reason: 'English label for $key');
      expect(ar[key], m.group(3)!.trim(), reason: 'Arabic label for $key');
    }
  });

  test('every ROUTE exists in the router', () {
    for (final m in routes) {
      final path = m.group(1)!;
      expect(router.contains("path: '$path'"), isTrue, reason: 'route $path is not in app_router.dart');
    }
  });

  test('the guide never promises dish pictures or user-made recipes', () {
    final lower = guide.toLowerCase();
    expect(lower.contains('photo of the dish'), isFalse);
    expect(lower.contains('create your own recipe'), isFalse);
  });
}
