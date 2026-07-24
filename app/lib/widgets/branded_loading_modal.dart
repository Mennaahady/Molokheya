import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'molokheya_logo.dart';

/// The app's own branded stand-in for a generic [AlertDialog] loading spinner
/// — used for every "we're doing real work, please wait" moment in the
/// nutrition flow (first-time plan generation, an edit that recalculates
/// targets, a progress entry that adapts the plan). A slowly rotating ring
/// in the brand's green/gold circles the logo rather than a plain
/// [CircularProgressIndicator], and the whole thing is wrapped so it can
/// never be dismissed by a back-button press or an outside tap while
/// real work is still in flight — the caller pops it explicitly once the
/// operation it's covering actually finishes.
class BrandedLoadingModal extends StatefulWidget {
  final String title;
  final String? subtitle;

  const BrandedLoadingModal({super.key, required this.title, this.subtitle});

  /// Shows this as a non-dismissible modal. Returns the [showDialog] future,
  /// which resolves once the caller pops it (typically right after the
  /// operation it covers completes) — callers don't await this directly for
  /// that reason, they just call it then separately pop when ready.
  static Future<void> show(BuildContext context, {required String title, String? subtitle}) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppTheme.darkColor.withValues(alpha: 0.45),
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: BrandedLoadingModal(title: title, subtitle: subtitle),
      ),
    );
  }

  @override
  State<BrandedLoadingModal> createState() => _BrandedLoadingModalState();
}

class _BrandedLoadingModalState extends State<BrandedLoadingModal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
      backgroundColor: colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 88,
              height: 88,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  RotationTransition(
                    turns: _controller,
                    child: CustomPaint(size: const Size(88, 88), painter: _SpinnerRingPainter()),
                  ),
                  const MolokheyaLogo(size: 60),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700, color: AppTheme.primaryGreen),
            ),
            if (widget.subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                widget.subtitle!,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A partial ring (not a full circle) so the rotation reads as motion
/// rather than a static donut — three brand-colored arcs at staggered
/// lengths, evoking a subtle "cooking" swirl rather than a stock spinner.
class _SpinnerRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 4);
    void arc(Color color, double startTurns, double sweepTurns) {
      canvas.drawArc(
        rect,
        startTurns * 2 * 3.14159265,
        sweepTurns * 2 * 3.14159265,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    arc(AppTheme.primaryGreen, 0.0, 0.28);
    arc(AppTheme.secondaryGreen, 0.36, 0.2);
    arc(AppTheme.accentGold, 0.66, 0.16);
  }

  @override
  bool shouldRepaint(covariant _SpinnerRingPainter oldDelegate) => false;
}
