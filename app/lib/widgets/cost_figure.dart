import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import 'format_cost.dart';
import 'shop_front.dart';

/// The app's cost-per-serving treatment, in one place so every surface
/// that shows money shows it the same way.
///
/// Cost is the product's strongest free-tier hook — no competing Egyptian
/// recipe app publishes it — so it is typographically promoted rather than
/// set as one more grey fact in a metadata run. Green, heavier, and a step
/// up in size from the timings it sits next to.
///
/// The amount and its currency are held together with a non-breaking
/// space: at 375 width these lines run close to the edge and Flutter will
/// otherwise break at the last ordinary space it finds, stranding "EGP" on
/// a line of its own away from its number. Same fix as [metaLine], applied
/// to the figure itself so it travels with the widget instead of being
/// re-derived at each call site.
class CostFigure extends StatelessWidget {
  final double egp;

  /// Optional caption beside or under the amount, depending on [layout] —
  /// "per serving", "estimated". Kept grey and small so the number stays
  /// the thing you see first.
  final String? caption;

  /// [CostFigureSize.hero] for the meal detail card and the planner's
  /// weekly total, [compact] for list rows.
  final CostFigureSize size;

  /// [CostFigureLayout.stacked] puts the caption under the amount, which
  /// suits a figure that owns its own block. [CostFigureLayout.inline]
  /// sets it beside the amount instead, for dense list rows where a
  /// fourth line of text would push the row taller.
  final CostFigureLayout layout;

  /// Right-aligned by default, which is where it sits in a row; the meal
  /// detail card stacks it under a heading and wants start alignment.
  /// Ignored under [CostFigureLayout.inline].
  final CrossAxisAlignment alignment;

  /// Sets the amount on a [PriceSticker] instead of plain green type. For the
  /// recipe cards, where the price is the product's main selling point. Only
  /// meant for the inline layout of a card; the planner and the weekly total
  /// keep the plain figure.
  final bool sticker;

  const CostFigure({
    super.key,
    required this.egp,
    this.caption,
    this.size = CostFigureSize.compact,
    this.layout = CostFigureLayout.stacked,
    this.alignment = CrossAxisAlignment.end,
    this.sticker = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final amountStyle = switch (size) {
      CostFigureSize.hero => textTheme.headlineSmall,
      CostFigureSize.compact => textTheme.titleMedium,
    };

    final amountText = Text(
      // Non-breaking space between amount and currency.
      formatCostEgp(l10n, egp).replaceAll(' ', ' '),
      style: amountStyle?.copyWith(
        // greenText, not primaryGreen: #1E8449 scores 4.47 against the
        // cream background, just under the AA floor for small text, so
        // every green *word* in this app uses the darker text variant.
        // See AppTheme.greenText.
        color: AppTheme.greenText,
        fontWeight: FontWeight.w700,
        // Tabular figures so a column of these in the planner lines up
        // digit-for-digit instead of drifting.
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    // Dark type on the gold sticker: green text on gold would not clear AA.
    final amount = sticker
        ? PriceSticker(child: Text(amountText.data!, style: amountText.style?.copyWith(color: AppTheme.darkColor)))
        : amountText;

    if (caption == null) return amount;

    final captionText = Text(
      caption!,
      style: textTheme.labelSmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );

    return switch (layout) {
      CostFigureLayout.stacked => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: alignment,
          children: [amount, captionText],
        ),
      CostFigureLayout.inline => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            amount,
            const SizedBox(width: 5),
            // Shrinks before the amount does when the row runs out of
            // width: losing "per serving" is survivable, losing the
            // number is not.
            Flexible(child: captionText),
          ],
        ),
    };
  }
}

enum CostFigureSize { hero, compact }

enum CostFigureLayout { stacked, inline }
