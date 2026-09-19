import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// The app's mark — a real image asset (assets/icon/icon.png), used
/// everywhere the logo appears: next to the app name in the Home app bar,
/// the splash screen, onboarding, and the auth gate. This is the actual
/// source file (also what `flutter_launcher_icons` reads to generate the
/// Android/iOS launcher icons, and what `tool_generate_icons.dart` resizes
/// for the web favicon/PWA icons) — not a hand-drawn approximation, so it
/// always matches exactly.
class MolokheyaLogo extends StatelessWidget {
  final double size;

  /// Draws the mark as the rounded square it actually is, with a soft
  /// drop shadow, instead of clipping it to a circle.
  ///
  /// This is the shape people already associate with the app: it's the
  /// launcher icon on their home screen and the mark on the link preview
  /// card when the site is shared. Circle-clipping made the in-app badge
  /// the only place the logo looked different. Used on the brand moments
  /// (onboarding, splash); small chrome like the app bar keeps the circle,
  /// where a squircle reads as a stray rounded rectangle.
  final bool rounded;

  const MolokheyaLogo({super.key, this.size = 96, this.rounded = false});

  @override
  Widget build(BuildContext context) {
    final image = Image.asset('assets/icon/icon.png', fit: BoxFit.cover);

    if (!rounded) {
      return SizedBox(
        width: size,
        height: size,
        child: ClipOval(child: image),
      );
    }

    // Corner radius as a fraction of the size, so the curve stays visually
    // identical whether the mark is 64px in a splash or 120px in onboarding.
    final radius = size * 0.23;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: size * 0.18,
            offset: Offset(0, size * 0.06),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: image,
      ),
    );
  }
}

/// Background treatment matching the website hero's `.hero-texture` +
/// `.hero-glow` exactly (see landing/index.html) — an even grid of tiny
/// gold dots plus a soft gold glow in the top-right corner. Meant as a
/// Positioned.fill overlay on top of a solid/gradient background — not a
/// standalone widget with its own size.
class MolokheyaTexture extends StatelessWidget {
  const MolokheyaTexture({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -220,
            right: -180,
            child: Container(
              width: 620,
              height: 620,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [AppTheme.accentGold.withValues(alpha: 0.16), Colors.transparent],
                ),
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
        ],
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  static const _spacing = 34.0;
  static const _dotRadius = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppTheme.accentGold.withValues(alpha: 0.09);
    for (var y = 0.0; y < size.height; y += _spacing) {
      for (var x = 0.0; x < size.width; x += _spacing) {
        canvas.drawCircle(Offset(x, y), _dotRadius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) => false;
}
