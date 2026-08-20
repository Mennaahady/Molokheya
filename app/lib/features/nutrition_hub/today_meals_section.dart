import 'package:flutter/material.dart';

import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';
import '../../l10n/app_localizations.dart';
import 'planned_meal_card.dart';

/// Always today, never day-switchable — that's what distinguishes this from
/// the "weekly plan" section below it, which lets the user browse every day.
class TodayMealsSection extends StatelessWidget {
  final WeeklyPlan plan;
  final Map<String, Meal> mealsById;

  /// "Pick something different" for one meal — null hides the button on
  /// every card (this section is also used read-only). See
  /// reroll_meal_action.dart for what actually happens on tap.
  final void Function(String day, String mealId)? onReroll;

  const TodayMealsSection({super.key, required this.plan, required this.mealsById, this.onReroll});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final today = weekDayOrder[DateTime.now().weekday % 7];
    final mealIds = plan.days[today] ?? const <String>[];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.todaysMealsTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (mealIds.isEmpty)
              Text(
                l10n.noMealsPlannedTodayMessage,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              )
            else
              for (final mealId in mealIds)
                if (mealsById[mealId] != null)
                  PlannedMealCard(
                    meal: mealsById[mealId]!,
                    servings: plan.servingsFor(day: today, mealId: mealId) ??
                        mealsById[mealId]!.servingsDefault.toDouble(),
                    onReroll: onReroll == null ? null : () => onReroll!(today, mealId),
                  ),
          ],
        ),
      ),
    );
  }
}
