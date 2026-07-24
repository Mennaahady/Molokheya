import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Rasterizes the texture over a papyrus-colored background to PNG bytes —
/// used by test/tool_preview_illustrations.dart-style scripts to check the
/// pattern visually. Not used at app runtime.
Future<Uint8List> renderPapyrusTexturePreviewPng({required int size}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final s = Size(size.toDouble(), size.toDouble());
  canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFFFF9EC));
  _PapyrusTexturePainter().paint(canvas, s);
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

/// A visible, ornamental repeating pattern for the light papyrus/beige
/// background used across the main app screens — small 4-pointed star
/// motifs (the kind seen in Egyptian/Islamic geometric textile and tile
/// work) cycling through the brand's green/gold/blue, staggered like brick
/// coursing with slight per-cell rotation so it reads as hand-set rather
/// than a mechanical grid. Deliberately more present than a faint scatter —
/// this is the thing that's supposed to make the beige feel themed instead
/// of flat.
class PapyrusTexture extends StatelessWidget {
  const PapyrusTexture({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(painter: _PapyrusTexturePainter(), size: Size.infinite),
    );
  }
}

const List<Color> _motifColors = [
  Color(0xFF1E8449), // molokheya green
  Color(0xFFC08A2E), // antique gold
  Color(0xFF1C6EA4), // Nile blue
];

Path _fourPointStar(double outerRadius, double innerRadius) {
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final angle = (pi / 4) * i - pi / 2;
    final r = i.isEven ? outerRadius : innerRadius;
    final point = Offset(r * cos(angle), r * sin(angle));
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  path.close();
  return path;
}

class _PapyrusTexturePainter extends CustomPainter {
  static const double _spacing = 58;
  static const double _outerRadius = 10;
  static const double _innerRadius = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(11);
    final star = _fourPointStar(_outerRadius, _innerRadius);
    var row = 0;
    for (double y = -_spacing; y < size.height + _spacing; y += _spacing) {
      final rowOffset = row.isOdd ? _spacing / 2 : 0.0;
      var col = 0;
      for (double x = -_spacing + rowOffset; x < size.width + _spacing; x += _spacing) {
        final color = _motifColors[(row + col) % _motifColors.length];
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(random.nextDouble() * 0.5 - 0.25);
        canvas.drawPath(star, Paint()..color = color.withValues(alpha: 0.16));
        canvas.restore();
        col++;
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(covariant _PapyrusTexturePainter oldDelegate) => false;
}
