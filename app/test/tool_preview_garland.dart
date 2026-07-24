// Temporary preview tool. Not a real test; run explicitly:
// flutter test test/tool_preview_garland.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/widgets/lantern_garland.dart';

void main() {
  test('render garland preview', () async {
    final bytes = await renderLanternGarlandPreviewPng(width: 400, height: 60);
    final file = File('preview_garland.png');
    await file.writeAsBytes(bytes);
    // ignore: avoid_print
    print('Wrote ${file.path}');
  });
}
