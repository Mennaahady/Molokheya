import 'package:flutter/material.dart';

import '../data/models/meal.dart';
import '../l10n/app_localizations.dart';
import 'cost_figure.dart';
import 'shop_front.dart';

/// The recipe screen's cost card. Plain arithmetic display of
/// [Meal.costPerServing] scaled to the currently selected serving count.
/// Scales by [servings] directly (costPerServing is already the cost of
/// ONE serving), not by servings/meal.servingsDefault, which is where it
/// parts company with RecipeNutritionSection's otherwise identical shape.
/// Deliberately never gated behind PremiumGuard: cost is a free-tier
/// feature, and the one the market study says carries the product.
///
/// Presented as a figure rather than a label/value row. Cost is the thing
/// no competing Egyptian recipe app publishes, so on the recipe page it
/// gets the weight of a headline number with its heading above it, not the
/// weight of one more spec in a list.
class RecipeCostSection extends StatelessWidget {
  final Meal meal;
  final num servings;

  const RecipeCostSection({super.key, required this.meal, required this.servings});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final base = meal.costPerServing;
    final hasCost = base != null && meal.costDataComplete;

    return StickerCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.costSectionTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            if (!hasCost)
              Text(
                l10n.costDataIncomplete,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              )
            else
              CostFigure(
                egp: base.scaledBy(servings).egp,
                size: CostFigureSize.hero,
                alignment: CrossAxisAlignment.start,
                // "For your serving" rather than "per serving": this
                // figure tracks the stepper, so it is only a per-serving
                // number when the stepper sits at one. The heading above
                // already says the whole card is an estimate.
                caption: l10n.costForYourServing,
              ),
          ],
        ),
      ),
    );
  }
}
