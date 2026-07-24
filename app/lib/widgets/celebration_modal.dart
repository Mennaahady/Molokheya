import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';

/// A tasteful, one-time positive-milestone card — shown after logging
/// progress that moves the user meaningfully toward their goal (see
/// progress_service.dart for what counts as "meaningful"). Deliberately
/// understated: a small burst of brand-colored dots behind a single icon,
/// not a full-screen confetti cannon, and always dismissible by the user
/// rather than timing itself out — this is a nice moment, not an
/// interruption to rush past.
class CelebrationModal extends StatelessWidget {
  final String title;
  final String message;

  const CelebrationModal({super.key, required this.title, required this.message});

  static Future<void> show(BuildContext context, {required String title, required String message}) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => CelebrationModal(title: title, message: message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
      backgroundColor: colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(size: const Size(96, 96), painter: _ConfettiBurstPainter()),
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.accentGold.withValues(alpha: 0.18),
                    ),
                    child: const Icon(Icons.favorite, color: AppTheme.primaryGreen, size: 28),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700, color: AppTheme.primaryGreen),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.celebrationDismissCta),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small ring of colored dots at varying distance/size from center —
/// evokes confetti without an actual particle-physics animation. Static
/// (no repaint), matching [MolokheyaTexture]'s existing seeded-Random
/// approach for decorative dots elsewhere in the app.
class _ConfettiBurstPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final random = Random(3);
    const colors = [AppTheme.accentGold, AppTheme.secondaryGreen, AppTheme.primaryGreen, AppTheme.flagRed];
    for (var i = 0; i < 14; i++) {
      final angle = (i / 14) * 2 * pi + random.nextDouble() * 0.3;
      final distance = size.width * (0.32 + random.nextDouble() * 0.16);
      final dx = center.dx + cos(angle) * distance;
      final dy = center.dy + sin(angle) * distance;
      final radius = 2.5 + random.nextDouble() * 3;
      canvas.drawCircle(Offset(dx, dy), radius, Paint()..color = colors[i % colors.length].withValues(alpha: 0.75));
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiBurstPainter oldDelegate) => false;
}
