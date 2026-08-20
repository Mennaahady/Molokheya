import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../data/models/cooked_meal_entry.dart';
import '../data/models/meal.dart';
import '../data/repositories/cooked_meal_repository.dart';
import '../data/repositories/favorites_repository.dart';
import '../data/repositories/plan_repository.dart' show currentUidProvider;
import '../l10n/app_localizations.dart';
import 'category_labels.dart';
import 'fade_slide_in.dart';
import 'format_cost.dart';
import 'mark_cooked_dialog.dart';

/// A [ConsumerWidget] (not [StatelessWidget]) specifically so the heart
/// toggle works everywhere this card is already used — every call site
/// (Home, category browse, "meals that fit you", the category list) picks
/// up favoriting for free, with no props to thread through.
class MealCard extends ConsumerWidget {
  final Meal meal;
  final VoidCallback onTap;

  const MealCard({super.key, required this.meal, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final colorScheme = Theme.of(context).colorScheme;
    final categoryColor = colorForMealCategory(meal.category);
    final isFavorite = ref.watch(isMealFavoriteProvider(meal.id));
    final cookedEntries = ref.watch(cookedMealsProvider).valueOrNull ?? const <CookedMealEntry>[];
    final isCooked = cookedEntries.any((e) => e.mealId == meal.id);

    return FadeSlideIn(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              Container(width: 6, height: 84, color: categoryColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: categoryColor.withValues(alpha: 0.15),
                        child: Icon(iconForMealCategory(meal.category),
                            color: categoryColor),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meal.name(languageCode),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              meal.costPerServing != null
                                  ? '${l10n.prepTimeMinutes(meal.prepTimeMin)} · ${l10n.cookTimeMinutes(meal.cookTimeMin)} · ${formatCostEgp(meal.costPerServing!.egp)}'
                                  : '${l10n.prepTimeMinutes(meal.prepTimeMin)} · ${l10n.cookTimeMinutes(meal.cookTimeMin)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: colorScheme.onSurfaceVariant),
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
                        // Once cooked, this can't be tapped again — one tick,
                        // one rating, done. See cooked_section.dart on the
                        // meal-detail screen for the same rule.
                        onPressed: isCooked
                            ? null
                            : () async {
                                final uid = ref.read(currentUidProvider);
                                final entry = await ref
                                    .read(cookedMealRepositoryProvider)
                                    .logCooked(uid, meal.id);
                                if (context.mounted) {
                                  await MarkCookedDialog.show(context, entry.id);
                                }
                              },
                      ),
                      IconButton(
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite
                              ? AppTheme.flagRed
                              : colorScheme.onSurfaceVariant,
                        ),
                        tooltip:
                            isFavorite ? l10n.unfavoriteCta : l10n.favoriteCta,
                        onPressed: () {
                          final uid = ref.read(currentUidProvider);
                          ref
                              .read(favoritesRepositoryProvider)
                              .setFavorite(uid, meal.id, !isFavorite);
                        },
                      ),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_left
                            : Icons.chevron_right,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
