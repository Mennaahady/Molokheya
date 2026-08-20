import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/cooked_meal_repository.dart';
import '../data/repositories/plan_repository.dart';
import '../l10n/app_localizations.dart';
import 'star_rating.dart';

/// Shown right after logging a "cooked" entry (see meal_card.dart and
/// cooked_section.dart) — rating is optional, so "Skip" is just as valid a
/// dismissal as picking a star and saving.
class MarkCookedDialog extends ConsumerStatefulWidget {
  final String entryId;

  const MarkCookedDialog({super.key, required this.entryId});

  static Future<void> show(BuildContext context, String entryId) {
    return showDialog<void>(
      context: context,
      builder: (_) => MarkCookedDialog(entryId: entryId),
    );
  }

  @override
  ConsumerState<MarkCookedDialog> createState() => _MarkCookedDialogState();
}

class _MarkCookedDialogState extends ConsumerState<MarkCookedDialog> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(l10n.rateMealTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.rateMealPrompt),
          const SizedBox(height: 8),
          StarRatingPicker(
            initialRating: _selected,
            onRatingSelected: (rating) => setState(() => _selected = rating),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.skipRatingCta),
        ),
        FilledButton(
          onPressed: _selected == null
              ? null
              : () {
                  final uid = ref.read(currentUidProvider);
                  ref.read(cookedMealRepositoryProvider).setRating(uid, widget.entryId, _selected!);
                  Navigator.of(context).pop();
                },
          child: Text(l10n.saveRatingCta),
        ),
      ],
    );
  }
}
