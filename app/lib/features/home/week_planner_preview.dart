import 'package:flutter/material.dart';

import '../../core/services/home_recommendation_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/meal.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/day_labels.dart';

/// The "Your Week" preview: the next few planned meals as compact cards, or
/// an empty-state prompt to plan the week — both driven by real data from
/// [WeeklyPlan] (via [upcomingPlannedMeals]), never fake placeholders.
class WeekPlannerPreview extends StatelessWidget {
  final List<UpcomingPlannedMeal> upcoming;
  final Map<String, Meal> mealsById;
  final ValueChanged<Meal> onMealTap;
  final VoidCallback onViewPlanner;

  const WeekPlannerPreview({
    super.key,
    required this.upcoming,
    required this.mealsById,
    required this.onMealTap,
    required this.onViewPlanner,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (upcoming.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.yourWeekEmptyTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.yourWeekEmptySubtitle,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonal(onPressed: onViewPlanner, child: Text(l10n.yourWeekPlanCta)),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < upcoming.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _UpcomingMealTile(
                      item: upcoming[i],
                      meal: mealsById[upcoming[i].mealId],
                      onTap: onMealTap,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: onViewPlanner, child: Text(l10n.yourWeekViewPlannerCta)),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingMealTile extends StatelessWidget {
  final UpcomingPlannedMeal item;
  final Meal? meal;
  final ValueChanged<Meal> onTap;

  const _UpcomingMealTile({required this.item, required this.meal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final colorScheme = Theme.of(context).colorScheme;
    final currentMeal = meal;

    return Material(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(AppTheme.inputRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: currentMeal == null ? null : () => onTap(currentMeal),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                labelForDay(l10n, item.day),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppTheme.primaryGreen,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                currentMeal?.name(languageCode) ?? item.mealId,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
