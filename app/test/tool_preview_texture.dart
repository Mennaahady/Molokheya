// Temporary preview tool — renders the papyrus background texture to a PNG.
// Not a real test; run explicitly: flutter test test/tool_preview_texture.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/widgets/papyrus_texture.dart';

void main() {
  test('render texture preview', () async {
    final bytes = await renderPapyrusTexturePreviewPng(size: 320);
    final file = File('preview_texture.png');
    await file.writeAsBytes(bytes);
    // ignore: avoid_print
    print('Wrote ${file.path}');
  });
}
