import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/shop_front.dart';

/// A prominent entry point into budget-based meal matching. Structural
/// clone of WhatCanICookCard — same responsibility, different filter axis
/// (money + category instead of owned ingredients).
class BudgetMealFinderCard extends StatelessWidget {
  final VoidCallback onTap;

  const BudgetMealFinderCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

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
                  backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.14),
                  child: const Icon(Icons.payments_outlined, color: AppTheme.primaryGreen),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.budgetMealFinderTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.budgetMealFinderSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Spells out the link between budget search and the cost
            // figure now on every meal card. The two features answer the
            // same question from opposite ends (filter by what you can
            // spend / see what a dish costs) and nothing previously said
            // so on this card.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.sell_outlined, size: 15, color: AppTheme.greenText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.budgetMealFinderCostNote,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.greenText,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonal(onPressed: onTap, child: Text(l10n.budgetMealFinderCta)),
            ),
          ],
        ),
      ),
    );
  }
}
