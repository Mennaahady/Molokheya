import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/nutrition/meal_rating_service.dart';
import '../../core/nutrition/personalized_weekly_plan_generator.dart';
import '../../core/nutrition/plan_kitchens.dart';
import '../../core/subscription/subscription_service.dart';
import '../../data/models/enums.dart';
import '../../data/models/nutrition_plan_generation_context.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/cuisine_labels.dart';

/// Settings, Molokheya+: which International Kitchens the generated weekly
/// plan may draw from. Egypt is always in and is not offered as a choice.
///
/// Hidden for Free accounts, whose planner is built by hand, and hidden when
/// there are no foreign dishes to choose, so the screen is unchanged if they
/// could not be read.
class PlanKitchensSection extends ConsumerWidget {
  const PlanKitchensSection({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, Cuisine cuisine, bool on) async {
    await ref.read(planKitchensProvider.notifier).setKitchen(cuisine, on: on);

    // A plan built before this change does not hold the new dishes, so offer
    // to build it again rather than doing it unasked: the week may already
    // be cooked from. Nothing to offer without a profile (the plan is then
    // hand-made) or without a saved week.
    final profile = ref.read(nutritionProfileProvider).valueOrNull;
    final plan = ref.read(weeklyPlanProvider).valueOrNull;
    if (profile == null || plan == null || plan.plannedMealIds.isEmpty) return;
    if (!context.mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final regenerate = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.planKitchensRegeneratePrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.planKitchensKeepCta),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.planKitchensRegenerateCta),
          ),
        ],
      ),
    );
    if (regenerate != true) return;

    final pool = buildPlanPool(
      egyptian: await ref.read(mealsProvider.future),
      world: await ref.read(worldMealsProvider.future),
      kitchens: ref.read(planKitchensProvider),
      ratingWeights: ref.read(mealRatingWeightsProvider),
    );
    final regenerated = generatePersonalizedWeeklyPlan(
      meals: pool.meals,
      profile: profile,
      mealRatingWeights: pool.weights,
    )
        .withGeneratedWeekStart(currentWeekStartId())
        .withGenerationContext(NutritionPlanGenerationContext.fromProfile(profile));
    await ref.read(planRepositoryProvider).save(ref.read(currentUidProvider), regenerated);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(isPremiumProvider);
    final hasWorldMeals = ref.watch(worldMealsProvider).valueOrNull?.isNotEmpty ?? false;
    if (!isPremium || !hasWorldMeals) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final chosen = ref.watch(planKitchensProvider);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.planKitchensTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          l10n.planKitchensSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        for (final cuisine in kitchenPickerOrder)
          if (cuisine != Cuisine.egyptian)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(flaggedCuisineLabel(l10n, cuisine)),
              value: chosen.contains(cuisine),
              onChanged: (on) => _toggle(context, ref, cuisine, on ?? false),
            ),
        const SizedBox(height: 32),
      ],
    );
  }
}
