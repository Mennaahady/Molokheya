import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/meal.dart';
import '../../data/models/today_suggestion.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/shop_front.dart';

/// Renders a single [TodaySuggestion] — icon, title, subtitle, and a CTA
/// button. Purely presentational: the caller resolves [relatedMeal] from
/// [TodaySuggestion.mealId] and supplies [onCta], so this widget has no
/// provider or navigation dependencies and stays easy to preview/test.
class TodaySuggestionCard extends StatelessWidget {
  final TodaySuggestion suggestion;
  final Meal? relatedMeal;
  final VoidCallback onCta;

  const TodaySuggestionCard({
    super.key,
    required this.suggestion,
    required this.relatedMeal,
    required this.onCta,
  });

  IconData get _icon => switch (suggestion.kind) {
        TodaySuggestionKind.plannerMissingIngredients => Icons.checklist_rtl,
        TodaySuggestionKind.shoppingListNearRecipe => Icons.shopping_cart_checkout,
        TodaySuggestionKind.friday => Icons.groups,
        TodaySuggestionKind.timeBasedDinner => Icons.nightlight_round,
        TodaySuggestionKind.pantryIdea => Icons.kitchen,
        TodaySuggestionKind.weatherLight => Icons.wb_sunny,
        TodaySuggestionKind.discovery => Icons.explore,
      };

  String _title(AppLocalizations l10n, String languageCode) {
    final mealName = relatedMeal?.name(languageCode) ?? '';
    switch (suggestion.kind) {
      case TodaySuggestionKind.plannerMissingIngredients:
        return l10n.suggestionMissingIngredientsTitle(
          mealName,
          suggestion.day != null ? labelForDay(l10n, suggestion.day!) : '',
        );
      case TodaySuggestionKind.shoppingListNearRecipe:
        return l10n.suggestionNearRecipeTitle(suggestion.missingItems.length, mealName);
      case TodaySuggestionKind.friday:
        return l10n.suggestionFridayTitle;
      case TodaySuggestionKind.timeBasedDinner:
        return l10n.suggestionEveningTitle;
      case TodaySuggestionKind.pantryIdea:
        return l10n.suggestionPantryTitle;
      case TodaySuggestionKind.weatherLight:
        return l10n.suggestionWeatherTitle;
      case TodaySuggestionKind.discovery:
        return l10n.suggestionDiscoveryTitle;
    }
  }

  String _subtitle(AppLocalizations l10n, String languageCode) {
    switch (suggestion.kind) {
      case TodaySuggestionKind.plannerMissingIngredients:
        final missing = suggestion.missingItems;
        if (missing.isEmpty) return '';
        if (missing.length == 1) {
          return l10n.suggestionMissingIngredientsSubtitleOne(missing[0].name(languageCode));
        }
        if (missing.length == 2) {
          return l10n.suggestionMissingIngredientsSubtitleTwo(
            missing[0].name(languageCode),
            missing[1].name(languageCode),
          );
        }
        return l10n.suggestionMissingIngredientsSubtitleMany(missing.length);
      case TodaySuggestionKind.shoppingListNearRecipe:
        return l10n.suggestionNearRecipeSubtitle;
      case TodaySuggestionKind.friday:
        return l10n.suggestionFridaySubtitle;
      case TodaySuggestionKind.timeBasedDinner:
        return l10n.suggestionEveningSubtitle;
      case TodaySuggestionKind.pantryIdea:
        return l10n.suggestionPantrySubtitle;
      case TodaySuggestionKind.weatherLight:
        return l10n.suggestionWeatherSubtitle;
      case TodaySuggestionKind.discovery:
        return l10n.suggestionDiscoverySubtitle;
    }
  }

  String _cta(AppLocalizations l10n) => switch (suggestion.kind) {
        TodaySuggestionKind.plannerMissingIngredients ||
        TodaySuggestionKind.shoppingListNearRecipe =>
          l10n.suggestionFindIngredientsCta,
        TodaySuggestionKind.friday => l10n.suggestionFridayCta,
        TodaySuggestionKind.timeBasedDinner => l10n.suggestionEveningCta,
        TodaySuggestionKind.pantryIdea => l10n.suggestionPantryCta,
        TodaySuggestionKind.weatherLight => l10n.suggestionWeatherCta,
        TodaySuggestionKind.discovery => l10n.suggestionDiscoveryCta,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final colorScheme = Theme.of(context).colorScheme;
    final subtitle = _subtitle(l10n, languageCode);

    return ShopCard(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppTheme.secondaryGreen.withValues(alpha: 0.14),
                  child: Icon(_icon, color: AppTheme.secondaryGreen),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title(l10n, languageCode),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonal(
                onPressed: onCta,
                child: Text(_cta(l10n)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
