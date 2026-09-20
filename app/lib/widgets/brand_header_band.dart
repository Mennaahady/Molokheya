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

  /// Resolves into the premium dark surface instead of the usual field,
  /// for the screens wrapped in [AppTheme.premiumDark].
  final bool premium;

  const BrandHeaderBand({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 24),
    this.premium = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          // The vertical variant, not the leaning one: this band's whole
          // top edge has to be exactly primaryGreen so the flat app bar
          // above continues into it with no seam.
          gradient: premium
              ? AppTheme.premiumGradientVertical
              : AppTheme.brandGradientVertical,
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
