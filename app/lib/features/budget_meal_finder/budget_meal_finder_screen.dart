import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/meal_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/meal_card.dart';
import '../../widgets/textured_scaffold.dart';
import '../../core/router/push_once.dart';

/// The label on a selected category chip: white on the solid green fill,
/// the same pairing the roulette filters use. Null leaves the theme's own
/// label style for the unselected chips.
TextStyle? _selectedChipLabel(bool selected) => selected
    ? const TextStyle(
        fontFamily: 'IBM Plex Sans Arabic',
        fontWeight: FontWeight.w700,
        color: AppTheme.darkColor,
      )
    : null;

/// Free-tier "what can I afford?" matching: enter an amount + optionally a
/// category, see catalog meals priced at or under it (at the recipe's own
/// default serving), cheapest first. Structural clone of
/// WhatCanICookScreen — selection is local to this screen (nothing
/// persisted), matching against the live meal catalog.
class BudgetMealFinderScreen extends ConsumerStatefulWidget {
  /// The kitchen to search in: null for the Egyptian catalogue (the default),
  /// `all`, or a [Cuisine] name. See [mealPoolProvider].
  final String? kitchen;

  const BudgetMealFinderScreen({super.key, this.kitchen});

  @override
  ConsumerState<BudgetMealFinderScreen> createState() => _BudgetMealFinderScreenState();
}

class _BudgetMealFinderScreenState extends ConsumerState<BudgetMealFinderScreen> {
  final _amountController = TextEditingController();
  MealCategory? _selectedCategory;
  double? _amountEgp;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final meals = ref.watch(mealPoolProvider(widget.kitchen));

    final amountEgp = _amountEgp;
    final matches = amountEgp == null ? const <Meal>[] : _matchingMeals(meals, _selectedCategory, amountEgp);

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.budgetMealFinderTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(l10n.budgetMealFinderSubtitle, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.budgetMealFinderAmountLabel,
              prefixIcon: const Icon(Icons.payments_outlined),
            ),
            onChanged: (value) => setState(() => _amountEgp = double.tryParse(value)),
          ),
          const SizedBox(height: 16),
          Text(l10n.budgetMealFinderCategoryLabel, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.budgetMealFinderCategoryAny),
                labelStyle: _selectedChipLabel(_selectedCategory == null),
                showCheckmark: false,
                selected: _selectedCategory == null,
                onSelected: (_) => setState(() => _selectedCategory = null),
              ),
              for (final category in MealCategory.values)
                ChoiceChip(
                  avatar: Icon(
                    iconForMealCategory(category),
                    size: 16,
                    color: AppTheme.darkColor,
                  ),
                  label: Text(labelForMealCategory(l10n, category)),
                  labelStyle: _selectedChipLabel(_selectedCategory == category),
                  showCheckmark: false,
                  selected: _selectedCategory == category,
                  onSelected: (_) => setState(() => _selectedCategory = category),
                ),
            ],
          ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
          if (_amountEgp == null)
            _CenteredHint(text: l10n.budgetMealFinderNoInput)
          else if (matches.isEmpty)
            _CenteredHint(text: l10n.budgetMealFinderEmptyResults)
          else
            for (final meal in matches) ...[
              MealCard(meal: meal, onTap: () => context.pushOnce('/meal/${meal.id}')),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

/// Catalog meals priced at or under [amountEgp] at their own default
/// serving, optionally filtered to [category], cheapest first.
List<Meal> _matchingMeals(List<Meal> meals, MealCategory? category, double amountEgp) {
  final matches = meals
      .where((meal) => category == null || meal.category == category)
      .where((meal) => meal.costPerServing != null && meal.costPerServing!.egp <= amountEgp)
      .toList();
  matches.sort((a, b) => a.costPerServing!.egp.compareTo(b.costPerServing!.egp));
  return matches;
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
