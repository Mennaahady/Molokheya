import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/budget/budget_week_builder.dart';
import '../../data/models/enums.dart';
import '../../data/models/meal.dart';
import '../../data/models/weekly_plan.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/day_labels.dart';
import '../../widgets/format_cost.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/textured_scaffold.dart';

/// "Build me a week for 600 EGP": type a weekly budget, get one main meal a day
/// that together fit it, shuffle until it looks right, then use it as the plan.
/// Free for everyone: it uses the prices every account already sees.
class BudgetWeekScreen extends ConsumerStatefulWidget {
  const BudgetWeekScreen({super.key});

  @override
  ConsumerState<BudgetWeekScreen> createState() => _BudgetWeekScreenState();
}

class _BudgetWeekScreenState extends ConsumerState<BudgetWeekScreen> {
  final _controller = TextEditingController();
  final _random = Random();
  BudgetWeek? _week;
  double? _tooSmallFor;
  bool _saving = false;
  bool _ramadan = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double? get _budget => double.tryParse(_controller.text.trim());

  void _build(List<Meal> meals) {
    FocusScope.of(context).unfocus();
    final budget = _budget;
    if (budget == null || budget <= 0) return;
    final week = buildBudgetWeek(
        meals: meals, budgetEgp: budget, slots: _slots, random: _random);
    setState(() {
      _week = week;
      _tooSmallFor = week == null ? _cheapestWeek(meals) : null;
    });
  }

  List<Set<MealCategory>> get _slots => _ramadan ? ramadanSlots : dinnerSlots;

  /// What the cheapest possible week costs, so a refusal can say what would work.
  double? _cheapestWeek(List<Meal> meals) {
    var day = 0.0;
    for (final categories in _slots) {
      final costs = [
        for (final meal in meals)
          if (meal.cuisine == Cuisine.egyptian &&
              categories.contains(meal.category) &&
              (wholeDishCostEgp(meal) ?? 0) > 0)
            wholeDishCostEgp(meal)!,
      ]..sort();
      if (costs.isEmpty) return null;
      day += costs.first;
    }
    return day * weekDayOrder.length;
  }

  Future<void> _use(AppLocalizations l10n) async {
    final week = _week;
    if (week == null) return;
    final current = ref.read(weeklyPlanProvider).valueOrNull;
    if (current != null && current.plannedMealIds.isNotEmpty) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.budgetWeekReplaceTitle),
          content: Text(l10n.budgetWeekReplaceBody),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.budgetWeekCancel)),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.budgetWeekReplace)),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(planRepositoryProvider)
          .save(ref.read(currentUidProvider), week.plan);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.budgetWeekDone)));
      Navigator.of(context).maybePop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.budgetWeekSaveError)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final meals = ref.watch(mealsProvider).valueOrNull ?? const <Meal>[];
    final byId = {for (final m in meals) m.id: m};
    final week = _week;

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.budgetWeekTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(l10n.budgetWeekIntro,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.budgetWeekRamadan),
            subtitle: Text(l10n.budgetWeekRamadanHint),
            value: _ramadan,
            onChanged: (value) => setState(() {
              _ramadan = value;
              _week = null;
              _tooSmallFor = null;
            }),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
            ],
            decoration: InputDecoration(labelText: l10n.budgetWeekAmountLabel),
            onSubmitted: (_) => _build(meals),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: meals.isEmpty ? null : () => _build(meals),
            child: Text(l10n.budgetWeekBuildCta),
          ),
          if (_tooSmallFor != null) ...[
            const SizedBox(height: 16),
            Text(l10n.budgetWeekTooSmall(formatCostEgp(l10n, _tooSmallFor!))),
          ],
          if (week != null) ...[
            const SizedBox(height: 20),
            for (final day in weekDayOrder)
              for (final id in week.plan.days[day] ?? const <String>[])
                if (byId[id] != null)
                  Card(
                    child: ListTile(
                      title:
                          Text(isArabic ? byId[id]!.nameAr : byId[id]!.nameEn),
                      subtitle: Text(labelForDay(l10n, day)),
                      trailing: Text(formatCostEgp(
                          l10n, wholeDishCostEgp(byId[id]!) ?? 0)),
                    ),
                  ),
            const SizedBox(height: 8),
            Text(
              l10n.budgetWeekTotal(formatCostEgp(l10n, week.totalEgp)),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(l10n.budgetWeekNote,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: _saving ? null : () => _use(l10n),
                  child: Text(l10n.budgetWeekUse),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.shuffle),
                  onPressed: () => _build(meals),
                  label: Text(l10n.budgetWeekShuffle),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
