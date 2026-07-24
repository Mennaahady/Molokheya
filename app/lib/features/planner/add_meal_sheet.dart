import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/category_labels.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/meals_by_category_list.dart' show mealCategoryOrder;

/// Adding a meal to a day used to mean leaving the planner entirely for a
/// full-screen, scroll-heavy picker — building out a whole week could take
/// close to 20 taps. This collapses that into: tap a category chip, pick
/// from the dropdown that opens, done — without ever leaving the planner
/// screen, and it stays open so multiple meals can be added to the same day
/// back to back.
///
/// On phone-width screens this shows as a bottom sheet (the familiar mobile
/// pattern); on wider viewports (tablet/desktop/web) a bottom-anchored sheet
/// reads as oddly stranded near the bottom of a tall window, so it shows as
/// a centered dialog instead.
Future<void> showAddMealSheet(BuildContext context, WidgetRef ref, String day) {
  final isWide = MediaQuery.sizeOf(context).width >= 600;
  if (isWide) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: _AddMealSheet(day: day),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) => _AddMealSheet(day: day),
  );
}

class _AddMealSheet extends ConsumerWidget {
  final String day;

  const _AddMealSheet({required this.day});

  Future<void> _addMeal(WidgetRef ref, Meal meal) async {
    final uid = ref.read(currentUidProvider);
    final currentPlan = ref.read(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    await ref.read(planRepositoryProvider).save(uid, currentPlan.addMeal(day: day, mealId: meal.id));
  }

  Future<void> _removeMeal(WidgetRef ref, String mealId) async {
    final uid = ref.read(currentUidProvider);
    final currentPlan = ref.read(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    await ref.read(planRepositoryProvider).save(uid, currentPlan.removeMeal(day: day, mealId: mealId));
  }

  /// Opens a dropdown-style popup menu of [categoryMeals], anchored right
  /// below the tapped chip (found via [chipContext], which must belong to
  /// the chip itself — a plain [Builder] per chip gives each one its own
  /// context for this).
  Future<void> _pickFromCategory(
    BuildContext chipContext,
    WidgetRef ref,
    List<Meal> categoryMeals,
    String languageCode,
  ) async {
    final button = chipContext.findRenderObject() as RenderBox;
    final overlay = Overlay.of(chipContext).context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset(0, button.size.height), ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    final selected = await showMenu<Meal>(
      context: chipContext,
      position: position,
      color: Theme.of(chipContext).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.inputRadius)),
      constraints: const BoxConstraints(maxHeight: 360),
      items: [
        for (final meal in categoryMeals)
          PopupMenuItem<Meal>(value: meal, child: Text(meal.name(languageCode))),
      ],
    );
    if (selected != null) await _addMeal(ref, selected);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final meals = ref.watch(mealsProvider).valueOrNull ?? const <Meal>[];
    final plan = ref.watch(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    final addedMealIds = plan.days[day] ?? const <String>[];
    final mealsById = {for (final m in meals) m.id: m};
    final mealsByCategory = <MealCategory, List<Meal>>{
      for (final category in mealCategoryOrder)
        category: meals.where((m) => m.category == category).toList(),
    };

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    labelForDay(l10n, day),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.check_circle),
                  tooltip: l10n.doneButton,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            if (addedMealIds.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mealId in addedMealIds)
                    Chip(
                      label: Text(mealsById[mealId]?.name(languageCode) ?? mealId),
                      onDeleted: () => _removeMeal(ref, mealId),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Text(l10n.chooseCategoryPrompt, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final category in mealCategoryOrder)
                  if (mealsByCategory[category]!.isNotEmpty)
                    Builder(
                      builder: (chipContext) => ActionChip(
                        avatar: Icon(iconForMealCategory(category), size: 18, color: Colors.white),
                        label: Text(labelForMealCategory(l10n, category)),
                        backgroundColor: colorForMealCategory(category),
                        labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        onPressed: () =>
                            _pickFromCategory(chipContext, ref, mealsByCategory[category]!, languageCode),
                      ),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
