import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'format_date.dart';

import '../core/theme/app_theme.dart';
import '../data/models/cooked_meal_entry.dart';
import '../data/repositories/cooked_meal_repository.dart';
import '../data/repositories/plan_repository.dart' show currentUidProvider;
import '../l10n/app_localizations.dart';
import 'cooked_photo.dart';
import 'mark_cooked_dialog.dart';
import 'star_rating.dart';
import 'shop_front.dart';

/// Meal-detail "cooked this?" card — mirrors [RecipeCostSection]'s styling.
/// Shows a plain "Mark as Cooked" button the first time; once cooked, that
/// button is gone for good (one tick, no re-logging) and the rating can be
/// set exactly once — a still-null rating stays editable, but a rating
/// that's already been saved becomes a plain read-only [StarRating]. Never
/// gated — cooking history is a free-tier feature.
///
/// If the latest cook has a photo, it shows here: this is the one place in
/// the app where a person sees their own dish next to the recipe for it. It
/// is private to the account, and there is no photo here for a meal the user
/// has not cooked.
class CookedSection extends ConsumerWidget {
  final String mealId;

  const CookedSection({super.key, required this.mealId});

  Future<void> _logCooked(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(currentUidProvider);
    final entry = await ref.read(cookedMealRepositoryProvider).logCooked(uid, mealId);
    if (context.mounted) {
      await MarkCookedDialog.show(context, entry.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final entries = ref.watch(cookedMealsProvider).valueOrNull ?? const <CookedMealEntry>[];
    final mealEntries = entries.where((e) => e.mealId == mealId).toList();
    final latest = mealEntries.isEmpty ? null : mealEntries.first;

    return ShopCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.cookedSectionTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            if (latest == null)
              FilledButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: Text(l10n.markCookedCta),
                onPressed: () => _logCooked(context, ref),
              )
            else ...[
              Row(
                children: [
                  const Icon(Icons.check_circle, color: AppTheme.secondaryGreen),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l10n.cookedOnLabel(formatShortDate(context, latest.cookedAt)))),
                  if (latest.photoPath != null) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => CookedPhotoViewer.show(context, latest.photoPath!),
                      child: CookedPhoto(
                        path: latest.photoPath!,
                        size: 52,
                        // No drawn stand-in while it loads: an empty tinted
                        // square, and the photo when it arrives.
                        fallback: ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Text(l10n.yourRatingLabel, style: Theme.of(context).textTheme.labelMedium),
              if (latest.rating != null)
                StarRating(rating: latest.rating!, size: 22)
              else
                StarRatingPicker(
                  initialRating: null,
                  onRatingSelected: (rating) {
                    final uid = ref.read(currentUidProvider);
                    ref.read(cookedMealRepositoryProvider).setRating(uid, latest.id, rating);
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}
