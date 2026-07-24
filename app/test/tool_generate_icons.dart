// Resizes the real logo source image (assets/icon/icon.png — the actual
// file, not a code-drawn approximation) into the web favicon/PWA icon
// files. Android/iOS launcher icons are handled separately by
// `flutter_launcher_icons` (see flutter_launcher_icons.yaml), which also
// reads directly from assets/icon/icon.png.
//
// Not a real test — deliberately named without the `_test.dart` suffix so a
// plain `flutter test` run doesn't pick it up. Run explicitly:
//   flutter test test/tool_generate_icons.dart
//
// Requires `flutter test` (not `dart run`) because dart:ui image decoding
// and rendering needs the Flutter engine bindings that the test runner
// initializes.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> _loadSourceImage() async {
  final bytes = await File('assets/icon/icon.png').readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}

Future<void> _writeResized(ui.Image source, String path, int size, {double safeZoneScale = 1.0}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final drawSize = size * safeZoneScale;
  final inset = (size - drawSize) / 2;

  final srcRect = ui.Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble());
  final dstRect = ui.Rect.fromLTWH(inset, inset, drawSize, drawSize);
  canvas.drawImageRect(source, srcRect, dstRect, ui.Paint()..filterQuality = ui.FilterQuality.high);

  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  final bytes = byteData!.buffer.asUint8List();

  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes);
  // ignore: avoid_print
  print('Wrote $path (${bytes.length} bytes)');
}

void main() {
  test('generate web icon files from the real logo image', () async {
    final source = await _loadSourceImage();

    await _writeResized(source, 'web/favicon.png', 32);
    await _writeResized(source, 'web/icons/Icon-192.png', 192);
    await _writeResized(source, 'web/icons/Icon-512.png', 512);
    await _writeResized(source, 'web/icons/Icon-maskable-192.png', 192, safeZoneScale: 0.8);
    await _writeResized(source, 'web/icons/Icon-maskable-512.png', 512, safeZoneScale: 0.8);
  });
}
