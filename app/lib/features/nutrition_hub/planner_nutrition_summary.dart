import 'package:flutter/material.dart';

import '../../core/nutrition/planned_nutrition_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/meal.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/models/weekly_plan.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/format_nutrition_units.dart';
import 'planned_meal_card.dart';
import '../../widgets/shop_front.dart';

/// The dashboard's "weekly plan" section: browse any of the 7 days (day
/// chips), see that day's planned-vs-target nutrition totals, and the
/// actual meal cards for that day — one widget owns the day-selection state
/// so the totals and the meal list underneath it never get out of sync.
/// Neutral framing throughout for the totals (Below/Near/Above target,
/// never "good"/"bad") — this is informational, not a verdict on what the
/// user chose to eat.
class PlannerNutritionSummary extends StatefulWidget {
  final WeeklyPlan plan;
  final Map<String, Meal> mealsById;
  final NutritionTargets targets;

  /// "Pick something different" for one meal — null hides the button on
  /// every card. See reroll_meal_action.dart for what happens on tap.
  final void Function(String day, String mealId)? onReroll;

  const PlannerNutritionSummary({
    super.key,
    required this.plan,
    required this.mealsById,
    required this.targets,
    this.onReroll,
  });

  @override
  State<PlannerNutritionSummary> createState() => _PlannerNutritionSummaryState();
}

class _PlannerNutritionSummaryState extends State<PlannerNutritionSummary> {
  late String _selectedDay = weekDayOrder[DateTime.now().weekday % 7];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final totals = plannedNutritionForDay(
      plan: widget.plan,
      day: _selectedDay,
      mealsById: widget.mealsById,
    );

    return ShopCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.weeklyPlanTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final day in weekDayOrder) ...[
                    ChoiceChip(
                      label: Text(labelForDay(l10n, day)),
                      selected: _selectedDay == day,
                      onSelected: (_) => setState(() => _selectedDay = day),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            _metricRow(context, l10n.nutritionCalories, totals.calories, widget.targets.calories, formatKcal),
            _metricRow(context, l10n.nutritionProtein, totals.proteinGrams, widget.targets.proteinGrams, formatGrams),
            _metricRow(context, l10n.nutritionCarbs, totals.carbsGrams, widget.targets.carbsGrams, formatGrams),
            _metricRow(context, l10n.nutritionFat, totals.fatGrams, widget.targets.fatGrams, formatGrams),
            _metricRow(context, l10n.nutritionFiber, totals.fiberGrams, widget.targets.fiberGrams, formatGrams),
            if (totals.hasIncompleteData) ...[
              const SizedBox(height: 8),
              Text(
                l10n.nutritionDataIncomplete,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 4),
            for (final mealId in widget.plan.days[_selectedDay] ?? const <String>[])
              if (widget.mealsById[mealId] != null)
                PlannedMealCard(
                  meal: widget.mealsById[mealId]!,
                  servings: widget.plan.servingsFor(day: _selectedDay, mealId: mealId) ??
                      widget.mealsById[mealId]!.servingsDefault.toDouble(),
                  onReroll: widget.onReroll == null ? null : () => widget.onReroll!(_selectedDay, mealId),
                ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(AppLocalizations l10n, NutritionTargetStatus status) => switch (status) {
        NutritionTargetStatus.below => l10n.plannerTargetBelow,
        NutritionTargetStatus.near => l10n.plannerTargetNear,
        NutritionTargetStatus.above => l10n.plannerTargetAbove,
      };

  /// [format] rather than a unit string. The row used to build
  /// ' / ${target} $unit', and a space before a Latin unit is the
  /// whole RTL bug: Arabic rendered "kcal 1652 / 1588" on the
  /// premium home screen. A scanner looking for the literal ' kcal'
  /// cannot see it when the unit arrives in a variable, which is why
  /// this one outlived the pass that fixed the recipe table.
  Widget _metricRow(
    BuildContext context,
    String label,
    double planned,
    double target,
    String Function(AppLocalizations, String) format,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final status = statusForTarget(planned: planned, target: target);
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          RichText(
            text: TextSpan(
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface),
              children: [
                TextSpan(
                  text: '${planned.round()}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.greenText, fontSize: 16),
                ),
                TextSpan(text: ' / ${format(l10n, '${target.round()}')}'),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Chip(
            label: Text(_statusLabel(l10n, status), style: const TextStyle(fontSize: 11)),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: colorScheme.surfaceContainerHighest,
            side: BorderSide.none,
          ),
        ],
      ),
    );
  }
}
