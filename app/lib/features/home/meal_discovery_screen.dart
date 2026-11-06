import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/push_once.dart';
import '../../data/models/meal.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/textured_scaffold.dart';
import 'budget_meal_finder_card.dart';
import 'category_browse_buttons.dart';
import 'food_roulette_section.dart';
import 'international_kitchens_card.dart';

/// Secondary discovery features remain available without filling Home.
class ExploreMealsScreen extends ConsumerWidget {
  const ExploreMealsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final catalog = ref.watch(mealsProvider);
    final world = ref.watch(worldMealsProvider).valueOrNull ?? const <Meal>[];
    return TexturedScaffold(
        appBar: GradientAppBar(title: Text(l10n.homeExploreMeals)),
        body: catalog.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l10n.dataLoadError)),
            data: (meals) =>
                ListView(padding: const EdgeInsets.all(20), children: [
                  BudgetMealFinderCard(
                      onTap: () => context.pushOnce('/budget-meal-finder')),
                  if (world.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    InternationalKitchensCard(
                        onTap: () => context.pushOnce('/kitchens'))
                  ],
                  const SizedBox(height: 24),
                  Text(l10n.browseByCategoryTitle,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  CategoryBrowseButtons(
                      meals: meals,
                      onMealTap: (meal) =>
                          context.pushOnce('/meal/${meal.id}')),
                  const Divider(height: 32),
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.favorite_border),
                      title: Text(l10n.favoritesTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.pushOnce('/favorites')),
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history),
                      title: Text(l10n.historyTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.pushOnce('/history')),
                ])));
  }
}

/// Retains the roulette's filters, history, favourites and profile exclusions.
class SurpriseMealScreen extends ConsumerWidget {
  const SurpriseMealScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final profileState = ref.watch(nutritionProfileProvider);
    final token =
        GoRouterState.of(context).uri.queryParameters['spin'] ?? 'open';
    return TexturedScaffold(
        appBar: GradientAppBar(title: Text(l10n.rouletteSpinCta)),
        body: profileState.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l10n.dataLoadError)),
            data: (profile) => ref.watch(mealsProvider).when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Center(child: Text(l10n.dataLoadError)),
                data: (meals) => ListView(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        children: [
                          Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: Text(l10n.featuredMealsSubtitle)),
                          const SizedBox(height: 16),
                          FoodRouletteSection(
                              allMeals: meals,
                              nutritionProfile: profile,
                              autoSpinToken: token,
                              onMealTap: (meal) =>
                                  context.pushOnce('/meal/${meal.id}')),
                        ]))));
  }
}
