import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/nutrition/planned_nutrition_service.dart';
import '../../data/models/meal.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/format_quantity.dart';

/// One planned meal on the nutrition dashboard — unlike [PremiumMealCard] on
/// the plain Planner tab, this always shows the macros and portion actually
/// recommended for this user (see [plannedMealDetail]), since that's the
/// whole point of a personalized plan: not just "here's koshari" but "here's
/// 1.5 servings of koshari, which is 750 kcal / 45g protein for you".
class PlannedMealCard extends StatelessWidget {
  final Meal meal;
  final double servings;

  const PlannedMealCard({super.key, required this.meal, required this.servings});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final categoryColor = colorForMealCategory(meal.category);
    final colorScheme = Theme.of(context).colorScheme;
    final detail = plannedMealDetail(meal: meal, servings: servings);
    final nutrition = detail.adjustedNutrition;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/meal/${meal.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: categoryColor.withValues(alpha: 0.15),
                    child: Icon(iconForMealCategory(meal.category), size: 16, color: categoryColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meal.name(languageCode),
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${labelForMealCategory(l10n, meal.category)} · ${l10n.portionLabel} '
                          '${formatQuantity(servings)}',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
                ],
              ),
              if (nutrition != null) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _macro(context, '${nutrition.calories.round()}', l10n.nutritionCalories),
                    _macro(context, '${nutrition.proteinGrams.round()}g', l10n.nutritionProtein),
                    _macro(context, '${nutrition.carbsGrams.round()}g', l10n.nutritionCarbs),
                    _macro(context, '${nutrition.fatGrams.round()}g', l10n.nutritionFat),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _macro(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
