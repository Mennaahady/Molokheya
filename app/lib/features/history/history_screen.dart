import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/models/cooked_meal_entry.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/cooked_meal_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/star_rating.dart';
import '../../widgets/textured_scaffold.dart';

/// Both tiers, identical — every "I cooked this" entry (see
/// [CookedMealEntry]), most recent first (already the repository's watch
/// order), with its rating if one was given and a "Cook again" shortcut
/// that just opens the meal (confirmed: no side effects like re-adding to
/// the shopping list or planner).
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final mealsAsync = ref.watch(mealsProvider);
    final entriesAsync = ref.watch(cookedMealsProvider);

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.historyTitle)),
      body: mealsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(error.toString())),
        data: (meals) {
          final mealsById = {for (final m in meals) m.id: m};
          return entriesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Center(child: Text(error.toString())),
            data: (entries) {
              if (entries.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.historyEmptyMessage,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: entries.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final meal = mealsById[entry.mealId];
                  if (meal == null) return const SizedBox.shrink();
                  return _HistoryRow(entry: entry, meal: meal, languageCode: languageCode);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final CookedMealEntry entry;
  final Meal meal;
  final String languageCode;

  const _HistoryRow({required this.entry, required this.meal, required this.languageCode});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final categoryColor = colorForMealCategory(meal.category);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/meal/${meal.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: categoryColor.withValues(alpha: 0.15),
                child: Icon(iconForMealCategory(meal.category), color: categoryColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meal.name(languageCode), style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      l10n.cookedOnLabel(DateFormat.yMMMd().format(entry.cookedAt)),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    if (entry.rating != null) ...[
                      const SizedBox(height: 4),
                      StarRating(rating: entry.rating!, size: 16),
                    ],
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.push('/meal/${meal.id}'),
                child: Text(l10n.cookAgainCta),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
