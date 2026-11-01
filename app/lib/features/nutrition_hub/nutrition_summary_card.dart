import 'package:flutter/material.dart';

import '../../data/models/nutrition_profile.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/format_nutrition_units.dart';
import '../../widgets/format_weight.dart';
import '../../widgets/nutrition_labels.dart';
import '../../widgets/shop_front.dart';

/// The dashboard's "at a glance" card — current weight, goal, and every
/// daily target, so a returning user sees their whole plan's basis without
/// opening Edit Profile.
class NutritionSummaryCard extends StatelessWidget {
  final NutritionProfile profile;

  const NutritionSummaryCard({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StickerCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatWeightKg(l10n, profile.currentWeightKg, decimals: 0),
                    style: Theme.of(context).textTheme.headlineSmall),
                Chip(
                  label: Text(nutritionGoalLabel(l10n, profile.goal)),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              activityLevelLabel(l10n, profile.activityLevel),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Text(
              l10n.dailyTargetsSectionTitle,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _target(context, l10n.dailyCalorieTargetLabel, '${profile.targets.calories.round()}')),
                Expanded(child: _target(context, l10n.proteinTargetLabel, formatGrams(l10n, '${profile.targets.proteinGrams.round()}'))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _target(context, l10n.carbTargetLabel, formatGrams(l10n, '${profile.targets.carbsGrams.round()}'))),
                Expanded(child: _target(context, l10n.fatTargetLabel, formatGrams(l10n, '${profile.targets.fatGrams.round()}'))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _target(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
