import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/ingredient_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/textured_scaffold.dart';
import '../../widgets/shop_front.dart';
import '../../core/router/push_once.dart';

/// Real (if simple) ingredient-based recipe matching: pick what you have,
/// see catalog meals that are fully or almost covered. This is the entry
/// point the Home page's "What can I cook?" card links to — selection is
/// local to this screen (nothing persisted) since there's no pantry feature
/// yet, but the matching itself runs against the live meal catalog.
class WhatCanICookScreen extends ConsumerStatefulWidget {
  /// The kitchen to search in: null for the Egyptian catalogue (the default),
  /// `all`, or a [Cuisine] name. See [mealPoolProvider].
  final String? kitchen;

  const WhatCanICookScreen({super.key, this.kitchen});

  @override
  ConsumerState<WhatCanICookScreen> createState() => _WhatCanICookScreenState();
}

class _WhatCanICookScreenState extends ConsumerState<WhatCanICookScreen> {
  final Set<String> _selectedIngredientIds = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final ingredients = ref.watch(ingredientsProvider).valueOrNull ?? const [];
    final meals = ref.watch(mealPoolProvider(widget.kitchen));

    final groupedIngredients = {
      for (final category in IngredientCategory.values)
        category: ingredients.where((i) => i.category == category).toList(),
    };

    final matches = _selectedIngredientIds.isEmpty
        ? const <_MealMatch>[]
        : _matchingMeals(meals, _selectedIngredientIds);

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.whatCanICookTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(l10n.whatCanICookInstructions, style: Theme.of(context).textTheme.bodyMedium),
          for (final category in IngredientCategory.values)
            if (groupedIngredients[category]!.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Text(
                  labelForIngredientCategory(l10n, category),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final ingredient in groupedIngredients[category]!)
                    FilterChip(
                      // Selected is the solid green and white label the
                      // roulette filters already use. The default kept the
                      // fill and only dimmed the icon, so with sixty chips
                      // on screen nobody could see what they had picked.
                      avatar: Icon(
                        iconForIngredientCategory(category),
                        size: 16,
                        color: AppTheme.darkColor,
                      ),
                      label: Text(ingredient.name(languageCode)),
                      labelStyle: _selectedIngredientIds.contains(ingredient.id)
                          ? const TextStyle(
                              fontFamily: 'IBM Plex Sans Arabic',
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkColor,
                            )
                          : null,
                      showCheckmark: false,
                      selected: _selectedIngredientIds.contains(ingredient.id),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _selectedIngredientIds.add(ingredient.id);
                        } else {
                          _selectedIngredientIds.remove(ingredient.id);
                        }
                      }),
                    ),
                ],
              ),
            ],
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
          if (_selectedIngredientIds.isEmpty)
            _CenteredHint(text: l10n.whatCanICookNoSelection)
          else if (matches.isEmpty)
            _CenteredHint(text: l10n.whatCanICookEmptyResults)
          else
            for (final match in matches) ...[
              _MealMatchTile(
                match: match,
                languageCode: languageCode,
                onTap: () => context.pushOnce('/meal/${match.meal.id}'),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _MealMatch {
  final Meal meal;
  final int missingCount;

  const _MealMatch({required this.meal, required this.missingCount});
}

/// Catalog meals with at most 2 ingredients outside [selectedIngredientIds],
/// sorted so fully-covered meals ("Ready to cook") lead.
List<_MealMatch> _matchingMeals(List<Meal> meals, Set<String> selectedIngredientIds) {
  final matches = meals
      .where((meal) => meal.ingredients.isNotEmpty)
      .map((meal) {
        final missingCount =
            meal.ingredients.where((ref) => !selectedIngredientIds.contains(ref.ingredientId)).length;
        return _MealMatch(meal: meal, missingCount: missingCount);
      })
      .where((match) => match.missingCount <= 2)
      .toList();
  matches.sort((a, b) => a.missingCount.compareTo(b.missingCount));
  return matches;
}

class _MealMatchTile extends StatelessWidget {
  final _MealMatch match;
  final String languageCode;
  final VoidCallback onTap;

  const _MealMatchTile({required this.match, required this.languageCode, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final categoryColor = colorForMealCategory(match.meal.category);
    final isReady = match.missingCount == 0;

    return ShopCard(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: categoryColor.withValues(alpha: 0.15),
                child: Icon(iconForMealCategory(match.meal.category), color: categoryColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  match.meal.name(languageCode),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isReady
                      ? AppTheme.primaryGreen.withValues(alpha: 0.14)
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isReady ? l10n.whatCanICookReadyBadge : l10n.whatCanICookMissingBadge(match.missingCount),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isReady ? AppTheme.primaryGreen : colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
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

class _CenteredHint extends StatelessWidget {
  final String text;

  const _CenteredHint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
      ),
    );
  }
}
