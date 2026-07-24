import 'dart:math';

import 'package:flutter/material.dart';

/// The app's mark — a real image asset (assets/icon/icon.png), used
/// everywhere the logo appears: next to the app name in the Home app bar,
/// the splash screen, onboarding, and the auth gate. This is the actual
/// source file (also what `flutter_launcher_icons` reads to generate the
/// Android/iOS launcher icons, and what `tool_generate_icons.dart` resizes
/// for the web favicon/PWA icons) — not a hand-drawn approximation, so it
/// always matches exactly.
class MolokheyaLogo extends StatelessWidget {
  final double size;

  const MolokheyaLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      // The source file itself is a rounded square (used as-is for the
      // Android/iOS/web icon files); clipped to a circle here so the
      // in-app badge reads as a circular mark rather than showing the
      // square's corners.
      child: ClipOval(
        child: Image.asset('assets/icon/icon.png', fit: BoxFit.cover),
      ),
    );
  }
}

/// Subtle scattered rice-fleck + blue-tint texture, meant as a
/// Positioned.fill overlay on top of a solid/gradient background — not a
/// standalone widget with its own size.
class MolokheyaTexture extends StatelessWidget {
  const MolokheyaTexture({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(painter: _TexturePainter(), size: Size.infinite),
    );
  }
}

class _TexturePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(42);
    for (var i = 0; i < 70; i++) {
      final dx = random.nextDouble() * size.width;
      final dy = random.nextDouble() * size.height;
      final isBlue = i % 5 == 0;
      final color = isBlue
          ? const Color(0xFF1C6EA4).withValues(alpha: 0.05)
          : const Color(0xFFFFF3D6).withValues(alpha: 0.08);
      final radius = 3.0 + random.nextDouble() * 5.0;
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(random.nextDouble() * pi);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: radius * 2.4, height: radius),
        Paint()..color = color,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _TexturePainter oldDelegate) => false;
}
