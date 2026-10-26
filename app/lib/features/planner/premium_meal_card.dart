import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/ingredient.dart';
import '../../data/models/meal.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/cost_figure.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/format_quantity.dart';
import '../../widgets/format_unit.dart';
import '../../widgets/shop_front.dart';

/// The Plus/premium planner row — a collapsed summary (name, time,
/// servings) that expands in place to the same ingredients + steps detail
/// as the full recipe page, so a subscriber can cook straight from the
/// weekly plan without leaving it. The Free plan keeps the plain name-only
/// row this replaces; see [PlannerScreen].
class PremiumMealCard extends StatefulWidget {
  final Meal meal;
  final Map<String, Ingredient> ingredientsById;

  /// Null for the app-managed premium plan (see [PlannerScreen]) — that
  /// plan isn't hand-edited, so there's nothing to remove a single meal
  /// from. Left in as a hook for any future context that reuses this card
  /// but does allow manual removal.
  final VoidCallback? onRemove;

  /// "Pick something different" — the app-managed plan's counterpart to
  /// [onRemove]: null for a manually-built plan (nothing to reroll
  /// against), non-null for the auto-managed one. See
  /// reroll_meal_action.dart.
  final VoidCallback? onReroll;

  const PremiumMealCard({
    super.key,
    required this.meal,
    required this.ingredientsById,
    this.onRemove,
    this.onReroll,
  });

  @override
  State<PremiumMealCard> createState() => _PremiumMealCardState();
}

class _PremiumMealCardState extends State<PremiumMealCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final meal = widget.meal;
    final categoryColor = colorForMealCategory(meal.category);
    final colorScheme = Theme.of(context).colorScheme;
    final cost = meal.costPerServing?.scaledBy(meal.servingsDefault);

    return FadeSlideIn(
      child: ShopCard(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
                child: Row(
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
                            '${l10n.prepTimeMinutes(meal.prepTimeMin)} · ${l10n.cookTimeMinutes(meal.cookTimeMin)} · '
                            // No-break space: on a narrow card the metadata
                            // line wrapped between "عدد الأفراد" and its
                            // number, leaving a lone "4" on the next line.
                            '${l10n.servingsLabel} ${meal.servingsDefault}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                          // Out of the grey run and onto its own line, the
                          // same move MealCard makes. Left uncaptioned on
                          // purpose: this is a whole-dish figure, like the
                          // planner's free rows and its weekly total, and
                          // the total card at the top of the screen labels
                          // that unit once for all of them rather than
                          // repeating "whole dishes" on every card.
                          if (cost != null && meal.costDataComplete) ...[
                            const SizedBox(height: 2),
                            CostFigure(
                              egp: cost.egp,
                              alignment: CrossAxisAlignment.start,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                        color: colorScheme.onSurfaceVariant),
                    if (widget.onReroll != null)
                      TextButton.icon(
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(l10n.changeMealCta),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          visualDensity: VisualDensity.compact,
                          minimumSize: Size.zero,
                        ),
                        onPressed: widget.onReroll,
                      ),
                    if (widget.onRemove != null)
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        tooltip: l10n.removeItem,
                        onPressed: widget.onRemove,
                      ),
                  ],
                ),
              ),
            ),
            if (_expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Text(
                      l10n.ingredientsHeading,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    for (final ref in meal.ingredients)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            const Icon(Icons.circle, size: 5),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.ingredientsById[ref.ingredientId]
                                        ?.name(languageCode) ??
                                    ref.ingredientId,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Text(
                              '${formatCookingQuantity(ref.quantity, Directionality.of(context))} ${localizedUnit(Localizations.localeOf(context).languageCode, ref.unit, ref.quantity)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.stepsHeading,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    for (final step in meal.steps)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor:
                                  AppTheme.primaryGreen.withValues(alpha: 0.15),
                              child: Text(
                                '${step.order}',
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.greenText,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(step.text(languageCode),
                                    style:
                                        Theme.of(context).textTheme.bodySmall)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => context.push('/meal/${meal.id}'),
                        child: Text(l10n.viewFullRecipeCta),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
