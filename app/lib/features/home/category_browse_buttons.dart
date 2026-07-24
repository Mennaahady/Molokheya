import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/meal_card.dart';
import '../../widgets/meals_by_category_list.dart' show mealCategoryOrder;

/// Replaces the old scroll-through-everything category list on Home: one
/// colorful button per category, each opening the full list for just that
/// category (a dialog on wide/web viewports, a bottom sheet on phones —
/// matching the same responsive split used for the planner's add-meal
/// popup) instead of everything being visible — and scrollable — at once.
class CategoryBrowseButtons extends StatelessWidget {
  final List<Meal> meals;
  final ValueChanged<Meal> onMealTap;

  const CategoryBrowseButtons({super.key, required this.meals, required this.onMealTap});

  void _openCategory(BuildContext context, MealCategory category, List<Meal> categoryMeals) {
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    final content = _CategoryMealList(category: category, meals: categoryMeals, onMealTap: onMealTap);

    if (isWide) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 640),
            child: content,
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => FractionallySizedBox(heightFactor: 0.85, child: content),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (meals.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final mealsByCategory = <MealCategory, List<Meal>>{
      for (final category in mealCategoryOrder)
        category: meals.where((m) => m.category == category).toList(),
    };

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final category in mealCategoryOrder)
          if (mealsByCategory[category]!.isNotEmpty)
            _CategoryButton(
              category: category,
              label: labelForMealCategory(l10n, category),
              count: mealsByCategory[category]!.length,
              onTap: () => _openCategory(context, category, mealsByCategory[category]!),
            ),
      ],
    );
  }
}

class _CategoryButton extends StatelessWidget {
  final MealCategory category;
  final String label;
  final int count;
  final VoidCallback onTap;

  const _CategoryButton({
    required this.category,
    required this.label,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = colorForMealCategory(category);
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      elevation: 3,
      shadowColor: color.withValues(alpha: 0.4),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(iconForMealCategory(category), color: Colors.white, size: 22),
              const SizedBox(width: 10),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryMealList extends StatelessWidget {
  final MealCategory category;
  final List<Meal> meals;
  final ValueChanged<Meal> onMealTap;

  const _CategoryMealList({required this.category, required this.meals, required this.onMealTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categoryColor = colorForMealCategory(category);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: categoryColor.withValues(alpha: 0.15),
                  child: Icon(iconForMealCategory(category), size: 16, color: categoryColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    labelForMealCategory(l10n, category),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: meals.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final meal = meals[index];
                  return MealCard(
                    meal: meal,
                    onTap: () {
                      Navigator.of(context).pop();
                      onMealTap(meal);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
