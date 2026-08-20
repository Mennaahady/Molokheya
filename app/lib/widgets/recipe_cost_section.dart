import 'package:flutter/material.dart';

import '../data/models/meal.dart';
import '../l10n/app_localizations.dart';
import 'format_cost.dart';

/// The recipe screen's cost line — plain arithmetic display of
/// [Meal.costPerServing] scaled to the currently selected serving count.
/// Structural clone of RecipeNutritionSection, but scales by [servings]
/// directly (costPerServing is already the cost of ONE serving), not by
/// servings/meal.servingsDefault. Deliberately never gated behind
/// PremiumGuard — cost is a free-tier feature.
class RecipeCostSection extends StatelessWidget {
  final Meal meal;
  final num servings;

  const RecipeCostSection({super.key, required this.meal, required this.servings});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final base = meal.costPerServing;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.costSectionTitle, style: Theme.of(context).textTheme.titleMedium),
            if (base == null || !meal.costDataComplete)
              Text(
                l10n.costDataIncomplete,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              )
            else
              Text(
                formatCostEgp(base.scaledBy(servings).egp),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
          ],
        ),
      ),
    );
  }
}
