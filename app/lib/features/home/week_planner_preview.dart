import 'package:flutter/material.dart';

import '../../core/services/home_recommendation_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/meal.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/shop_front.dart';

/// The "Your Week" preview: the next few planned days as a compact stacked
/// list — one meal each — or an empty-state prompt to plan the week. Both
/// are driven by real data from [WeeklyPlan] (via [upcomingPlannedMeals]),
/// never fake placeholders.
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
      return ShopCard(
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

    return ShopCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stacked, not three across. Three tiles side by side leave
            // each name about 70 logical pixels at 375 width — narrower
            // than the single word "Alexandrian", so names broke mid-word
            // into "Alexandria / n Oil Mol...". One per row gives a name
            // the full width of the card and it wraps between words.
            for (var i = 0; i < upcoming.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _UpcomingMealTile(
                item: upcoming[i],
                meal: mealsById[upcoming[i].mealId],
                onTap: onMealTap,
              ),
            ],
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // A fixed column for the day keeps the names left-aligned
              // with each other down the card. It is wide enough for the
              // longest English and Arabic day labels at this size.
              SizedBox(
                width: 76,
                child: Text(
                  labelForDay(l10n, item.day),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.greenText,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  currentMeal?.name(languageCode) ?? item.mealId,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
