import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// The shop-front pieces of the brand, shared with the landing page: an
/// awning, a price sticker and a sign board. They are for brand moments (the
/// top of Home, sign-in, the paywall, a recipe's price), never for the dense
/// working screens, where thick outlines and tilted shapes would only make a
/// list harder to read.

/// A row of rounded tabs hanging from the top edge of whatever sits above it,
/// like the scalloped edge of a shop awning. Symmetric, so it reads the same in
/// Arabic and English.
///
/// The tabs are [color] and the gaps between them show the surface behind, so
/// green tabs hang from a green band over cream, and cream tabs hang from the
/// top of a green screen.
class AwningStripe extends StatelessWidget {
  final double height;
  final double tabWidth;
  final Color color;

  /// A solid band along the top edge that the tabs hang from. For an awning
  /// under a bar with rounded bottom corners (the app bar): the band fills the
  /// little notch the corners would otherwise leave beside the first and last
  /// tab. Zero (none) when the awning hangs from a square edge.
  final double topBand;

  const AwningStripe({
    super.key,
    this.height = 24,
    this.tabWidth = 28,
    this.color = AppTheme.primaryGreen,
    this.topBand = 0,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _AwningPainter(height: height, tabWidth: tabWidth, color: color, topBand: topBand),
        ),
      ),
    );
  }
}

class _AwningPainter extends CustomPainter {
  final double height;
  final double tabWidth;
  final Color color;
  final double topBand;

  _AwningPainter({required this.height, required this.tabWidth, required this.color, required this.topBand});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (topBand > 0) canvas.drawRect(Rect.fromLTWH(0, 0, size.width, topBand), paint);
    // Centre the pattern so a tab sits in the middle and the edges are
    // symmetric on any screen width.
    final pitch = tabWidth * 2;
    final centre = size.width / 2;
    final first = centre - tabWidth / 2 - pitch * ((centre - tabWidth / 2) / pitch).ceil();
    final radius = tabWidth / 2;
    for (var x = first; x < size.width; x += pitch) {
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x, math.max(0, height - radius))
        ..arcToPoint(
          Offset(x + tabWidth, math.max(0, height - radius)),
          radius: Radius.circular(radius),
          clockwise: false,
        )
        ..lineTo(x + tabWidth, 0)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_AwningPainter old) =>
      old.height != height || old.tabWidth != tabWidth || old.color != color || old.topBand != topBand;
}

/// A small gold price tag, tilted slightly, with the dark outline and hard
/// shadow the landing page uses for its stickers. Gold carries dark text (never
/// gold as type: see [AppTheme.goldSheen]). For one short line such as
/// "21 EGP".
class PriceSticker extends StatelessWidget {
  final Widget child;

  const PriceSticker({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.03,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.accentGold,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.darkColor, width: 1.5),
          boxShadow: const [BoxShadow(color: AppTheme.darkColor, offset: Offset(1.5, 1.5))],
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: AppTheme.darkColor, fontWeight: FontWeight.w700),
          child: child,
        ),
      ),
    );
  }
}

/// The dark sign board with a gold frame that holds the wordmark on the
/// landing page. For one short line of large type.
class ShopSign extends StatelessWidget {
  final String text;

  const ShopSign({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.accentGold,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.darkColor, width: 2),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.darkColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 30,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}
