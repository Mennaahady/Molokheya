import 'package:flutter/material.dart';

import '../core/nutrition/ingredient_substitutions.dart';
import '../data/models/ingredient.dart';
import '../l10n/app_localizations.dart';

/// Internal sentinel distinguishing "the sheet was dismissed with no
/// choice" (null from showModalBottomSheet) from "explicitly chose to
/// revert to the original ingredient" (also naturally `null` as a *value*,
/// so it needs its own marker).
const String _useOriginalSentinel = '__use_original__';

/// A small swap control shown next to an ingredient row, only when
/// [ingredientSubstitutions] has a curated entry for it. Reports the
/// user's choice via [onChanged]: a substitute ingredient id, or null to
/// revert to the original.
class IngredientSubstitutionButton extends StatelessWidget {
  final String originalIngredientId;
  final String? activeSubstituteId;
  final Map<String, Ingredient> ingredientsById;
  final String languageCode;
  final ValueChanged<String?> onChanged;

  const IngredientSubstitutionButton({
    super.key,
    required this.originalIngredientId,
    required this.activeSubstituteId,
    required this.ingredientsById,
    required this.languageCode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final options = ingredientSubstitutions[originalIngredientId];
    if (options == null || options.isEmpty) return const SizedBox.shrink();

    return IconButton(
      icon: Icon(
        Icons.swap_horiz,
        color: activeSubstituteId != null ? Theme.of(context).colorScheme.primary : null,
      ),
      tooltip: l10n.substituteIngredientCta,
      onPressed: () async {
        final chosen = await showModalBottomSheet<String>(
          context: context,
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.substituteIngredientTitle,
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.restart_alt),
                  title: Text(l10n.substituteUseOriginal),
                  selected: activeSubstituteId == null,
                  onTap: () => Navigator.of(sheetContext).pop(_useOriginalSentinel),
                ),
                for (final option in options)
                  ListTile(
                    title: Text(
                      ingredientsById[option.substituteIngredientId]?.name(languageCode) ??
                          option.substituteIngredientId,
                    ),
                    subtitle: option.mayChangeTasteOrTexture ? Text(l10n.substituteMayChangeTasteNote) : null,
                    selected: activeSubstituteId == option.substituteIngredientId,
                    onTap: () => Navigator.of(sheetContext).pop(option.substituteIngredientId),
                  ),
              ],
            ),
          ),
        );
        if (chosen == null) return;
        onChanged(chosen == _useOriginalSentinel ? null : chosen);
      },
    );
  }
}
