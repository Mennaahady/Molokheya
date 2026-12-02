import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/budget/budget_week_builder.dart';
import '../../core/router/push_once.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';

/// One tap from an empty week to a full one. Builds an everyday week
/// ([buildStarterWeek]) and saves it as the plan. Only offered while the week
/// is empty, so it never replaces anything a person chose.
///
/// [source] says where it was tapped ('planner' or 'home') for analytics.
Future<void> fillMyWeek(BuildContext context, WidgetRef ref, {required String source}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  // Everything read before the first await, so nothing touches `ref` after it.
  final repository = ref.read(planRepositoryProvider);
  final analytics = ref.read(analyticsProvider);
  final uid = ref.read(currentUidProvider);
  try {
    final meals = await ref.read(mealsProvider.future);
    final week = buildStarterWeek(meals: meals, random: Random());
    if (week == null) throw StateError('no priced dishes to build a week from');
    await repository.save(uid, week.plan);
    analytics.log(AnalyticsEvents.weekFilled, {'source': source});
    messenger.showSnackBar(SnackBar(content: Text(l10n.fillMyWeekDone)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.budgetWeekSaveError)));
  }
}

/// The empty-week card: the big button, the budget route, and the manual way.
class FillMyWeekCard extends ConsumerStatefulWidget {
  const FillMyWeekCard({super.key, required this.source, this.compact = false});

  final String source;

  /// Home: just the button and the budget link, under the "Your week" row
  /// that already says what this is, so the home screen stays short. The
  /// planner shows the full card with the "or tap a day" line.
  final bool compact;

  @override
  ConsumerState<FillMyWeekCard> createState() => _FillMyWeekCardState();
}

class _FillMyWeekCardState extends ConsumerState<FillMyWeekCard> {
  bool _busy = false;

  Future<void> _fill() async {
    setState(() => _busy = true);
    await fillMyWeek(context, ref, source: widget.source);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final button = FilledButton.icon(
      key: const Key('fill-my-week'),
      onPressed: _busy ? null : _fill,
      icon: _busy
          ? const SizedBox.square(
              dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.auto_awesome),
      label: Text(l10n.fillMyWeekCta),
    );
    final budgetLink = TextButton(
      onPressed: _busy ? null : () => context.pushOnce('/budget-week'),
      child: Text(l10n.fillMyWeekBudgetLink),
    );
    if (widget.compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [button, budgetLink],
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.fillMyWeekTitle,
                style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(l10n.fillMyWeekBody,
                style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            button,
            budgetLink,
            Text(l10n.fillMyWeekOrTapDay,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
