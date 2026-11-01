import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/meal_hover_preview.dart';
import '../../widgets/meals_by_category_list.dart';
import '../../widgets/textured_scaffold.dart';

/// Adding meals here doesn't close the screen — a day can hold more than
/// one meal, so the picker stays open (with a running list of what's been
/// added) until the user taps Done.
class MealPickerScreen extends ConsumerWidget {
  final String day;

  const MealPickerScreen({super.key, required this.day});

  Future<void> _addMeal(BuildContext context, WidgetRef ref, Meal meal) async {
    final l10n = AppLocalizations.of(context)!;
    final uid = ref.read(currentUidProvider);
    final currentPlan = ref.read(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    await ref.read(planRepositoryProvider).save(uid, currentPlan.addMeal(day: day, mealId: meal.id));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.mealAddedToDay(labelForDay(l10n, day))),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _removeMeal(WidgetRef ref, String mealId) async {
    final uid = ref.read(currentUidProvider);
    final currentPlan = ref.read(weeklyPlanProvider).valueOrNull ?? WeeklyPlan.empty();
    await ref.read(planRepositoryProvider).save(uid, currentPlan.removeMeal(day: day, mealId: mealId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final mealsAsync = ref.watch(mealsProvider);
    final planAsync = ref.watch(weeklyPlanProvider);
    final addedMealIds = planAsync.valueOrNull?.days[day] ?? const <String>[];
    final mealsById = {for (final m in mealsAsync.valueOrNull ?? const <Meal>[]) m.id: m};

    return TexturedScaffold(
      appBar: GradientAppBar(
        title: Text(labelForDay(l10n, day)),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: l10n.doneButton,
            onPressed: () => context.pop(),
          ),
        ],
      ),
      body: mealsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.dataLoadError)),
        data: (meals) => Column(
          children: [
            if (addedMealIds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Wrap(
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
              ),
            Expanded(
              child: MealsByCategoryList(
                meals: meals,
                onMealTap: (meal) => _addMeal(context, ref, meal),
                cardWrapper: (meal, card) => MealHoverPreview(meal: meal, child: card),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
