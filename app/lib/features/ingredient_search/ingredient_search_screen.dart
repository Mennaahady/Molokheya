import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/repositories/ingredient_repository.dart';
import '../../data/repositories/store_type_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/textured_scaffold.dart';
import '../../widgets/shop_front.dart';

final _searchQueryProvider = StateProvider<String>((ref) => '');

class IngredientSearchScreen extends ConsumerWidget {
  const IngredientSearchScreen({super.key});

  Future<void> _openInMaps(String storeName, String languageCode) async {
    final suffix = languageCode == 'ar' ? 'مصر' : 'Egypt';
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$storeName $suffix',
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final query = ref.watch(_searchQueryProvider);
    final ingredients = ref.watch(ingredientsProvider).valueOrNull ?? const [];
    final colorScheme = Theme.of(context).colorScheme;

    final normalized = query.trim().toLowerCase();
    final results = normalized.isEmpty
        ? const []
        : ingredients.where((i) => i.name(languageCode).toLowerCase().contains(normalized)).toList();

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.searchIngredientTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: l10n.searchIngredientHint,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (value) => ref.read(_searchQueryProvider.notifier).state = value,
            ),
          ),
          Expanded(
            child: normalized.isEmpty
                ? _EmptyState(icon: Icons.travel_explore, message: l10n.searchStartPrompt)
                : results.isEmpty
                    ? _EmptyState(icon: Icons.search_off, message: l10n.noIngredientResults)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final ingredient = results[index];
                          final storeTypes =
                              ref.watch(storeTypesByIdsProvider(ingredient.commonStoreTypeIds));
                          return ShopCard(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: colorScheme.secondaryContainer,
                                        child: Icon(
                                          iconForIngredientCategory(ingredient.category),
                                          size: 18,
                                          color: colorScheme.onSecondaryContainer,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          ingredient.name(languageCode),
                                          style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    l10n.usuallyAvailableAt,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final store in storeTypes)
                                        ActionChip(
                                          avatar: Icon(iconForStoreCategory(store.category), size: 18),
                                          label: Text(store.name(languageCode)),
                                          onPressed: () =>
                                              _openInMaps(store.name(languageCode), languageCode),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
