import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/format_date.dart';

import '../../data/models/cooked_meal_entry.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/cooked_meal_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/plan_repository.dart' show currentUidProvider;
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/cooked_photo.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/star_rating.dart';
import '../../widgets/textured_scaffold.dart';
import '../../widgets/shop_front.dart';
import '../../core/router/push_once.dart';

/// Both tiers, identical — every "I cooked this" entry (see
/// [CookedMealEntry]), most recent first (already the repository's watch
/// order), with its rating if one was given. "Cook again" and "Delete entry"
/// live in the row's overflow menu; "Cook again" just opens the meal
/// (confirmed: no side effects like re-adding to the shopping list or
/// planner), which is also what tapping the row itself does.
///
/// Entries that have a photo lead with it. This is the only list in the app
/// where one dish looks different from another, and it is private to the
/// account: nothing here is visible to anyone else. Entries without a photo
/// keep the category avatar rather than getting a drawn stand-in, which is a
/// settled decision in this project and not an open design question.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    // A cooked dish may be from any kitchen, so history looks up in all of them.
    final mealsAsync = ref.watch(allMealsProvider);
    final entriesAsync = ref.watch(cookedMealsProvider);

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.historyTitle)),
      body: mealsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.dataLoadError)),
        data: (meals) {
          final mealsById = {for (final m in meals) m.id: m};
          return entriesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Center(child: Text(l10n.dataLoadError)),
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

class _HistoryRow extends ConsumerWidget {
  final CookedMealEntry entry;
  final Meal meal;
  final String languageCode;

  const _HistoryRow({required this.entry, required this.meal, required this.languageCode});

  /// Deletes the entry and its photo together, behind a confirmation. There
  /// is no undo for this and the photo is gone from Storage for good, which
  /// is exactly why it is confirmed and why the dialog says the photo goes
  /// with it rather than leaving that to be discovered.
  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteEntryTitle),
        content: Text(l10n.deleteEntryMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final uid = ref.read(currentUidProvider);
    await ref.read(cookedMealRepositoryProvider).deleteEntry(uid, entry);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final categoryColor = colorForMealCategory(meal.category);
    final photoPath = entry.photoPath;

    return ShopCard(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushOnce('/meal/${meal.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (photoPath != null)
                InkWell(
                  onTap: () => CookedPhotoViewer.show(context, photoPath),
                  child: CookedPhoto(
                    path: photoPath,
                    size: 56,
                    // While the bytes are in flight, and if the object has
                    // gone missing, the row falls back to exactly what an
                    // entry with no photo shows, so nothing flashes an error.
                    fallback: _CategoryAvatar(meal: meal, categoryColor: categoryColor, square: true),
                  ),
                )
              else
                _CategoryAvatar(meal: meal, categoryColor: categoryColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name(languageCode),
                      style: Theme.of(context).textTheme.titleSmall,
                      // The row now carries a photo and an overflow menu as
                      // well as "Cook again", so a long dish name has to give
                      // way rather than push the row past a 375pt screen.
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.cookedOnLabel(formatShortDate(context, entry.cookedAt)),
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
              // "Cook again" used to sit here as its own button. At 375pt it
              // took 165 of the row's 315 points, which left the text column
              // 24 and crushed the star rating into an overflow. It does
              // exactly what tapping the row already does, so with a photo
              // now competing for the same line it moves into the menu and
              // the dish keeps the space.
              PopupMenuButton<void>(
                icon: const Icon(Icons.more_vert),
                tooltip: l10n.entryOptionsSemanticLabel,
                itemBuilder: (menuContext) => [
                  PopupMenuItem<void>(
                    onTap: () => context.pushOnce('/meal/${meal.id}'),
                    child: Text(l10n.cookAgainCta),
                  ),
                  PopupMenuItem<void>(
                    onTap: () => _confirmDelete(context, ref),
                    child: Text(l10n.deleteEntryCta),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The no-photo state: the category colour and its icon, never a drawing of
/// the food. [square] matches the photo's rounded rectangle so a row does not
/// change shape when its photo finishes loading.
class _CategoryAvatar extends StatelessWidget {
  final Meal meal;
  final Color categoryColor;
  final bool square;

  const _CategoryAvatar({required this.meal, required this.categoryColor, this.square = false});

  @override
  Widget build(BuildContext context) {
    final icon = Icon(iconForMealCategory(meal.category), color: categoryColor);
    if (!square) {
      return CircleAvatar(
        radius: 22,
        backgroundColor: categoryColor.withValues(alpha: 0.15),
        child: icon,
      );
    }
    return ColoredBox(
      color: categoryColor.withValues(alpha: 0.15),
      child: Center(child: icon),
    );
  }
}
