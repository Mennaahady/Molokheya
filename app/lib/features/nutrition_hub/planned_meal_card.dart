import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/nutrition/planned_nutrition_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/cooked_meal_entry.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/cooked_meal_repository.dart';
import '../../data/repositories/plan_repository.dart' show currentUidProvider;
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/format_nutrition_units.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/format_cost.dart';
import '../../widgets/format_quantity.dart';
import '../../widgets/mark_cooked_dialog.dart';
import '../../widgets/shop_front.dart';
import '../../core/router/push_once.dart';

/// One planned meal on the nutrition dashboard — unlike [PremiumMealCard] on
/// the plain Planner tab, this always shows the macros and portion actually
/// recommended for this user (see [plannedMealDetail]), since that's the
/// whole point of a personalized plan: not just "here's koshari" but "here's
/// 1.5 servings of koshari, which is 750 kcal / 45g protein for you".
class PlannedMealCard extends ConsumerWidget {
  final Meal meal;
  final double servings;

  /// "Pick something different" — null hides the button entirely (this
  /// card is also used in read-only contexts). Non-null replaces just this
  /// meal's slot; see reroll_meal_action.dart.
  final VoidCallback? onReroll;

  const PlannedMealCard({super.key, required this.meal, required this.servings, this.onReroll});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final categoryColor = colorForMealCategory(meal.category);
    final colorScheme = Theme.of(context).colorScheme;
    final detail = plannedMealDetail(meal: meal, servings: servings);
    final nutrition = detail.adjustedNutrition;
    final cost = detail.adjustedCost;
    final cookedEntries = ref.watch(cookedMealsProvider).valueOrNull ?? const <CookedMealEntry>[];
    final isCooked = cookedEntries.any((e) => e.mealId == meal.id);

    return FadeSlideIn(
      child: ShopCard(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.pushOnce('/meal/${meal.id}'),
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
                      child: Icon(iconForMealCategory(meal.category),
                          size: 16, color: categoryColor),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meal.name(languageCode),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${labelForMealCategory(l10n, meal.category)} · ${l10n.portionLabel} '
                            '${formatCookingQuantity(servings, Directionality.of(context))}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        isCooked ? Icons.check_circle : Icons.check_circle_outline,
                        color: isCooked ? AppTheme.secondaryGreen : colorScheme.onSurfaceVariant,
                      ),
                      tooltip: isCooked ? l10n.alreadyCookedLabel : l10n.markCookedCta,
                      onPressed: isCooked
                          ? null
                          : () async {
                              final uid = ref.read(currentUidProvider);
                              final entry =
                                  await ref.read(cookedMealRepositoryProvider).logCooked(uid, meal.id);
                              if (context.mounted) {
                                await MarkCookedDialog.show(context, entry.id);
                              }
                            },
                    ),
                    // Icon only. With its label this button took enough of
                    // the row that a three-word dish name wrapped to three
                    // lines; on its own row underneath it cost a band of
                    // vertical space on every card instead. The gold fill
                    // and the tooltip carry it without either.
                    if (onReroll != null)
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 18),
                        tooltip: l10n.changeMealCta,
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.accentGold,
                          foregroundColor: AppTheme.darkColor,
                          minimumSize: const Size(34, 34),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: onReroll,
                      ),
                    const SizedBox(width: 4),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left
                          : Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                if (nutrition != null) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _macro(context, '${nutrition.calories.round()}',
                          l10n.nutritionCalories),
                      _macro(context, formatGrams(l10n, '${nutrition.proteinGrams.round()}'),
                          l10n.nutritionProtein),
                      _macro(context, formatGrams(l10n, '${nutrition.carbsGrams.round()}'),
                          l10n.nutritionCarbs),
                      _macro(context, formatGrams(l10n, '${nutrition.fatGrams.round()}'),
                          l10n.nutritionFat),
                      if (cost != null)
                        _goldMacro(
                            context, formatCostEgp(l10n, cost.egp), l10n.costLabel),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Cost, the one figure Molokheya competes on, carried in a gold fill.
  ///
  /// Gold is a fill here and never the ink: #F4C542 on cream scores 1.54,
  /// which fails even the 3.0 floor for non-text, so gold lettering and
  /// gold hairlines are both off the table. Dark text on a gold block
  /// scores 8.48 and is the only way gold can carry emphasis on this
  /// surface.
  Widget _goldMacro(BuildContext context, String value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            gradient: AppTheme.goldSheen,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.darkColor,
                ),
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }

  Widget _macro(BuildContext context, String value, String label) {
    return Column(
      children: [
        Text(value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.greenText,
                )),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
