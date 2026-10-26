import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/models/ingredient.dart';
import '../l10n/app_localizations.dart';
import 'shop_front.dart';

/// Lists which allergen tags this recipe's ingredients actually carry —
/// derived, factual, and deliberately non-absolute in its wording (spec:
/// never claim a dish is "guaranteed allergy-safe"). Placed near the top of
/// the recipe screen, before the ingredients list, so it's seen before
/// anyone starts reading the recipe itself. Renders nothing if the recipe
/// carries no allergen tags at all.
class AllergenBanner extends StatelessWidget {
  final IngredientTags tags;

  const AllergenBanner({super.key, required this.tags});

  List<String> _presentAllergenLabels(AppLocalizations l10n) => [
        if (tags.containsMilk) l10n.allergyMilkAllergy,
        if (tags.containsLactose) l10n.allergyLactoseIntolerance,
        if (tags.containsGluten) l10n.allergyGlutenAvoidance,
        if (tags.containsWheat) l10n.allergyWheatAllergy,
        if (tags.containsEgg) l10n.allergyEggAllergy,
        if (tags.containsSesame) l10n.allergySesameAllergy,
        if (tags.containsPeanuts) l10n.allergyPeanutAllergy,
        if (tags.containsTreeNuts) l10n.allergyTreeNutAllergy,
        if (tags.containsSoy) l10n.allergySoyAllergy,
        if (tags.containsFish) l10n.allergyFishAllergy,
        if (tags.containsShellfish) l10n.allergyShellfishAllergy,
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final labels = _presentAllergenLabels(l10n);
    if (labels.isEmpty) return const SizedBox.shrink();

    return ShopCard(
      color: AppTheme.flagRed.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppTheme.flagRed, size: 20),
                const SizedBox(width: 8),
                Text(
                  l10n.allergenBannerTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final label in labels)
                  Chip(
                    label: Text(label, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.allergenBannerCrossContamination,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
