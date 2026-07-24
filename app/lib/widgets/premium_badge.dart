import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'molokheya_logo.dart';

/// The small Molokheya+ marker used next to any premium-only entry point
/// (tab label, section header, settings row) — purely visual, reads no
/// subscription state itself, so it's safe to use anywhere without pulling
/// in Riverpod.
class PremiumBadge extends StatelessWidget {
  final double fontSize;

  const PremiumBadge({super.key, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        // Solid (not translucent) so this reads clearly on both light chips
        // and the dark subscription-screen hero — a tinted background looks
        // fine on light surfaces but loses contrast against dark ones.
        color: AppTheme.accentGold,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MolokheyaLogo(size: fontSize + 6),
          const SizedBox(width: 3),
          Text(
            '+',
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: AppTheme.darkColor),
          ),
        ],
      ),
    );
  }
}
