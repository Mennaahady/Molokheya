import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/models/enums.dart';

/// Rasterizes a dish illustration to PNG bytes without needing a widget
/// tree — used by test/tool_preview_illustrations.dart to check the
/// drawings visually. Not used at app runtime.
Future<Uint8List> renderDishIllustrationPng({
  required String mealId,
  required MealCategory category,
  required int size,
  Color background = const Color(0xFFF5F0E4),
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()), Paint()..color = background);
  final painter = _paintersByMealId[mealId]?.call() ?? _fallbackForCategory(category);
  painter.paint(canvas, Size(size.toDouble(), size.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

/// A small cartoon-style illustration for a specific dish. Only the
/// featured-meals slider's curated list (see featured_meals_slider.dart)
/// has a hand-drawn match here — anything else falls back to a generic
/// per-category illustration so this doesn't break if the curated list
/// grows before a matching painter is added. Same no-photography approach
/// as [MolokheyaLogo]: flat vector shapes, no licensing concerns.
class DishIllustration extends StatelessWidget {
  final String mealId;
  final MealCategory category;
  final double size;

  const DishIllustration({
    super.key,
    required this.mealId,
    required this.category,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    final painter = _paintersByMealId[mealId]?.call() ?? _fallbackForCategory(category);
    return SizedBox(width: size, height: size, child: CustomPaint(painter: painter));
  }
}

final Map<String, CustomPainter Function()> _paintersByMealId = {
  'koshari': () => _KoshariPainter(),
  'molokhia_chicken': () => _MolokhiaPainter(),
  'ful_medames': () => _FulMedamesPainter(),
  'sayadeya': () => _SayadeyaPainter(),
  'taameya': () => _TaameyaPainter(),
  'hawawshi': () => _HawawshiPainter(),
  'salata_baladi': () => _SaladPainter(),
  'shorbet_ads': () => _SoupPainter(),
  'om_ali': () => _OmAliPainter(),
  'basbousa': () => _DessertWedgePainter(),
};

CustomPainter _fallbackForCategory(MealCategory category) => switch (category) {
      MealCategory.breakfast => _BreakfastPainter(),
      MealCategory.mainDish => _MainDishPainter(),
      MealCategory.side => _SaladPainter(),
      MealCategory.soupStew => _SoupPainter(),
      MealCategory.dessert => _DessertWedgePainter(),
    };

void _plateBase(Canvas canvas, Size size) {
  final rect = Rect.fromCenter(
    center: Offset(size.width * 0.5, size.height * 0.55),
    width: size.width * 0.9,
    height: size.height * 0.68,
  );
  canvas.drawOval(rect, Paint()..color = const Color(0xFFF5F0E4));
  canvas.drawOval(
    rect,
    Paint()
      ..color = const Color(0xFFD8CBB0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012,
  );
}

Path _bowlPath(Size size) {
  final w = size.width, h = size.height;
  return Path()
    ..moveTo(w * 0.16, h * 0.4)
    ..quadraticBezierTo(w * 0.11, h * 0.7, w * 0.3, h * 0.8)
    ..quadraticBezierTo(w * 0.5, h * 0.87, w * 0.7, h * 0.8)
    ..quadraticBezierTo(w * 0.89, h * 0.7, w * 0.84, h * 0.4)
    ..close();
}

// ---- Featured-meal-specific illustrations ----

class _KoshariPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _plateBase(canvas, size);
    final mound = Rect.fromCenter(center: Offset(w * 0.5, h * 0.58), width: w * 0.62, height: h * 0.38);
    canvas.drawOval(mound, Paint()..color = const Color(0xFFF0E0B8));
    final random = Random(21);
    for (var i = 0; i < 20; i++) {
      final dx = mound.left + random.nextDouble() * mound.width;
      final dy = mound.top + mound.height * 0.35 + random.nextDouble() * mound.height * 0.6;
      canvas.drawCircle(Offset(dx, dy), w * 0.012, Paint()..color = const Color(0xFF5A3A22));
    }
    final sauce = Path()
      ..moveTo(w * 0.3, h * 0.42)
      ..quadraticBezierTo(w * 0.5, h * 0.28, w * 0.7, h * 0.42)
      ..quadraticBezierTo(w * 0.58, h * 0.52, w * 0.5, h * 0.5)
      ..quadraticBezierTo(w * 0.42, h * 0.52, w * 0.3, h * 0.42)
      ..close();
    canvas.drawPath(sauce, Paint()..color = const Color(0xFFC1440E));
    final onionPaint = Paint()
      ..color = const Color(0xFFD9A441)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.014
      ..strokeCap = StrokeCap.round;
    for (final dx in [0.4, 0.5, 0.6]) {
      final p = Path()
        ..moveTo(w * dx - w * 0.03, h * 0.66)
        ..quadraticBezierTo(w * dx, h * 0.61, w * dx + w * 0.03, h * 0.67);
      canvas.drawPath(p, onionPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _KoshariPainter oldDelegate) => false;
}

class _MolokhiaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.8, h * 0.66), width: w * 0.34, height: h * 0.24),
      Paint()..color = const Color(0xFFF8F0DC),
    );
    final bowl = _bowlPath(size);
    canvas.drawPath(bowl, Paint()..color = const Color(0xFFF5F0E4));
    canvas.drawPath(
      bowl,
      Paint()
        ..color = const Color(0xFFD8CBB0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.015,
    );
    final soupRect = Rect.fromCenter(center: Offset(w * 0.44, h * 0.4), width: w * 0.56, height: h * 0.16);
    canvas.drawOval(
      soupRect,
      Paint()
        ..shader = ui.Gradient.radial(
          soupRect.center,
          soupRect.width / 2,
          [const Color(0xFF3A7A3C), const Color(0xFF163D18)],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _MolokhiaPainter oldDelegate) => false;
}

class _FulMedamesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bowl = _bowlPath(size);
    canvas.drawPath(bowl, Paint()..color = const Color(0xFFF5F0E4));
    canvas.drawPath(
      bowl,
      Paint()
        ..color = const Color(0xFFD8CBB0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.015,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.55), width: w * 0.56, height: h * 0.32),
      Paint()..color = const Color(0xFF6B3F2A),
    );
    final oilPaint = Paint()
      ..color = const Color(0xFFE0A83B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.012
      ..strokeCap = StrokeCap.round;
    final oil = Path()
      ..moveTo(w * 0.34, h * 0.48)
      ..quadraticBezierTo(w * 0.5, h * 0.56, w * 0.66, h * 0.48);
    canvas.drawPath(oil, oilPaint);
    final random = Random(5);
    for (var i = 0; i < 5; i++) {
      final dx = w * 0.36 + random.nextDouble() * w * 0.28;
      final dy = h * 0.5 + random.nextDouble() * h * 0.16;
      canvas.drawRect(
        Rect.fromCenter(center: Offset(dx, dy), width: w * 0.035, height: w * 0.035),
        Paint()..color = const Color(0xFFCE1126),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FulMedamesPainter oldDelegate) => false;
}

class _SayadeyaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _plateBase(canvas, size);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.58), width: w * 0.6, height: h * 0.36),
      Paint()..color = const Color(0xFFD9A441),
    );
    final fish = Path()
      ..moveTo(w * 0.32, h * 0.5)
      ..quadraticBezierTo(w * 0.5, h * 0.36, w * 0.68, h * 0.48)
      ..quadraticBezierTo(w * 0.5, h * 0.6, w * 0.32, h * 0.5)
      ..close();
    canvas.drawPath(fish, Paint()..color = const Color(0xFFB0A480));
    final tail = Path()
      ..moveTo(w * 0.68, h * 0.48)
      ..lineTo(w * 0.78, h * 0.4)
      ..lineTo(w * 0.76, h * 0.52)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFFB0A480));
    canvas.drawCircle(Offset(w * 0.4, h * 0.47), w * 0.015, Paint()..color = const Color(0xFF4A4438));
  }

  @override
  bool shouldRepaint(covariant _SayadeyaPainter oldDelegate) => false;
}

class _TaameyaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _plateBase(canvas, size);
    final centers = [
      Offset(w * 0.38, h * 0.52),
      Offset(w * 0.6, h * 0.48),
      Offset(w * 0.5, h * 0.68),
    ];
    for (final c in centers) {
      canvas.drawOval(
        Rect.fromCenter(center: c, width: w * 0.28, height: w * 0.22),
        Paint()..color = const Color(0xFF5B7B29),
      );
      canvas.drawOval(
        Rect.fromCenter(center: c, width: w * 0.28, height: w * 0.22),
        Paint()
          ..color = const Color(0xFF3E5A1D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.012,
      );
    }
    final random = Random(13);
    for (var i = 0; i < 10; i++) {
      final c = centers[i % centers.length];
      final dx = c.dx - w * 0.1 + random.nextDouble() * w * 0.2;
      final dy = c.dy - w * 0.08 + random.nextDouble() * w * 0.16;
      canvas.drawCircle(Offset(dx, dy), w * 0.006, Paint()..color = const Color(0xFFFFF3D6));
    }
  }

  @override
  bool shouldRepaint(covariant _TaameyaPainter oldDelegate) => false;
}

class _HawawshiPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _plateBase(canvas, size);
    final bread = Rect.fromCenter(center: Offset(w * 0.5, h * 0.55), width: w * 0.64, height: h * 0.4);
    canvas.drawOval(bread, Paint()..color = const Color(0xFFC98A3B));
    canvas.drawOval(
      bread,
      Paint()
        ..color = const Color(0xFF9C6B24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014,
    );
    final wedge = Path()
      ..moveTo(w * 0.5, h * 0.55)
      ..lineTo(w * 0.78, h * 0.42)
      ..arcTo(bread, -0.5, 0.9, false)
      ..close();
    canvas.drawPath(wedge, Paint()..color = const Color(0xFF6B3F2A));
  }

  @override
  bool shouldRepaint(covariant _HawawshiPainter oldDelegate) => false;
}

class _OmAliPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final dish = Rect.fromCenter(center: Offset(w * 0.5, h * 0.56), width: w * 0.72, height: h * 0.46);
    canvas.drawOval(dish, Paint()..color = const Color(0xFFE8C77E));
    canvas.drawOval(
      dish,
      Paint()
        ..color = const Color(0xFFB08D57)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014,
    );
    final random = Random(17);
    for (var i = 0; i < 12; i++) {
      final dx = dish.left + w * 0.1 + random.nextDouble() * dish.width * 0.8;
      final dy = dish.top + h * 0.06 + random.nextDouble() * dish.height * 0.7;
      final isNut = i % 3 == 0;
      canvas.drawCircle(
        Offset(dx, dy),
        isNut ? w * 0.018 : w * 0.03,
        Paint()..color = isNut ? const Color(0xFF8B5A2B) : const Color(0xFFC98A3B).withValues(alpha: 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OmAliPainter oldDelegate) => false;
}

// ---- Category fallbacks (used only if a meal id has no specific painter) ----

class _BreakfastPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _plateBase(canvas, size);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.56), width: w * 0.5, height: h * 0.32),
      Paint()..color = const Color(0xFFFFFDF5),
    );
    canvas.drawCircle(Offset(w * 0.5, h * 0.56), w * 0.13, Paint()..color = const Color(0xFFFFC94A));
  }

  @override
  bool shouldRepaint(covariant _BreakfastPainter oldDelegate) => false;
}

class _MainDishPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _plateBase(canvas, size);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.36, h * 0.55), width: w * 0.4, height: h * 0.34),
      Paint()..color = const Color(0xFFFFF8E1),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.66, h * 0.58), width: w * 0.32, height: h * 0.26),
      Paint()..color = const Color(0xFFA0522D),
    );
  }

  @override
  bool shouldRepaint(covariant _MainDishPainter oldDelegate) => false;
}

class _SaladPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _plateBase(canvas, size);
    final random = Random(9);
    for (var i = 0; i < 18; i++) {
      final dx = w * 0.28 + random.nextDouble() * w * 0.44;
      final dy = h * 0.4 + random.nextDouble() * h * 0.34;
      final variant = i % 3;
      final color = switch (variant) {
        0 => const Color(0xFFCE1126),
        1 => const Color(0xFF1E8449),
        _ => const Color(0xFFFFF3D6),
      };
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(random.nextDouble() * pi);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: w * 0.05, height: w * 0.05),
        Paint()..color = color,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SaladPainter oldDelegate) => false;
}

class _SoupPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bowl = _bowlPath(size);
    canvas.drawPath(bowl, Paint()..color = const Color(0xFFF5F0E4));
    canvas.drawPath(
      bowl,
      Paint()
        ..color = const Color(0xFFD8CBB0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018,
    );
    final broth = Rect.fromCenter(center: Offset(w * 0.5, h * 0.42), width: w * 0.6, height: h * 0.14);
    canvas.drawOval(broth, Paint()..color = const Color(0xFFE8A33D));

    final steamPaint = Paint()
      ..color = const Color(0xFFB0B0B0).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.015
      ..strokeCap = StrokeCap.round;
    for (final dx in [0.38, 0.5, 0.62]) {
      final path = Path()
        ..moveTo(w * dx, h * 0.3)
        ..quadraticBezierTo(w * (dx - 0.05), h * 0.2, w * dx, h * 0.1);
      canvas.drawPath(path, steamPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SoupPainter oldDelegate) => false;
}

class _DessertWedgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    _plateBase(canvas, size);
    final wedge = Path()
      ..moveTo(w * 0.32, h * 0.72)
      ..lineTo(w * 0.68, h * 0.72)
      ..lineTo(w * 0.54, h * 0.36)
      ..lineTo(w * 0.46, h * 0.36)
      ..close();
    canvas.drawPath(wedge, Paint()..color = const Color(0xFFD4A24C));
    canvas.drawPath(
      wedge,
      Paint()
        ..color = const Color(0xFF9C6B24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.01,
    );
    final drizzle = Path()
      ..moveTo(w * 0.36, h * 0.5)
      ..quadraticBezierTo(w * 0.45, h * 0.42, w * 0.5, h * 0.5)
      ..quadraticBezierTo(w * 0.55, h * 0.58, w * 0.64, h * 0.48);
    canvas.drawPath(
      drizzle,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DessertWedgePainter oldDelegate) => false;
}
