import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/models/meal.dart';
import '../l10n/app_localizations.dart';
import 'format_quantity.dart';

/// The recipe screen's nutrition-facts table — plain arithmetic display of
/// [Meal.nutritionPerServing] scaled to the currently selected serving
/// count, never a live recalculation or an AI estimate. Shows an
/// "awaiting review" note instead of numbers when the data is missing or
/// incomplete, per spec (never silently show a partial sum as final).
class RecipeNutritionSection extends StatelessWidget {
  final Meal meal;
  final num servings;

  const RecipeNutritionSection({super.key, required this.meal, required this.servings});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final base = meal.nutritionPerServing;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.nutritionSectionTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            if (base == null || !meal.nutritionDataComplete)
              Text(
                l10n.nutritionDataIncomplete,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              )
            else ...[
              Text(
                l10n.nutritionForYourServing,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Builder(builder: (context) {
                final scaled = base.scaledBy(servings);
                return Column(
                  children: [
                    _row(context, l10n.nutritionCalories, '${formatQuantity(scaled.calories)} kcal'),
                    _row(context, l10n.nutritionProtein, '${formatQuantity(scaled.proteinGrams)} g'),
                    _row(context, l10n.nutritionCarbs, '${formatQuantity(scaled.carbsGrams)} g'),
                    _row(context, l10n.nutritionFat, '${formatQuantity(scaled.fatGrams)} g'),
                    _row(context, l10n.nutritionSatFat, '${formatQuantity(scaled.satFatGrams)} g'),
                    _row(context, l10n.nutritionFiber, '${formatQuantity(scaled.fiberGrams)} g'),
                    _row(context, l10n.nutritionSugar, '${formatQuantity(scaled.sugarGrams)} g'),
                    _row(context, l10n.nutritionSodium, '${formatQuantity(scaled.sodiumMg)} mg'),
                  ],
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryGreen,
                  ),
            ),
          ],
        ),
      );
}
