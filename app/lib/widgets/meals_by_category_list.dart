import 'package:flutter/material.dart';

import '../data/models/enums.dart';
import '../data/models/meal.dart';
import '../l10n/app_localizations.dart';
import 'category_labels.dart';
import 'meal_card.dart';

const List<MealCategory> mealCategoryOrder = [
  MealCategory.breakfast,
  MealCategory.mainDish,
  MealCategory.soupStew,
  MealCategory.side,
  MealCategory.dessert,
];

/// How many meals a category shows before collapsing behind "See more" —
/// keeps a category with 15+ dishes from pushing the next section off
/// several screens' worth of scrolling.
const int _previewCountPerCategory = 3;

/// Meals grouped under category section headers (Breakfast, Main Dish, ...)
/// instead of one flat undifferentiated list — used by both the Home
/// browser and the weekly planner's meal picker, so picking a meal for a
/// day doesn't mix desserts in with breakfast options. Each category shows
/// only its first few meals until expanded via "See more", so browsing all
/// categories doesn't require scrolling through every dish in the first one.
class MealsByCategoryList extends StatefulWidget {
  final List<Meal> meals;
  final ValueChanged<Meal> onMealTap;

  /// Set to true when embedding this inside another scrollable (Home's hero
  /// section sits above it) so it sizes to its content instead of trying to
  /// scroll independently. Left false for the meal picker, where this is
  /// the screen's only content.
  final bool shrinkWrap;

  /// Optional per-card wrapper (e.g. to add a hover preview) applied around
  /// each [MealCard]. Defaults to returning the card unchanged, so callers
  /// that don't pass one (Home) see no behavior change.
  final Widget Function(Meal meal, Widget card)? cardWrapper;

  const MealsByCategoryList({
    super.key,
    required this.meals,
    required this.onMealTap,
    this.shrinkWrap = false,
    this.cardWrapper,
  });

  @override
  State<MealsByCategoryList> createState() => _MealsByCategoryListState();
}

class _MealsByCategoryListState extends State<MealsByCategoryList> {
  final Set<MealCategory> _expandedCategories = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (widget.meals.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.ramen_dining, size: 48, color: Theme.of(context).colorScheme.outline),
              const SizedBox(height: 12),
              Text(
                l10n.emptyMealsMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    final grouped = <MealCategory, List<Meal>>{
      for (final category in mealCategoryOrder)
        category: widget.meals.where((m) => m.category == category).toList(),
    };

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shrinkWrap: widget.shrinkWrap,
      physics: widget.shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      children: [
        for (final category in mealCategoryOrder)
          if (grouped[category]!.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: colorForMealCategory(category),
                    child: Icon(iconForMealCategory(category), size: 14, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    labelForMealCategory(l10n, category),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
              ),
            ),
            ..._buildCategoryMeals(l10n, category, grouped[category]!),
          ],
      ],
    );
  }

  List<Widget> _buildCategoryMeals(AppLocalizations l10n, MealCategory category, List<Meal> categoryMeals) {
    final expanded = _expandedCategories.contains(category);
    final hiddenCount = categoryMeals.length - _previewCountPerCategory;
    final visibleMeals = expanded || hiddenCount <= 0
        ? categoryMeals
        : categoryMeals.take(_previewCountPerCategory).toList();

    return [
      for (final meal in visibleMeals) ...[
        (widget.cardWrapper ?? (meal, card) => card)(
          meal,
          MealCard(meal: meal, onTap: () => widget.onMealTap(meal)),
        ),
        const SizedBox(height: 8),
      ],
      if (hiddenCount > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() {
                if (expanded) {
                  _expandedCategories.remove(category);
                } else {
                  _expandedCategories.add(category);
                }
              }),
              child: Text(expanded ? l10n.seeLess : l10n.seeMore),
            ),
          ),
        ),
    ];
  }
}
