import 'package:flutter/material.dart';

import '../core/nutrition/recipe_suitability_service.dart';
import '../data/models/enums.dart';
import '../data/models/ingredient.dart';
import '../data/models/meal.dart';
import '../data/models/meal_slot.dart';
import '../data/models/nutrition_profile.dart';
import '../data/models/suitability_result.dart';
import '../l10n/app_localizations.dart';
import 'nutrition_labels.dart';
import 'shop_front.dart';

/// Expandable "Why this meal fits you" panel — every line here comes
/// straight out of [evaluateRecipeSuitability]'s rule-generated reasons,
/// nothing written or summarized by an AI. When the recipe violates a
/// strict restriction, shows why it doesn't fit instead of hiding that
/// fact, since the user is looking at this specific recipe on purpose.
class RecipeSuitabilitySection extends StatelessWidget {
  final Meal meal;
  final NutritionProfile profile;
  final Map<String, Ingredient> ingredientsById;
  final String languageCode;

  const RecipeSuitabilitySection({
    super.key,
    required this.meal,
    required this.profile,
    required this.ingredientsById,
    required this.languageCode,
  });

  String _restrictionLabel(AppLocalizations l10n, String detail) {
    for (final a in AllergyOrIntolerance.values) {
      if (a.name == detail) return allergyLabel(l10n, a);
    }
    for (final k in DietaryPreferenceKind.values) {
      if (k.name == detail) return preferenceLabel(l10n, k);
    }
    for (final p in ReligiousOrIngredientPreference.values) {
      if (p.name == detail) return religiousLabel(l10n, p);
    }
    return ingredientsById[detail]?.name(languageCode) ?? detail;
  }

  String _reasonText(AppLocalizations l10n, SuitabilityReason reason) {
    switch (reason.kind) {
      case SuitabilityReasonKind.fitsCalorieTarget:
        return l10n.reasonFitsCalorieTarget;
      case SuitabilityReasonKind.highProtein:
        return l10n.reasonHighProtein;
      case SuitabilityReasonKind.goodFiber:
        return l10n.reasonGoodFiber;
      case SuitabilityReasonKind.withinFatLimit:
        return l10n.reasonWithinFatLimit;
      case SuitabilityReasonKind.withinSatFatLimit:
        return l10n.reasonWithinSatFatLimit;
      case SuitabilityReasonKind.withinSodiumLimit:
        return l10n.reasonWithinSodiumLimit;
      case SuitabilityReasonKind.withinSugarLimit:
        return l10n.reasonWithinSugarLimit;
      case SuitabilityReasonKind.matchesFlexiblePreference:
        return _restrictionLabel(l10n, reason.detail ?? '');
      case SuitabilityReasonKind.nutritionDataIncomplete:
        return l10n.reasonNutritionDataIncomplete;
      case SuitabilityReasonKind.violatesStrictAllergy:
        return l10n.violatesStrictAllergyReason(_restrictionLabel(l10n, reason.detail ?? ''));
      case SuitabilityReasonKind.violatesStrictPreference:
        return l10n.violatesStrictPreferenceReason(_restrictionLabel(l10n, reason.detail ?? ''));
      case SuitabilityReasonKind.violatesExcludedIngredient:
        return l10n.violatesExcludedIngredientReason(_restrictionLabel(l10n, reason.detail ?? ''));
      case SuitabilityReasonKind.violatesDislikedIngredient:
        return l10n.violatesDislikedIngredientReason(_restrictionLabel(l10n, reason.detail ?? ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final slots = mealSlotsForCategory[meal.category];
    final result = evaluateRecipeSuitability(
      meal: meal,
      profile: profile,
      mealSlot: slots != null && slots.isNotEmpty ? slots.first : null,
    );

    final reasons = result.isAllowed
        ? [...result.positiveReasons, ...result.matchedFlexiblePreferences]
        : result.violations;
    if (reasons.isEmpty) return const SizedBox.shrink();

    return ShopCard(
      child: ExpansionTile(
        title: Text(
          result.isAllowed ? l10n.whyThisFitsYouTitle : l10n.doesNotFitProfileTitle,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: result.isAllowed ? null : Theme.of(context).colorScheme.error,
          ),
        ),
        leading: Icon(
          result.isAllowed ? Icons.check_circle_outline : Icons.error_outline,
          color: result.isAllowed ? Colors.green : Theme.of(context).colorScheme.error,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final reason in reasons)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          result.isAllowed ? Icons.check : Icons.close,
                          size: 16,
                          color: result.isAllowed ? Colors.green : Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_reasonText(l10n, reason))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
