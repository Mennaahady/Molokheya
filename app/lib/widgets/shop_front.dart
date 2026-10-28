import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import 'chalk.dart';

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

/// Slides and fades a brand piece in once, when it first appears (the awning
/// drops in, the sign settles). Does nothing when the person has asked their
/// phone for reduced motion.
class ShopEntrance extends StatelessWidget {
  final Widget child;

  /// Where the piece starts, in pixels above or below its resting place
  /// (negative is up).
  final double slideY;

  /// Starting scale; 1.0 means the piece does not grow.
  final double scaleFrom;

  /// How long to wait before starting, so the pieces arrive in order.
  final Duration delay;
  final Duration duration;

  const ShopEntrance({
    super.key,
    required this.child,
    this.slideY = 0,
    this.scaleFrom = 1,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 520),
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final total = delay + duration;
    final start = total.inMilliseconds == 0 ? 0.0 : delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * slideY),
          child: Transform.scale(scale: scaleFrom + (1 - scaleFrom) * t, child: child),
        ),
      ),
    );
  }
}

/// A card in the shop-front sticker style: white, a dark outline and a hard
/// gold shadow down and to the right, the card the sign-in screen sits on. For
/// the one key block on a screen (a total, a summary, the account), never for
/// every row of a list, where the outline and shadow would turn a page of
/// recipes into noise.
class StickerCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Ink, like every card on the landing page. On the green gradient screens
  /// ink vanishes into the dark end of the gradient, so those pass
  /// [AppTheme.accentGold], the shadow the sign-in card already uses.
  final Color shadowColor;

  /// Space outside the card, like [Card.margin]. Zero by default.
  final EdgeInsetsGeometry margin;

  /// The fill. White unless a card needs a tint (the Plus plan card).
  final Color color;

  const StickerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.shadowColor = AppTheme.darkColor,
    this.margin = EdgeInsets.zero,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.alphaBlend(color, Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.darkColor, width: 3),
          boxShadow: [BoxShadow(color: shadowColor, offset: const Offset(5, 5))],
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// The app's everyday card in the landing page's style: white, a dark outline
/// and a small hard ink shadow, the way the dishes sit on the planner board
/// there. Replaces [Card] everywhere (same margin, colour and clip
/// parameters), so a list of recipes and a single total share one language.
/// [StickerCard] is the heavier version for the one key block on a screen.
class ShopCard extends StatelessWidget {
  final Widget? child;
  final Color color;
  final EdgeInsetsGeometry margin;
  final Clip clipBehavior;

  const ShopCard({
    super.key,
    this.child,
    this.color = Colors.white,
    this.margin = EdgeInsets.zero,
    this.clipBehavior = Clip.none,
  });

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(AppTheme.cardRadius));
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          // Opaque on purpose: a tint with alpha (the allergen banner's) would
          // let the hard shadow behind the card show through as a dark block.
          color: Color.alphaBlend(color, Colors.white),
          borderRadius: radius,
          border: Border.all(color: AppTheme.darkColor, width: 2),
          boxShadow: const [BoxShadow(color: AppTheme.darkColor, offset: Offset(3, 3))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius - 2),
          clipBehavior: clipBehavior == Clip.none ? Clip.hardEdge : clipBehavior,
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

/// The landing page's sign board as a card: a dark panel in a gold frame, an
/// ink outline around the frame and a hard ink shadow. It replaces the green
/// gradient with the dot grid that used to carry a screen's greeting (Home,
/// the paywall). Text inside is light; use [AppTheme.accentGold] for the
/// accent and cream or white for the rest.
class SignBoardCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  const SignBoardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 20),
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      // A chalkboard in a wooden frame, inked round the outside and with the
      // same hard shadow as the other cards: slate green, smudged with chalk
      // dust, and lettered in chalk (see ChalkText).
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.darkColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [BoxShadow(color: AppTheme.darkColor, offset: Offset(5, 5))],
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.woodLight, AppTheme.woodDark],
              ),
              borderRadius: BorderRadius.circular(21),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: const ChalkBoardPainter(),
                  child: Padding(padding: padding, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The page behind the full-screen brand screens (splash, sign-in, language):
/// cream, with the shop awning across the top edge exactly as the header has
/// it on every other screen, so the app opens in the same shop. [children]
/// sit on top; callers keep their own SafeArea.
class ShopBackdrop extends StatelessWidget {
  final List<Widget> children;

  const ShopBackdrop({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: AppTheme.surfaceLight)),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ShopEntrance(
              slideY: -26,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(height: inset, color: AppTheme.primaryGreen),
                  const AwningStripe(height: 26),
                ],
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}
