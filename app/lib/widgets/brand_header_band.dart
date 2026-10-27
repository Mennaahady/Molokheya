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

  /// Square bottom corners, for a band with an awning hanging from its edge.
  /// The default, because [TexturedScaffold] hangs an awning from every band.
  final bool flatBottom;

  const BrandHeaderBand({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 24),
    this.flatBottom = true,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(flatBottom ? 0 : 26)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          // A heavy ink rule under the band, like the landing page's green
          // sections, which are cut off from the cream by a 4px ink line.
          border: Border(bottom: BorderSide(color: AppTheme.darkColor, width: 3)),
          gradient: AppTheme.brandGradientVertical,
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
