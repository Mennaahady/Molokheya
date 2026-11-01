import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/format_date.dart';

import '../../core/nutrition/meal_rating_service.dart';
import '../../core/nutrition/nutrition_constants.dart';
import '../../core/nutrition/personalized_weekly_plan_generator.dart';
import '../../core/nutrition/progress_service.dart';
import '../../core/nutrition/plan_kitchens.dart';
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
import '../../widgets/shop_front.dart';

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

    // All three captured before the first await, for the same reason:
    // this section sits inside the router's ShellRoute, so
    // Navigator.of(context) is the *tab's* navigator while showDialog
    // pushes the loading modal onto the root. Popping the tab's navigator
    // closed the hub page itself and left a black screen behind an
    // undismissable modal, which is the "black screen on save" report of
    // 2026-09-23. Saving the profile also rebuilds this widget, so nothing
    // below may depend on `mounted` to close the modal or say it failed.
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;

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

    var loadingModalOpen = false;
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
        loadingModalOpen = true;
        unawaited(BrandedLoadingModal.show(context, title: l10n.needsChangedMessage));

        await ref.read(nutritionProfileRepositoryProvider).save(uid, updatedProfile);
        final pool = buildPlanPool(
          egyptian: await ref.read(mealsProvider.future),
          world: await ref.read(worldMealsProvider.future),
          kitchens: ref.read(planKitchensProvider),
          ratingWeights: ref.read(mealRatingWeightsProvider),
        );
        final currentPlan = ref.read(weeklyPlanProvider).valueOrNull;
        if (currentPlan != null) {
          final regenerated = regenerateFromToday(
            currentPlan: currentPlan,
            meals: pool.meals,
            profile: updatedProfile,
            mealRatingWeights: pool.weights,
          );
          await ref.read(planRepositoryProvider).save(uid, regenerated);
        }

        loadingModalOpen = false;
        rootNavigator.pop(); // close the loading modal
      }

      if (!mounted) return;
      final isPositive = isPositiveProgressMilestone(
        goal: previousProfile.goal,
        previousWeightKg: previousProfile.currentWeightKg,
        updatedWeightKg: result.weightKg,
      );
      if (isPositive) {
        final delta = (previousProfile.currentWeightKg - result.weightKg).abs();
        final message = previousProfile.goal == NutritionGoal.maintain
            ? l10n.progressSteadyMessage
            : l10n.progressCloserToGoalMessage(delta.toStringAsFixed(1));
        await CelebrationModal.show(context, title: l10n.progressCelebrationTitle, message: message);
      }
    } catch (_) {
      // A stuck modal is worse than a failed save: it cannot be dismissed
      // and the only way out is killing the app.
      if (loadingModalOpen) rootNavigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.progressSaveFailed)));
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

    // Reads from the weight actually on screen, not profile.currentWeightKg,
    // so the line can never disagree with the stat sitting next to it.
    final pace = goalWeightPace(widget.profile, currentWeight);
    final paceLine = pace == null
        ? null
        : pace.reached
            ? l10n.goalWeightReachedNote
            : _paceText(l10n, pace.daysRemaining!);

    return ShopCard(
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
              if (paceLine != null) ...[
                const SizedBox(height: 10),
                Text(
                  paceLine,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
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
                      Expanded(child: Text(formatShortDate(context, entry.date))),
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

  /// Weeks read naturally for about a quarter; past that the number stops
  /// meaning anything ("about 63 weeks") and months are easier to hold.
  static String _paceText(AppLocalizations l10n, int days) {
    final weeks = (days / 7).round();
    if (weeks <= 12) return l10n.timeToGoalWeeks(weeks < 1 ? 1 : weeks);
    return l10n.timeToGoalMonths((days / 30.44).round());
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

  // Bounds for the optional measurements. The profile form already guards
  // weight; these two had none, and a tester saved a 20,000 cm waist and
  // 200% body fat without a word from the app (2026-09-23).
  static const double _minWaistCm = 30;
  static const double _maxWaistCm = 250;
  static const double _minBodyFatPercent = 1;
  static const double _maxBodyFatPercent = 75;

  /// Null when the field is blank (optional) or in range; the message
  /// otherwise. Weight is the one required field, and blank is not an
  /// error there, just not yet valid.
  String? _weightError(AppLocalizations l10n) {
    final text = _weightController.text.trim();
    if (text.isEmpty) return null;
    final value = double.tryParse(text);
    if (value == null ||
        value < NutritionConstants.profileMinWeightKg ||
        value > NutritionConstants.profileMaxWeightKg) {
      return l10n.nutritionWeightRangeError(
        NutritionConstants.profileMinWeightKg.round(),
        NutritionConstants.profileMaxWeightKg.round(),
      );
    }
    return null;
  }

  String? _waistError(AppLocalizations l10n) {
    final text = _waistController.text.trim();
    if (text.isEmpty) return null;
    final value = double.tryParse(text);
    if (value == null || value < _minWaistCm || value > _maxWaistCm) {
      return l10n.progressWaistRangeError(_minWaistCm.round(), _maxWaistCm.round());
    }
    return null;
  }

  String? _bodyFatError(AppLocalizations l10n) {
    final text = _bodyFatController.text.trim();
    if (text.isEmpty) return null;
    final value = double.tryParse(text);
    if (value == null || value < _minBodyFatPercent || value > _maxBodyFatPercent) {
      return l10n.progressBodyFatRangeError(_minBodyFatPercent.round(), _maxBodyFatPercent.round());
    }
    return null;
  }

  bool _canSubmit(AppLocalizations l10n) =>
      double.tryParse(_weightController.text.trim()) != null &&
      _weightError(l10n) == null &&
      _waistError(l10n) == null &&
      _bodyFatError(l10n) == null;

  void _submit() {
    if (!_canSubmit(widget.l10n)) return;
    final weight = double.parse(_weightController.text.trim());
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
      // Scrollable, because with the keyboard up and the extra fields
      // expanded the column was taller than the space left, and the save
      // button was painted outside the card (tester screenshot,
      // 2026-09-23). The dialog now shrinks to the viewport and the
      // content scrolls inside it.
      child: SingleChildScrollView(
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
              subtitle: Text(formatShortDate(context, _date)),
              trailing: const Icon(Icons.calendar_today, size: 18),
              onTap: _pickDate,
            ),
            TextField(
              controller: _weightController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.progressWeightLabel,
                errorText: _weightError(l10n),
              ),
              onChanged: (_) => setState(() {}),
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
                    decoration: InputDecoration(
                      labelText: l10n.progressWaistLabel,
                      errorText: _waistError(l10n),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bodyFatController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.progressBodyFatLabel,
                      errorText: _bodyFatError(l10n),
                    ),
                    onChanged: (_) => setState(() {}),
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
              child: FilledButton(
                onPressed: _canSubmit(l10n) ? _submit : null,
                child: Text(l10n.progressSaveCta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
