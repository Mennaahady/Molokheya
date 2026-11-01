import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/favorites_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/meal_card.dart';
import '../../widgets/textured_scaffold.dart';
import '../../core/router/push_once.dart';

/// A free feature — every meal has a heart toggle (see [MealCard]) that
/// writes straight to [favoritesProvider]; this screen just filters the
/// full catalog down to whatever's currently favorited, in catalog order.
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    // A favorite may be a dish from any kitchen.
    final mealsAsync = ref.watch(allMealsProvider);
    final favoriteIds = ref.watch(favoritesProvider).valueOrNull ?? const <String>{};

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.favoritesTitle)),
      body: mealsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.dataLoadError)),
        data: (meals) {
          final favorites = meals.where((m) => favoriteIds.contains(m.id)).toList();
          if (favorites.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.emptyFavoritesMessage,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: favorites.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final meal = favorites[index];
              return MealCard(meal: meal, onTap: () => context.pushOnce('/meal/${meal.id}'));
            },
          );
        },
      ),
    );
  }
}
