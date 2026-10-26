import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/budget/shopping_list_cost_calculator.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/ingredient.dart';
import '../../data/models/shopping_list_item.dart';
import '../../data/repositories/ingredient_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/repositories/shopping_list_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/format_cost.dart';
import '../../widgets/format_quantity.dart';
import '../../widgets/format_unit.dart';
import '../../widgets/brand_header_band.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/textured_scaffold.dart';
import '../../widgets/shop_front.dart';

/// Which way the list is laid out: per meal (the stored shape) or with the
/// same ingredient summed across meals. In-memory only; it is a way of
/// looking at the list, not a fact about it, and remembering it across
/// launches would mean one more thing to reset when it surprises someone.
final shoppingListCombinedViewProvider = StateProvider<bool>((ref) => false);

class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  Future<void> _togglePurchasedMany(WidgetRef ref, Set<String> itemIds, bool purchased) async {
    final uid = ref.read(currentUidProvider);
    final currentItems = ref.read(shoppingListProvider).valueOrNull?.items ?? const [];
    await ref.read(shoppingListRepositoryProvider).setPurchasedForIds(uid, currentItems, itemIds, purchased);
  }

  Future<void> _removeMany(WidgetRef ref, Set<String> itemIds) async {
    final uid = ref.read(currentUidProvider);
    final currentItems = ref.read(shoppingListProvider).valueOrNull?.items ?? const [];
    await ref.read(shoppingListRepositoryProvider).removeItems(uid, currentItems, itemIds);
  }

  Future<void> _addItem(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.addItemDialogTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.addItemHint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;

    final uid = ref.read(currentUidProvider);
    final currentItems = ref.read(shoppingListProvider).valueOrNull?.items ?? const [];
    await ref.read(shoppingListRepositoryProvider).addCustomItem(uid, currentItems, name);
  }

  Future<void> _removeItem(WidgetRef ref, String itemId) async {
    final uid = ref.read(currentUidProvider);
    final currentItems = ref.read(shoppingListProvider).valueOrNull?.items ?? const [];
    await ref.read(shoppingListRepositoryProvider).removeItem(uid, currentItems, itemId);
  }

  Future<void> _togglePurchased(WidgetRef ref, String itemId, bool purchased) async {
    final uid = ref.read(currentUidProvider);
    final currentItems = ref.read(shoppingListProvider).valueOrNull?.items ?? const [];
    await ref.read(shoppingListRepositoryProvider).setPurchased(uid, currentItems, itemId, purchased);
  }

  Future<void> _setMealServings(WidgetRef ref, String mealId, num newServings) async {
    if (newServings < 1) return;
    final uid = ref.read(currentUidProvider);
    final currentItems = ref.read(shoppingListProvider).valueOrNull?.items ?? const [];
    await ref.read(shoppingListRepositoryProvider).setMealServings(uid, currentItems, mealId, newServings);
  }

  void _shareList(List<ShoppingListItem> items, String languageCode) {
    // Shared text lands in another app, which runs its own bidi over it,
    // so the same reordering applies here as on screen.
    final direction = languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr;
    final lines = items.map((item) {
      final quantityPart = item.isCustom
          ? ''
          : '${formatCookingQuantity(item.quantity, direction)} ${localizedUnit(languageCode, item.unit, item.quantity)} · ';
      return '• $quantityPart${item.name(languageCode)}';
    });
    SharePlus.instance.share(ShareParams(text: lines.join('\n')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final listAsync = ref.watch(shoppingListProvider);
    final ingredients = ref.watch(ingredientsProvider).valueOrNull ?? const [];
    final ingredientsById = {for (final i in ingredients) i.id: i};

    return TexturedScaffold(
      band: BrandHeaderBand(
        // Tighter than the default, which is sized for Home's greeting,
        // subtitle and search field. With only a title in it, that padding
        // left a tall empty green area above the heading.
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
        child: Text(
          l10n.shoppingListTitle,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
        ),
      ),
      appBar: GradientAppBar(
        transparentBackground: true,
        flushBottom: true,
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: l10n.shareListButton,
            onPressed: () {
              final items = listAsync.valueOrNull?.items ?? const [];
              if (items.isNotEmpty) _shareList(items, languageCode);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addItem(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l10n.addItemButton),
      ),
      body: listAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(error.toString())),
        data: (list) {
          if (list.items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.emptyShoppingListMessage, textAlign: TextAlign.center),
              ),
            );
          }

          // Group by source meal, preserving first-appearance order; custom
          // (manually added) items have no meal and go in their own section.
          final byMeal = <String, List<ShoppingListItem>>{};
          final mealOrder = <String>[];
          final custom = <ShoppingListItem>[];
          for (final item in list.items) {
            if (item.isCustom || item.mealId == null) {
              custom.add(item);
            } else {
              (byMeal[item.mealId!] ??= []).add(item);
              if (byMeal[item.mealId]!.length == 1) mealOrder.add(item.mealId!);
            }
          }

          final costResult = calculateShoppingListCost(items: list.items, ingredientsById: ingredientsById);
          final combined = ref.watch(shoppingListCombinedViewProvider);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              _ShoppingListCostSummary(result: costResult),
              if (mealOrder.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: false, label: Text(l10n.shoppingListViewByMeal)),
                      ButtonSegment(value: true, label: Text(l10n.shoppingListViewCombined)),
                    ],
                    selected: {combined},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) =>
                        ref.read(shoppingListCombinedViewProvider.notifier).state = s.first,
                  ),
                ),
              if (combined)
                // Same ingredient, same unit, one line: what someone standing
                // in the shop actually needs to know. Ticking a line ticks
                // every meal's share of it.
                for (final line in combineShoppingListItems(list.items))
                  _ShoppingListRow(
                    item: ShoppingListItem(
                      id: line.key,
                      ingredientId: line.ingredientId,
                      nameAr: line.nameAr,
                      nameEn: line.nameEn,
                      quantity: line.quantity,
                      unit: line.unit,
                      purchased: line.purchased,
                      isCustom: false,
                    ),
                    languageCode: languageCode,
                    costEgp: _combinedCostEgp(line, ingredientsById),
                    detail: line.mealCount > 1 ? l10n.shoppingListUsedInMeals(line.mealCount) : null,
                    onToggle: (v) => _togglePurchasedMany(ref, line.sourceIds, v),
                    onRemove: () => _removeMany(ref, line.sourceIds),
                  )
              else
              for (final mealId in mealOrder) ...[
                _MealSectionHeader(
                  mealName: byMeal[mealId]!.first.mealName(languageCode) ?? mealId,
                  servings: byMeal[mealId]!.first.mealServings ?? 1,
                  onDecrement: (byMeal[mealId]!.first.mealServings ?? 1) > 1
                      ? () => _setMealServings(ref, mealId, (byMeal[mealId]!.first.mealServings ?? 1) - 1)
                      : null,
                  onIncrement: () =>
                      _setMealServings(ref, mealId, (byMeal[mealId]!.first.mealServings ?? 1) + 1),
                ),
                for (final item in byMeal[mealId]!)
                  _ShoppingListRow(
                    item: item,
                    languageCode: languageCode,
                    costEgp: shoppingListItemCostEgp(item: item, ingredientsById: ingredientsById),
                    onToggle: (v) => _togglePurchased(ref, item.id, v),
                    onRemove: () => _removeItem(ref, item.id),
                  ),
              ],
              if (custom.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 4),
                  child: Text(l10n.sectionOther, style: Theme.of(context).textTheme.titleSmall),
                ),
                for (final item in custom)
                  _ShoppingListRow(
                    item: item,
                    languageCode: languageCode,
                    costEgp: shoppingListItemCostEgp(item: item, ingredientsById: ingredientsById),
                    onToggle: (v) => _togglePurchased(ref, item.id, v),
                    onRemove: () => _removeItem(ref, item.id),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The whole list's estimated cost, shown once above every section — a
/// direct answer to "how much will this shopping trip cost," reusing the
/// same per-ingredient pricing the meal/plan screens already show.
class _ShoppingListCostSummary extends StatelessWidget {
  final ShoppingListCostResult result;

  const _ShoppingListCostSummary({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return StickerCard(
      margin: const EdgeInsets.only(bottom: 12, right: 4),
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.shoppingListEstimatedTotalLabel, style: Theme.of(context).textTheme.titleSmall),
                Text(
                  formatCostEgp(l10n, result.totalEgp),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            // Home and the planner quote the week as whole dishes; this is
            // the ingredients being bought. They differ on purpose, and
            // without this line the lower figure here reads as a mistake.
            const SizedBox(height: 4),
            Text(
              l10n.shoppingListTotalCaption,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            if (!result.isComplete) ...[
              const SizedBox(height: 4),
              Text(
                l10n.shoppingListCostIncomplete,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A meal's name plus a servings stepper — the primary way to adjust
/// portions from the shopping list, deliberately placed as the section
/// header (rather than buried in a menu) so it's the first thing seen for
/// each meal.
class _MealSectionHeader extends StatelessWidget {
  final String mealName;
  final num servings;
  final VoidCallback? onDecrement;
  final VoidCallback onIncrement;

  const _MealSectionHeader({
    required this.mealName,
    required this.servings,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              mealName,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(AppTheme.inputRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                  tooltip: l10n.servingsLabel,
                  onPressed: onDecrement,
                  visualDensity: VisualDensity.compact,
                ),
                Text('${servings.round()}', style: Theme.of(context).textTheme.labelLarge),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  tooltip: l10n.servingsLabel,
                  onPressed: onIncrement,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sum of the per-meal costs, or null as soon as any of them is unknown:
/// a partial number shown as a total would be wrong in the direction that
/// matters at a till.
double? _combinedCostEgp(CombinedShoppingLine line, Map<String, Ingredient> ingredientsById) {
  double total = 0;
  for (final source in line.sources) {
    final cost = shoppingListItemCostEgp(item: source, ingredientsById: ingredientsById);
    if (cost == null) return null;
    total += cost;
  }
  return total;
}

class _ShoppingListRow extends StatelessWidget {
  final ShoppingListItem item;
  final String languageCode;
  final double? costEgp;

  /// An extra trailing note on the subtitle, e.g. how many meals a combined
  /// line covers. Null for the plain per-meal rows.
  final String? detail;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRemove;

  const _ShoppingListRow({
    required this.item,
    required this.languageCode,
    required this.costEgp,
    this.detail,
    required this.onToggle,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final quantityText =
        '${formatCookingQuantity(item.quantity, Directionality.of(context))} ${localizedUnit(Localizations.localeOf(context).languageCode, item.unit, item.quantity)}';
    final subtitleText = item.isCustom
        ? null
        : [
            quantityText,
            if (costEgp != null) formatCostEgp(l10n, costEgp!),
            if (detail != null) detail!,
          ].join(' · ');

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Checkbox(value: item.purchased, onChanged: (v) => onToggle(v ?? false)),
      title: Text(
        item.name(languageCode),
        style: item.purchased
            ? const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)
            : null,
      ),
      subtitle: subtitleText != null ? Text(subtitleText) : null,
      trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: onRemove),
      onTap: () => onToggle(!item.purchased),
    );
  }
}
