import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/cuisine_labels.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/meal_card.dart';
import '../../widgets/meals_by_category_list.dart' show mealCategoryOrder;
import '../../widgets/textured_scaffold.dart';
import '../home/food_roulette_section.dart';
import '../../core/router/push_once.dart';

/// Pick a kitchen from the flag dropdown, then browse its dishes, spin
/// Surprise me over just that kitchen, or search it by cupboard or budget.
///
/// Everything below the dropdown works over one pool of meals, chosen here,
/// so the screens it opens (what can I cook, the budget finder) are the same
/// screens the Egyptian catalogue uses, pointed at a different pool.
class InternationalKitchensScreen extends ConsumerStatefulWidget {
  const InternationalKitchensScreen({super.key});

  @override
  ConsumerState<InternationalKitchensScreen> createState() =>
      _InternationalKitchensScreenState();
}

class _InternationalKitchensScreenState
    extends ConsumerState<InternationalKitchensScreen> {
  /// Opens on the first foreign kitchen, since this screen exists for them.
  /// Null means "All kitchens".
  Cuisine? _kitchen = Cuisine.italian;

  String get _kitchenParam => _kitchen?.name ?? 'all';

  /// The world dishes are optional by design, so a failed read comes back as an
  /// empty list (and is kept for the session). Opened too early (before sign-in
  /// finished) or offline, that left every foreign kitchen empty with nothing to
  /// retry, which looked like a dropdown that does nothing. Ask again once on
  /// open, and offer a Retry button after that.
  bool _retriedWorld = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final world = ref.watch(worldMealsProvider);
    final worldMissing = world.hasValue && (world.value?.isEmpty ?? true);
    if (worldMissing && !_retriedWorld) {
      _retriedWorld = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(worldMealsProvider);
      });
    }
    final all = ref.watch(allMealsProvider).valueOrNull ?? const <Meal>[];
    final pool = _kitchen == null ? all : mealsForCuisine(all, _kitchen!);
    final profile = ref.watch(nutritionProfileProvider).valueOrNull;

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.internationalKitchensTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(l10n.internationalKitchensSubtitle,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          KitchenDropdown(
            value: _kitchen,
            includeAll: true,
            onChanged: (cuisine) => setState(() => _kitchen = cuisine),
          ),
          const SizedBox(height: 16),
          if (pool.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Text(
                    l10n.kitchenNoDishes,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (worldMissing && _kitchen != Cuisine.egyptian) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => ref.invalidate(worldMealsProvider),
                      child: Text(l10n.retryCta),
                    ),
                  ],
                ],
              ),
            )
          else ...[
            // Keyed on the kitchen so a new pool starts a fresh roulette
            // instead of carrying the last kitchen's pick across.
            FoodRouletteSection(
              key: ValueKey('kitchen-roulette-$_kitchenParam'),
              allMeals: pool,
              onMealTap: (meal) => context.pushOnce('/meal/${meal.id}'),
              nutritionProfile: profile,
            ),
            const SizedBox(height: 20),
            Text(l10n.kitchenToolsHeading,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.kitchen_outlined),
                  label: Text(l10n.kitchenCupboardCta),
                  onPressed: () => context
                      .pushOnce('/what-can-i-cook?kitchen=$_kitchenParam'),
                ),
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.payments_outlined),
                  label: Text(l10n.kitchenBudgetCta),
                  onPressed: () => context
                      .pushOnce('/budget-meal-finder?kitchen=$_kitchenParam'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(l10n.kitchenDishesHeading,
                style: Theme.of(context).textTheme.titleMedium),
            for (final category in mealCategoryOrder)
              ..._categorySection(context, l10n, category, pool),
          ],
        ],
      ),
    );
  }

  List<Widget> _categorySection(
    BuildContext context,
    AppLocalizations l10n,
    MealCategory category,
    List<Meal> pool,
  ) {
    final meals = [
      for (final m in pool)
        if (m.category == category) m
    ];
    if (meals.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(labelForMealCategory(l10n, category),
            style: Theme.of(context).textTheme.titleSmall),
      ),
      for (final meal in meals) ...[
        MealCard(meal: meal, onTap: () => context.pushOnce('/meal/${meal.id}')),
        const SizedBox(height: 8),
      ],
    ];
  }
}
