import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/nutrition/eaten_nutrition_service.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/repositories/cooked_meal_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/format_nutrition_units.dart';
import '../../widgets/shop_front.dart';
import '../../core/router/push_once.dart';

/// "Eaten today" on the nutrition hub: the calories of the portions the
/// person has logged, against their daily target, and the way in to log
/// another.
///
/// Framed neutrally, like the planned-versus-target summary: a figure and a
/// bar, no verdict. It counts only logged portions, never meals marked as
/// cooked, so a day's total is what was eaten and not what was made.
class EatenTodayCard extends ConsumerWidget {
  final NutritionProfile profile;

  const EatenTodayCard({super.key, required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final entries = ref.watch(cookedMealsProvider).valueOrNull ?? const [];
    final meals = ref.watch(allMealsProvider).valueOrNull ?? const <Meal>[];
    final totals = eatenNutritionForDay(
      entries: entries,
      day: DateTime.now(),
      mealsById: {for (final m in meals) m.id: m},
    );
    final target = profile.targets.calories;
    final nothingYet = totals.mealCount == 0 && !totals.hasIncompleteData;

    return ShopCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(l10n.eatenTodayTitle, style: theme.textTheme.titleSmall)),
                TextButton.icon(
                  onPressed: () => context.pushOnce('/log-meal'),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.logMealCta),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (nothingYet)
              Text(
                l10n.eatenTodayNothing,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              )
            else ...[
              Text(
                l10n.eatenTodayOfTarget(
                  formatKcal(l10n, totals.calories.round().toString()),
                  formatKcal(l10n, target.round().toString()),
                ),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: target > 0 ? (totals.calories / target).clamp(0.0, 1.0) : 0,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              if (totals.hasIncompleteData) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.eatenTodayPartial,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
