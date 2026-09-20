import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'molokheya_logo.dart';

/// The one consistent way this app marks anything "+" — a small gold
/// circle with a plus glyph, never a plain colored "+" character (which
/// doesn't center reliably and reads inconsistently at different sizes).
/// Used standalone (sitting right after the "Molokheya" wordmark — see
/// e.g. home_screen.dart's header) or pinned to a logo's corner (see
/// [MolokheyaPlusIcon]).
class GoldPlusBadge extends StatelessWidget {
  final double size;

  const GoldPlusBadge({super.key, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      // The sheen, not flat gold, so every "+" in the app matches the one on
      // the Molokheya+ card. Dark on it holds 6.27:1 at worst.
      decoration: const BoxDecoration(gradient: AppTheme.goldSheen, shape: BoxShape.circle),
      child: Icon(Icons.add, size: size * 0.65, color: AppTheme.darkColor),
    );
  }
}

/// The icon-only "Molokheya+" mark: the app logo with [GoldPlusBadge]
/// pinned to its corner — for contexts that show the brand as an icon
/// without the "Molokheya" wordmark alongside it (the bottom-nav tab, a
/// current-plan card's leading icon).
class MolokheyaPlusIcon extends StatelessWidget {
  final double size;

  const MolokheyaPlusIcon({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    final badgeSize = size * 0.55;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        MolokheyaLogo(size: size),
        Positioned(
          right: -badgeSize * 0.3,
          bottom: -badgeSize * 0.3,
          child: GoldPlusBadge(size: badgeSize),
        ),
      ],
    );
  }
}
