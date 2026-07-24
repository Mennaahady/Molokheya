import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Rasterizes the garland (on the app's green gradient) to PNG bytes for
/// visual checking without running the app. Not used at app runtime.
Future<Uint8List> renderLanternGarlandPreviewPng({required int width, required int height}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = Size(width.toDouble(), height.toDouble());
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(width.toDouble(), 0), [
        const Color(0xFF2E7D32),
        const Color(0xFF1B1B1B),
      ]),
  );
  _LanternGarlandPainter().paint(canvas, size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

/// A row of small hanging lanterns strung along a line — the colorful
/// string-light decoration seen across Egyptian streets, especially for
/// Ramadan. Meant to sit in an AppBar's `bottom:` slot.
class LanternGarland extends StatelessWidget {
  final double height;

  const LanternGarland({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    // AppBar's `bottom:` slot only reads this widget's preferredSize to
    // decide how much space to reserve — it doesn't constrain the child to
    // that height, so this has to enforce its own size or it lays out at
    // unbounded height and crashes.
    return SizedBox(
      height: height,
      width: double.infinity,
      child: IgnorePointer(
        child: CustomPaint(painter: _LanternGarlandPainter(), size: Size.infinite),
      ),
    );
  }
}

const List<Color> _lanternColors = [
  Color(0xFFE0A83B), // gold
  Color(0xFFCE1126), // red
  Color(0xFF1C6EA4), // blue
  Color(0xFF2FA360), // green
  Color(0xFFB5335C), // berry
];

class _LanternGarlandPainter extends CustomPainter {
  static const double _spacing = 34;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final stringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final count = (w / _spacing).ceil() + 1;
    final anchors = [for (var i = 0; i <= count; i++) Offset(i * _spacing, h * 0.12)];

    final swagPath = Path()..moveTo(anchors.first.dx, anchors.first.dy);
    for (var i = 0; i < anchors.length - 1; i++) {
      final midX = (anchors[i].dx + anchors[i + 1].dx) / 2;
      swagPath.quadraticBezierTo(midX, h * 0.34, anchors[i + 1].dx, anchors[i + 1].dy);
    }
    canvas.drawPath(swagPath, stringPaint);

    final random = Random(4);
    for (var i = 0; i < count; i++) {
      final x = i * _spacing + _spacing / 2;
      if (x > w) continue;
      final color = _lanternColors[i % _lanternColors.length];
      final dropLength = h * 0.32 + random.nextDouble() * h * 0.12;
      final topY = h * 0.18;
      final center = Offset(x, topY + dropLength);

      canvas.drawLine(Offset(x, topY), center, stringPaint);
      _drawLantern(canvas, center, color, h * 0.17);
    }
  }

  void _drawLantern(Canvas canvas, Offset center, Color color, double r) {
    final cap = Rect.fromCenter(center: center - Offset(0, r * 1.1), width: r * 0.8, height: r * 0.45);
    canvas.drawRRect(
      RRect.fromRectAndRadius(cap, Radius.circular(r * 0.15)),
      Paint()..color = color.withValues(alpha: 0.9),
    );

    final body = Rect.fromCenter(center: center, width: r * 1.6, height: r * 1.8);
    canvas.drawRRect(RRect.fromRectAndRadius(body, Radius.circular(r * 0.5)), Paint()..color = color);

    canvas.drawOval(
      Rect.fromCenter(center: center - Offset(r * 0.3, r * 0.35), width: r * 0.5, height: r * 0.5),
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );

    final tip = Path()
      ..moveTo(center.dx - r * 0.3, center.dy + r * 0.9)
      ..lineTo(center.dx + r * 0.3, center.dy + r * 0.9)
      ..lineTo(center.dx, center.dy + r * 1.3)
      ..close();
    canvas.drawPath(tip, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LanternGarlandPainter oldDelegate) => false;
}
