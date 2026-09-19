import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'molokheya_logo.dart' show MolokheyaTexture;

/// A deep green header band with the brand's gold dot texture, used at the
/// top of a screen's content.
///
/// The app was cream everywhere with green only as a thin app bar, so it
/// read as a different product from the marketing site and the link
/// preview card, both of which are built on deep green fields with gold
/// accents. This puts that field back into the app itself.
///
/// Deliberately a band rather than a full green background: shopping
/// lists, planners and recipe steps are read for minutes at a time, and
/// light-on-dark body copy is harder going for that. Green frames the
/// screen, cream carries the content.
class BrandHeaderBand extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const BrandHeaderBand({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 24),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          // Vertical, not diagonal. A diagonal gradient's top edge runs
          // from primaryGreen to something darker across the width, so
          // nothing above it can match. Vertical means the whole top edge
          // is exactly primaryGreen, which a solid primaryGreen app bar
          // continues seamlessly, at any scroll position.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primaryGreen, AppTheme.darkColor],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: MolokheyaTexture()),
            Padding(
              padding: padding,
              child: SizedBox(width: double.infinity, child: child),
            ),
          ],
        ),
      ),
    );
  }
}
