import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/models/ingredient.dart';
import '../data/models/meal.dart';
import '../data/repositories/brand_price_repository.dart';
import '../l10n/app_localizations.dart';
import 'shop_front.dart';
import 'price_refresh_button.dart';
import 'format_brand_price_unit.dart';

/// Available to every tier, inside every recipe, including substituted items.
class IngredientBrandPrices extends ConsumerWidget {
  final Meal meal;
  final Map<String, Ingredient> ingredientsById;

  const IngredientBrandPrices(
      {super.key, required this.meal, required this.ingredientsById});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    return StickerCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          key: PageStorageKey<String>('ingredient-brand-prices-${meal.id}'),
          maintainState: true,
          leading: const Icon(Icons.price_check),
          title: Text(l10n.brandPricesTitle),
          children: [
            const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: PriceRefreshButton()),
            ref.watch(brandPriceCatalogProvider).when(
                  loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator()),
                  error: (_, __) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Text(l10n.brandPricesLoadError),
                      TextButton(
                          onPressed: () =>
                              ref.invalidate(brandPriceCatalogProvider),
                          child: Text(l10n.brandPricesRetry)),
                    ]),
                  ),
                  data: (catalog) => Column(children: [
                    for (final id
                        in meal.ingredients.map((i) => i.ingredientId).toSet())
                      ListTile(
                        title: Text(ingredientsById[id]?.name(language) ?? id),
                        subtitle: Text(catalog.forIngredient(id).isEmpty
                            ? l10n.brandPricesEstimated
                            : l10n.brandPricesCompare),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          if (catalog.forIngredient(id).isEmpty) {
                            final estimate =
                                ingredientsById[id]?.priceEgpPer100g ??
                                    catalog.estimates[id];
                            showModalBottomSheet<void>(
                                enableDrag: false,
                                context: context,
                                useSafeArea: true,
                                builder: (sheetContext) => Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                                ingredientsById[id]
                                                        ?.name(language) ??
                                                    id,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleLarge),
                                            const SizedBox(height: 12),
                                            Text(l10n.brandPricesEstimated),
                                            if (estimate != null)
                                              Text(l10n.brandPricesEstimateUnit(
                                                  l10n.costAmountEgp(
                                                      NumberFormat(
                                                              '0.00', language)
                                                          .format(estimate)))),
                                            const SizedBox(height: 8),
                                            Text(estimate == null
                                                ? l10n.brandPricesMissing
                                                : l10n.brandPricesEstimateNote),
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.of(sheetContext)
                                                        .pop(),
                                                child: Text(
                                                    l10n.brandPricesClose)),
                                          ]),
                                    ));
                            return;
                          }
                          showModalBottomSheet<void>(
                            enableDrag: false,
                            context: context,
                            isScrollControlled: true,
                            useSafeArea: true,
                            builder: (_) => _ComparisonSheet(
                                name: ingredientsById[id]?.name(language) ?? id,
                                ingredientId: id,
                                catalog: catalog,
                                products: catalog.forIngredient(id)),
                          );
                        },
                      ),
                  ]),
                ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonSheet extends ConsumerStatefulWidget {
  final String name, ingredientId;
  final BrandPriceCatalog catalog;
  final List<BrandPrice> products;
  const _ComparisonSheet(
      {required this.name,
      required this.ingredientId,
      required this.catalog,
      required this.products});

  @override
  ConsumerState<_ComparisonSheet> createState() => _ComparisonSheetState();
}

class _ComparisonSheetState extends ConsumerState<_ComparisonSheet> {
  BrandPriceCatalog get catalog =>
      ref.read(brandPriceCatalogProvider).valueOrNull ?? widget.catalog;
  List<BrandPrice> get products => catalog.forIngredient(widget.ingredientId);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Re-evaluate freshness while the shopper keeps the sheet open.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _open(BrandPrice product) async {
    try {
      if (await launchUrl(product.url, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Browser popup blocking and missing handlers receive the same feedback.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)!.brandPricesLinkError)));
  }

  void _viewStores(BrandPrice selected) {
    final l10n = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final now = DateTime.now().toUtc();
    final offers = products
        .where((p) =>
            p.group == selected.group &&
            p.brand.toLowerCase() == selected.brand.toLowerCase() &&
            p.unit == selected.unit &&
            (p.quantity - selected.quantity).abs() < .00001)
        .toList()
      ..sort((a, b) {
        final status =
            (a.currentAt(now) ? 0 : 1).compareTo(b.currentAt(now) ? 0 : 1);
        return status != 0 ? status : a.price.compareTo(b.price);
      });
    final stores = <String, BrandPrice>{};
    for (final p in offers) {
      stores.putIfAbsent(p.seller, () => p);
    }
    showModalBottomSheet<void>(
      enableDrag: false,
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .55,
        child: Column(children: [
          ListTile(
            title: Text(l10n.brandPricesOpen),
            subtitle: Text(catalog.brandLabel(selected.brand, language)),
            trailing: IconButton(
                tooltip: l10n.brandPricesClose,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(sheetContext).pop()),
          ),
          Expanded(
              child: ListView(children: [
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(l10n.brandPricesStoreNote)),
            for (final p in stores.values)
              ListTile(
                title: Text(catalog.sellerLabel(p.seller, language)),
                subtitle: Text(l10n.costAmountEgp(
                    NumberFormat('0.00', language).format(p.price))),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _open(p),
              ),
          ])),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    final now = DateTime.now().toUtc();
    ref.watch(brandPriceCatalogProvider);
    final groups = products.map((p) => p.group).toSet().toList()..sort();
    String money(double value) =>
        l10n.costAmountEgp(NumberFormat('0.00', language).format(value));
    String quantity(BrandPrice p) {
      final small = p.quantity < 1 && p.unit != 'piece';
      final amount = small ? p.quantity * 1000 : p.quantity;
      final label = small
          ? (p.unit == 'kg' ? l10n.brandPricesGram : l10n.brandPricesMillilitre)
          : formatBrandPriceUnit(l10n, p.unit);
      return l10n.brandPricesQuantity(
          NumberFormat('0.###', language).format(amount), label);
    }

    Widget priceGroup(String group) {
      final observations = products.where((p) => p.group == group).toList()
        ..sort((a, b) {
          final freshness =
              (a.currentAt(now) ? 0 : 1).compareTo(b.currentAt(now) ? 0 : 1);
          if (freshness != 0) return freshness;
          final cost = a.unitPrice.compareTo(b.unitPrice);
          if (cost != 0) return cost;
          final brand = a.brand.compareTo(b.brand);
          return brand != 0
              ? brand
              : a.url.toString().compareTo(b.url.toString());
        });
      final byBrand = <String, BrandPrice>{};
      for (final p in observations) {
        byBrand.putIfAbsent(p.brand.toLowerCase(), () => p);
      }
      final brands = byBrand.values.toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(catalog.groupLabel(group, language),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final p in brands)
            Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(catalog.brandLabel(p.brand, language),
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(money(p.price),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text(quantity(p)),
                        const SizedBox(height: 4),
                        Text(l10n.brandPricesUnitRate(
                            money(p.unitPrice), formatBrandPriceUnit(l10n, p.unit))),
                        if (!p.currentAt(now)) ...[
                          const SizedBox(height: 4),
                          Text(l10n.brandPricesRecheck,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                        const SizedBox(height: 8),
                        TextButton.icon(
                            onPressed: () => _viewStores(p),
                            icon: const Icon(Icons.open_in_new, size: 18),
                            label: Text(l10n.brandPricesOpen)),
                      ]),
                )),
          const SizedBox(height: 8),
        ],
      );
    }

    return FractionallySizedBox(
      heightFactor: .9,
      child: Column(children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 0),
          child: Row(children: [
            Expanded(
                child: Text(widget.name,
                    style: Theme.of(context).textTheme.titleLarge)),
            IconButton(
                tooltip: l10n.brandPricesClose,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop()),
          ]),
        ),
        Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
          const PriceRefreshButton(),
          const SizedBox(height: 8),
          for (final group in groups) ...[
            priceGroup(group),
            const SizedBox(height: 24),
          ],
          Text(l10n.brandPricesSafety),
        ])),
      ]),
    );
  }
}
