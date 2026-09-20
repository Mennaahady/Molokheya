import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/models/meal.dart';
import '../l10n/app_localizations.dart';
import 'category_labels.dart';

/// Wraps [child] with a hover-triggered preview popup showing the meal's
/// intro, prep/cook time, and servings — used on the planning screens
/// (meal picker, weekly plan) where browsing benefits from a quick look
/// before committing to a meal. A no-op on touch-only devices: [MouseRegion]
/// simply never fires without a mouse, so nothing needs special-casing.
class MealHoverPreview extends StatefulWidget {
  final Meal meal;
  final Widget child;

  const MealHoverPreview({super.key, required this.meal, required this.child});

  @override
  State<MealHoverPreview> createState() => _MealHoverPreviewState();
}

class _MealHoverPreviewState extends State<MealHoverPreview> {
  final OverlayPortalController _controller = OverlayPortalController();
  final LayerLink _link = LayerLink();
  Timer? _showTimer;

  @override
  void dispose() {
    _showTimer?.cancel();
    super.dispose();
  }

  void _scheduleShow() {
    _showTimer?.cancel();
    _showTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _controller.show();
    });
  }

  void _hide() {
    _showTimer?.cancel();
    if (_controller.isShowing) _controller.hide();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _scheduleShow(),
      onExit: (_) => _hide(),
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _controller,
          overlayChildBuilder: (context) => CompositedTransformFollower(
            link: _link,
            showWhenUnlinked: false,
            targetAnchor: Alignment.bottomCenter,
            followerAnchor: Alignment.topCenter,
            offset: const Offset(0, 10),
            child: _PreviewBubble(meal: widget.meal),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _PreviewBubble extends StatelessWidget {
  final Meal meal;

  const _PreviewBubble({required this.meal});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final colorScheme = Theme.of(context).colorScheme;
    final categoryColor = colorForMealCategory(meal.category);

    final intro = meal.description(languageCode).isNotEmpty
        ? meal.description(languageCode)
        : (meal.steps.isNotEmpty ? meal.steps.first.text(languageCode) : '');

    return Align(
      alignment: Alignment.topCenter,
      child: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        // The card colour, not the page colour. colorScheme.surface is what
        // the page behind this is painted with, so taking it made a floating
        // preview the same shade as its own background.
        color: Theme.of(context).cardTheme.color ?? colorScheme.surface,
        shadowColor: categoryColor.withValues(alpha: 0.35),
        child: Container(
          width: 260,
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: categoryColor.withValues(alpha: 0.15),
                    child: Icon(iconForMealCategory(meal.category), size: 15, color: categoryColor),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      meal.name(languageCode),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (intro.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  intro,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                '${l10n.prepTimeMinutes(meal.prepTimeMin)} · ${l10n.cookTimeMinutes(meal.cookTimeMin)} · '
                '${l10n.servingsLabel} ${meal.servingsDefault}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colorScheme.outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
