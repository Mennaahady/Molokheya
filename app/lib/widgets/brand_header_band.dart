import 'package:flutter/material.dart';

import 'shop_front.dart';

/// The greeting block at the top of Home: the landing page's sign board, a
/// dark panel in a gold frame, holding the greeting and the search field.
class BrandHeaderBand extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  /// Accepted for source compatibility; the sign board has no flat edge.
  final bool flatBottom;

  const BrandHeaderBand({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 22),
    this.flatBottom = true,
  });

  @override
  Widget build(BuildContext context) {
    // The landing page's sign board: a dark panel in a gold frame with an ink
    // outline and a hard shadow, on the cream page. It replaces the green
    // gradient with the gold dot grid this band used to be.
    return SignBoardCard(
      margin: const EdgeInsets.fromLTRB(16, 16, 21, 21),
      padding: padding,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}
