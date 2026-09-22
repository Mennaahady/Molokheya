import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/nutrition/meal_rating_service.dart';
import '../../core/nutrition/personalized_weekly_plan_generator.dart';
import '../../core/nutrition/progress_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/models/progress_entry.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/branded_loading_modal.dart';
import '../../widgets/celebration_modal.dart';
import '../../widgets/format_weight.dart';

/// Weight history: starting/current/change summary, recent entries, and the
/// add-progress form. Logging a new weight here is what feeds
/// [applyNewWeightToProfile] / [shouldRecalculateAfterProgress] — this is
/// the one place in the app a user's own measurement flows back into their
/// nutrition targets and, when the change is meaningful, the plan itself.
class ProgressSection extends ConsumerStatefulWidget {
  final NutritionProfile profile;
  final List<ProgressEntry> entries;

  const ProgressSection({super.key, required this.profile, required this.entries});

  @override
  ConsumerState<ProgressSection> createState() => _ProgressSectionState();
}

class _ProgressSectionState extends ConsumerState<ProgressSection> {
  bool _isSaving = false;

  Future<void> _openAddProgressDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<_ProgressFormResult>(
      context: context,
      builder: (dialogContext) => _AddProgressDialog(l10n: l10n),
    );
    if (result == null) return;
    await _saveProgress(result);
  }

  Future<void> _saveProgress(_ProgressFormResult result) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final uid = ref.read(currentUidProvider);
    final previousProfile = widget.profile;
    final entry = ProgressEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: result.date,
      weightKg: result.weightKg,
      waistCm: result.waistCm,
      bodyFatPercentage: result.bodyFatPercentage,
      note: result.note,
    );

    try {
      await ref.read(progressRepositoryProvider).add(uid, entry);

      final updatedProfile = applyNewWeightToProfile(previousProfile, result.weightKg);
      final needsRecalc = shouldRecalculateAfterProgress(
        previousWeightKg: previousProfile.currentWeightKg,
        updatedWeightKg: result.weightKg,
        previousCalorieTarget: previousProfile.targets.calories,
        updatedCalorieTarget: updatedProfile.targets.calories,
      );

      if (!needsRecalc) {
        await ref.read(nutritionProfileRepositoryProvider).save(uid, updatedProfile);
      } else {
        if (!mounted) return;
        final l10n = AppLocalizations.of(context)!;
        unawaited(BrandedLoadingModal.show(context, title: l10n.needsChangedMessage));

        await ref.read(nutritionProfileRepositoryProvider).save(uid, updatedProfile);
        final meals = await ref.read(mealsProvider.future);
        final currentPlan = ref.read(weeklyPlanProvider).valueOrNull;
        if (currentPlan != null) {
          final regenerated = regenerateFromToday(
            currentPlan: currentPlan,
            meals: meals,
            profile: updatedProfile,
            mealRatingWeights: ref.read(mealRatingWeightsProvider),
          );
          await ref.read(planRepositoryProvider).save(uid, regenerated);
        }

        if (!mounted) return;
        Navigator.of(context).pop(); // close the loading modal
      }

      if (!mounted) return;
      final isPositive = isPositiveProgressMilestone(
        goal: previousProfile.goal,
        previousWeightKg: previousProfile.currentWeightKg,
        updatedWeightKg: result.weightKg,
      );
      if (isPositive) {
        final l10n = AppLocalizations.of(context)!;
        final delta = (previousProfile.currentWeightKg - result.weightKg).abs();
        final message = previousProfile.goal == NutritionGoal.maintain
            ? l10n.progressSteadyMessage
            : l10n.progressCloserToGoalMessage(delta.toStringAsFixed(1));
        await CelebrationModal.show(context, title: l10n.progressCelebrationTitle, message: message);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final entries = widget.entries;
    final startingWeight = entries.isNotEmpty ? entries.first.weightKg : widget.profile.currentWeightKg;
    final currentWeight = entries.isNotEmpty ? entries.last.weightKg : widget.profile.currentWeightKg;
    final change = currentWeight - startingWeight;
    final recent = entries.reversed.take(5).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(l10n.progressTitle, style: Theme.of(context).textTheme.titleMedium)),
                TextButton.icon(
                  onPressed: _isSaving ? null : _openAddProgressDialog,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addProgressCta),
                ),
              ],
            ),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l10n.progressEmptyMessage,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              )
            else ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _stat(context, l10n.startingWeightLabel, formatWeightKg(l10n, startingWeight))),
                  Expanded(child: _stat(context, l10n.currentWeightSummaryLabel, formatWeightKg(l10n, currentWeight))),
                  Expanded(
                    child: _stat(
                      context,
                      l10n.weightChangeLabel,
                      formatWeightKg(l10n, change, signed: true),
                    ),
                  ),
                  if (widget.profile.targetWeightKg != null)
                    Expanded(
                      child: _stat(context, l10n.goalWeightLabel, formatWeightKg(l10n, widget.profile.targetWeightKg!)),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Text(l10n.recentEntriesTitle, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              for (final entry in recent)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(child: Text(DateFormat.yMMMd().format(entry.date))),
                      Text(
                        formatWeightKg(l10n, entry.weightKg),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        Text(value, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _ProgressFormResult {
  final DateTime date;
  final double weightKg;
  final double? waistCm;
  final double? bodyFatPercentage;
  final String? note;

  const _ProgressFormResult({
    required this.date,
    required this.weightKg,
    this.waistCm,
    this.bodyFatPercentage,
    this.note,
  });
}

class _AddProgressDialog extends StatefulWidget {
  final AppLocalizations l10n;

  const _AddProgressDialog({required this.l10n});

  @override
  State<_AddProgressDialog> createState() => _AddProgressDialogState();
}

class _AddProgressDialogState extends State<_AddProgressDialog> {
  DateTime _date = DateTime.now();
  final _weightController = TextEditingController();
  final _waistController = TextEditingController();
  final _bodyFatController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _weightController.dispose();
    _waistController.dispose();
    _bodyFatController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    final weight = double.tryParse(_weightController.text.trim());
    if (weight == null) return;
    Navigator.of(context).pop(
      _ProgressFormResult(
        date: _date,
        weightKg: weight,
        waistCm: double.tryParse(_waistController.text.trim()),
        bodyFatPercentage: double.tryParse(_bodyFatController.text.trim()),
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.addProgressCta, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.progressDateLabel),
              subtitle: Text(DateFormat.yMMMd().format(_date)),
              trailing: const Icon(Icons.calendar_today, size: 18),
              onTap: _pickDate,
            ),
            TextField(
              controller: _weightController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l10n.progressWeightLabel),
            ),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text(l10n.progressMoreDetailsTitle, style: Theme.of(context).textTheme.labelLarge),
                children: [
                  TextField(
                    controller: _waistController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: l10n.progressWaistLabel),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bodyFatController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: l10n.progressBodyFatLabel),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _noteController,
                    decoration: InputDecoration(labelText: l10n.progressNoteLabel),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(onPressed: _submit, child: Text(l10n.progressSaveCta)),
            ),
          ],
        ),
      ),
    );
  }
}
