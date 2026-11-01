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
import 'cost_figure.dart';
import 'fade_slide_in.dart';
import 'mark_cooked_dialog.dart';
import 'meta_line.dart';
import 'shop_front.dart';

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
      child: ShopCard(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              // Stretches instead of holding a fixed 84, so the strip
              // still runs the full height now that the cost figure adds
              // a line to the column beside it.
              Container(width: 6, color: categoryColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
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
                              metaLine([
                                l10n.prepTimeMinutes(meal.prepTimeMin),
                                l10n.cookTimeMinutes(meal.cookTimeMin),
                              ]),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: colorScheme.onSurfaceVariant),
                            ),
                            // Cost gets its own line below the timings
                            // rather than a third slot in the grey run
                            // above. It is the one number no competing
                            // Egyptian recipe app publishes, and read as
                            // "20 min prep · 50 min cook · 64 EGP" it was
                            // indistinguishable from a cook time.
                            //
                            // Below rather than beside: the row already
                            // spends its width on two icon buttons and a
                            // chevron, so a second column would squeeze
                            // the meal name at 375, where names like
                            // "Alexandrian Oil Molokheya" are already
                            // wrapping. A line costs height, which this
                            // card has to spare.
                            if (meal.costPerServing != null) ...[
                              const SizedBox(height: 2),
                              CostFigure(
                                egp: meal.costPerServing!.egp,
                                layout: CostFigureLayout.inline,
                                alignment: CrossAxisAlignment.start,
                                caption: l10n.costPerServingShortCaption,
                                sticker: true,
                              ),
                            ],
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
