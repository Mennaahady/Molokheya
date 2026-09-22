import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/nutrition/meal_rating_service.dart';
import '../../core/nutrition/nutrition_calculation_service.dart';
import '../../core/nutrition/nutrition_constants.dart';
import '../../core/nutrition/personalized_weekly_plan_generator.dart';
import '../../core/nutrition/plan_invalidation.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../../data/models/ingredient.dart';
import '../../data/models/nutrition_plan_generation_context.dart';
import '../../data/models/nutrition_profile.dart';
import '../../data/repositories/ingredient_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/plan_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/branded_loading_modal.dart';
import '../../widgets/format_cost.dart';
import '../../widgets/format_nutrition_units.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/nutrition_labels.dart';
import '../../widgets/premium_guard.dart';
import '../../widgets/textured_scaffold.dart';

/// Create/edit form for [NutritionProfile]. A single screen handles both
/// states (no profile yet vs editing an existing one) — the form just
/// starts blank in the first case and pre-filled in the second, since the
/// fields themselves are identical either way.
class NutritionProfileScreen extends ConsumerStatefulWidget {
  const NutritionProfileScreen({super.key});

  @override
  ConsumerState<NutritionProfileScreen> createState() => _NutritionProfileScreenState();
}

class _NutritionProfileScreenState extends ConsumerState<NutritionProfileScreen> {
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _targetWeightController = TextEditingController();

  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  final _fiberController = TextEditingController();
  final _sodiumLimitController = TextEditingController();
  final _sugarLimitController = TextEditingController();
  final _satFatLimitController = TextEditingController();
  final _budgetAmountController = TextEditingController();

  BiologicalSex _sex = BiologicalSex.female;
  BudgetPeriod _budgetPeriod = BudgetPeriod.perDay;
  ActivityLevel _activityLevel = ActivityLevel.sedentary;
  NutritionGoal _goal = NutritionGoal.maintain;
  bool _manualMode = false;

  bool _isUnder18 = false;
  bool _isPregnant = false;
  bool _hasMedicalDiet = false;

  final Map<String, bool> _allergies = {};
  final Map<String, bool> _preferences = {};
  final Map<String, bool> _religious = {};
  final List<String> _excludedIngredientIds = [];
  final List<String> _dislikedIngredientIds = [];

  CalorieCalculationResult? _lastCalculation;
  bool _initialized = false;

  /// True only when this screen opened with no existing profile — captured
  /// once at init so _save() can tell "first-time creation" apart from
  /// "editing an existing profile" (the auto-generated first week plan
  /// only makes sense for the former; overwriting an established plan
  /// every time someone tweaks their weight would be a bad surprise).
  bool _isNewProfile = true;

  /// Guards against a double-tap on Save firing generation twice, and
  /// against navigating away mid-generation leaving a dangling await.
  bool _isSaving = false;

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _fiberController.dispose();
    _sodiumLimitController.dispose();
    _sugarLimitController.dispose();
    _satFatLimitController.dispose();
    _budgetAmountController.dispose();
    super.dispose();
  }

  void _initFromProfile(NutritionProfile? profile) {
    if (_initialized) return;
    _initialized = true;
    _isNewProfile = profile == null;
    if (profile == null) {
      _recalculate();
      return;
    }
    _ageController.text = '${profile.age}';
    _heightController.text = _formatNum(profile.heightCm);
    _weightController.text = _formatNum(profile.currentWeightKg);
    if (profile.targetWeightKg != null) _targetWeightController.text = _formatNum(profile.targetWeightKg!);
    _sex = profile.sex;
    _activityLevel = profile.activityLevel;
    _goal = profile.goal;
    _manualMode = profile.targetsAreManual;
    _isUnder18 = profile.isUnder18;
    _isPregnant = profile.isPregnantOrBreastfeeding;
    _hasMedicalDiet = profile.hasMedicallyPrescribedDiet;
    _allergies.addAll(profile.dietaryPreferences.allergiesAndIntolerances);
    _preferences.addAll(profile.dietaryPreferences.dietaryPreferenceKinds);
    _religious.addAll(profile.dietaryPreferences.religiousPreferences);
    _excludedIngredientIds.addAll(profile.dietaryPreferences.excludedIngredientIds);
    _dislikedIngredientIds.addAll(profile.dietaryPreferences.dislikedIngredientIds);
    _caloriesController.text = _formatNum(profile.targets.calories);
    _proteinController.text = _formatNum(profile.targets.proteinGrams);
    _carbsController.text = _formatNum(profile.targets.carbsGrams);
    _fatController.text = _formatNum(profile.targets.fatGrams);
    _fiberController.text = _formatNum(profile.targets.fiberGrams);
    if (profile.targets.sodiumLimitMg != null) _sodiumLimitController.text = _formatNum(profile.targets.sodiumLimitMg!);
    if (profile.targets.sugarLimitG != null) _sugarLimitController.text = _formatNum(profile.targets.sugarLimitG!);
    if (profile.targets.satFatLimitG != null) _satFatLimitController.text = _formatNum(profile.targets.satFatLimitG!);
    if (profile.targets.budgetAmountEgp != null) {
      _budgetAmountController.text = _formatNum(profile.targets.budgetAmountEgp!);
    }
    _budgetPeriod = profile.targets.budgetPeriod ?? BudgetPeriod.perDay;
    _recalculate();
  }

  String _formatNum(double value) => value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(1);

  double? _parse(TextEditingController c) => double.tryParse(c.text.trim());

  String _budgetPeriodLabel(AppLocalizations l10n, BudgetPeriod period) {
    switch (period) {
      case BudgetPeriod.perMeal:
        return l10n.nutritionBudgetPeriodMeal;
      case BudgetPeriod.perDay:
        return l10n.nutritionBudgetPeriodDay;
      case BudgetPeriod.perWeek:
        return l10n.nutritionBudgetPeriodWeek;
      case BudgetPeriod.perMonth:
        return l10n.nutritionBudgetPeriodMonth;
    }
  }

  bool get _blockAutoCalculation => shouldBlockAutomaticGoalCalculation(
        isUnder18: _isUnder18,
        isPregnantOrBreastfeeding: _isPregnant,
        hasMedicallyPrescribedDiet: _hasMedicalDiet,
      );

  /// Null when valid (including "not entered yet", so a blank required
  /// field before the user has typed anything doesn't flash an error) —
  /// non-null is the message to show. These are the only gate against
  /// physiologically impossible inputs (negative age, 0kg weight, a 999cm
  /// height) reaching [calculateCalorieTarget], which has no bounds
  /// checking of its own and will otherwise compute — and this screen will
  /// happily save — a nonsense calorie target from nonsense inputs.
  String? _ageError(AppLocalizations l10n) {
    final text = _ageController.text.trim();
    if (text.isEmpty) return null;
    final age = int.tryParse(text);
    if (age == null || age < NutritionConstants.profileMinAge || age > NutritionConstants.profileMaxAge) {
      return l10n.nutritionAgeRangeError(NutritionConstants.profileMinAge, NutritionConstants.profileMaxAge);
    }
    return null;
  }

  String? _heightError(AppLocalizations l10n) {
    final text = _heightController.text.trim();
    if (text.isEmpty) return null;
    final height = double.tryParse(text);
    if (height == null ||
        height < NutritionConstants.profileMinHeightCm ||
        height > NutritionConstants.profileMaxHeightCm) {
      return l10n.nutritionHeightRangeError(
        NutritionConstants.profileMinHeightCm.round(),
        NutritionConstants.profileMaxHeightCm.round(),
      );
    }
    return null;
  }

  String? _weightError(AppLocalizations l10n, TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) return null;
    final weight = double.tryParse(text);
    if (weight == null ||
        weight < NutritionConstants.profileMinWeightKg ||
        weight > NutritionConstants.profileMaxWeightKg) {
      return l10n.nutritionWeightRangeError(
        NutritionConstants.profileMinWeightKg.round(),
        NutritionConstants.profileMaxWeightKg.round(),
      );
    }
    return null;
  }

  /// Gates the Save button — required fields must be both present and
  /// in-range; the optional target weight only needs to be in-range if set.
  bool get _isFormValid {
    final l10n = AppLocalizations.of(context)!;
    if (_ageController.text.trim().isEmpty ||
        _heightController.text.trim().isEmpty ||
        _weightController.text.trim().isEmpty) {
      return false;
    }
    return _ageError(l10n) == null &&
        _heightError(l10n) == null &&
        _weightError(l10n, _weightController) == null &&
        _weightError(l10n, _targetWeightController) == null;
  }

  void _recalculate() {
    final l10n = AppLocalizations.of(context)!;
    final age = int.tryParse(_ageController.text.trim());
    final height = _parse(_heightController);
    final weight = _parse(_weightController);
    if (age == null ||
        height == null ||
        weight == null ||
        _ageError(l10n) != null ||
        _heightError(l10n) != null ||
        _weightError(l10n, _weightController) != null) {
      setState(() => _lastCalculation = null);
      return;
    }
    final result = calculateCalorieTarget(
      sex: _sex,
      weightKg: weight,
      heightCm: height,
      age: age,
      activityLevel: _activityLevel,
      goal: _goal,
    );
    setState(() => _lastCalculation = result);
    if (!_manualMode && !_blockAutoCalculation) {
      final macros = suggestMacroTargets(result.recommendedCalories);
      _caloriesController.text = _formatNum(macros.calories);
      _proteinController.text = _formatNum(macros.proteinGrams);
      _carbsController.text = _formatNum(macros.carbsGrams);
      _fatController.text = _formatNum(macros.fatGrams);
      _fiberController.text = _formatNum(macros.fiberGrams);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final targets = NutritionTargets(
      calories: _parse(_caloriesController) ?? 2000,
      proteinGrams: _parse(_proteinController) ?? 0,
      carbsGrams: _parse(_carbsController) ?? 0,
      fatGrams: _parse(_fatController) ?? 0,
      fiberGrams: _parse(_fiberController) ?? 0,
      sodiumLimitMg: _parse(_sodiumLimitController),
      sugarLimitG: _parse(_sugarLimitController),
      satFatLimitG: _parse(_satFatLimitController),
      budgetAmountEgp: _parse(_budgetAmountController),
      budgetPeriod: _parse(_budgetAmountController) != null ? _budgetPeriod : null,
    );
    final profile = NutritionProfile(
      age: int.tryParse(_ageController.text.trim()) ?? 0,
      heightCm: _parse(_heightController) ?? 0,
      currentWeightKg: _parse(_weightController) ?? 0,
      targetWeightKg: _parse(_targetWeightController),
      sex: _sex,
      activityLevel: _activityLevel,
      goal: _goal,
      targetsAreManual: _manualMode || _blockAutoCalculation,
      targets: targets,
      dietaryPreferences: DietaryPreferences(
        allergiesAndIntolerances: Map.of(_allergies),
        dietaryPreferenceKinds: Map.of(_preferences),
        religiousPreferences: Map.of(_religious),
        excludedIngredientIds: List.of(_excludedIngredientIds),
        dislikedIngredientIds: List.of(_dislikedIngredientIds),
      ),
      isUnder18: _isUnder18,
      isPregnantOrBreastfeeding: _isPregnant,
      hasMedicallyPrescribedDiet: _hasMedicalDiet,
      mealSlotShare: const {},
      lastUpdated: DateTime.now(),
    );

    // Captured before the save overwrites it — this is the "old" side of
    // the comparison that decides whether the plan is actually stale. Read
    // fresh here rather than relying on whatever _initFromProfile saw at
    // screen-open time, in case something changed the stored profile since.
    final previousProfile = ref.read(nutritionProfileProvider).valueOrNull;

    final uid = ref.read(currentUidProvider);
    try {
      await ref.read(nutritionProfileRepositoryProvider).save(uid, profile);
    } catch (_) {
      if (mounted) setState(() => _isSaving = false);
      return;
    }
    if (!mounted) return;

    final invalidationReason = getPlanInvalidationReason(oldProfile: previousProfile, newProfile: profile);
    if (invalidationReason == PlanInvalidationReason.none) {
      // Nothing that affects the plan actually changed (e.g. Custom mode
      // with only weight/activity/goal edited) — save and return to the
      // dashboard without touching the plan or showing a loading modal.
      setState(() => _isSaving = false);
      context.go('/nutrition');
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    final isNew = _isNewProfile;
    unawaited(
      BrandedLoadingModal.show(
        context,
        title: isNew ? l10n.creatingPersonalizedPlanMessage : l10n.updatingPlanMessage,
        subtitle: isNew ? l10n.creatingPersonalizedPlanSubtitle : null,
      ),
    );

    try {
      await _regeneratePlan(uid, profile);
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop(); // close the loading modal
      setState(() => _isSaving = false);
      _showGenerationError(profile);
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pop(); // close the loading modal
    setState(() => _isSaving = false);
    // The generated plan itself lives on the Home tab now (see
    // NutritionHubScreen), so that — not this Profile tab — is where a
    // freshly (re)generated plan is actually worth landing on.
    context.go('/home', extra: const {'justGenerated': true});
  }

  void _showGenerationError(NutritionProfile profile) {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.planGenerationErrorMessage),
        backgroundColor: Theme.of(context).colorScheme.error,
        action: SnackBarAction(
          label: l10n.retryCta,
          textColor: Theme.of(context).colorScheme.onError,
          onPressed: _save,
        ),
      ),
    );
  }

  Future<void> _regeneratePlan(String uid, NutritionProfile profile) async {
    final meals = await ref.read(mealsProvider.future);
    final generatedPlan = generatePersonalizedWeeklyPlan(
      meals: meals,
      profile: profile,
      mealRatingWeights: ref.read(mealRatingWeightsProvider),
    )
        .withGeneratedWeekStart(currentWeekStartId())
        .withGenerationContext(NutritionPlanGenerationContext.fromProfile(profile));
    await ref.read(planRepositoryProvider).save(uid, generatedPlan);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.nutritionDeleteCta),
        content: Text(l10n.nutritionDeleteConfirmMessage),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(l10n.delete)),
        ],
      ),
    );
    if (confirmed != true) return;
    final uid = ref.read(currentUidProvider);
    await ref.read(nutritionProfileRepositoryProvider).delete(uid);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;
    final profileAsync = ref.watch(nutritionProfileProvider);
    final ingredients = ref.watch(ingredientsProvider).valueOrNull ?? const <Ingredient>[];

    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(l10n.nutritionProfileTitle)),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(error.toString())),
        data: (profile) {
          _initFromProfile(profile);
          return PremiumGuard(
            featureTitle: l10n.nutritionProfileTitle,
            showBlurredPreview: false,
            child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _disclaimerCard(l10n),
              const SizedBox(height: 20),
              _sectionCard(l10n.nutritionSectionBasicInfo, [
                _numberField(
                  _ageController,
                  l10n.nutritionAge,
                  onChanged: (_) => _recalculate(),
                  errorText: _ageError(l10n),
                ),
                _numberField(
                  _heightController,
                  l10n.nutritionHeightCm,
                  onChanged: (_) => _recalculate(),
                  errorText: _heightError(l10n),
                ),
                _numberField(
                  _weightController,
                  l10n.nutritionCurrentWeightKg,
                  onChanged: (_) => _recalculate(),
                  errorText: _weightError(l10n, _weightController),
                ),
                _numberField(
                  _targetWeightController,
                  l10n.nutritionTargetWeightKg,
                  onChanged: (_) => setState(() {}),
                  errorText: _weightError(l10n, _targetWeightController),
                ),
                const SizedBox(height: 8),
                Text(l10n.nutritionSex, style: Theme.of(context).textTheme.labelLarge),
                Text(l10n.nutritionSexNote, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                SegmentedButton<BiologicalSex>(
                  segments: [
                    ButtonSegment(value: BiologicalSex.female, label: Text(l10n.nutritionSexFemale)),
                    ButtonSegment(value: BiologicalSex.male, label: Text(l10n.nutritionSexMale)),
                  ],
                  selected: {_sex},
                  onSelectionChanged: (s) => setState(() {
                    _sex = s.first;
                    _recalculate();
                  }),
                ),
              ]),
              const SizedBox(height: 16),
              _sectionCard(l10n.nutritionActivityLevelTitle, [
                RadioGroup<ActivityLevel>(
                  groupValue: _activityLevel,
                  onChanged: (v) => setState(() {
                    _activityLevel = v!;
                    _recalculate();
                  }),
                  child: Column(
                    children: [
                      for (final level in ActivityLevel.values)
                        RadioListTile<ActivityLevel>(
                          contentPadding: EdgeInsets.zero,
                          value: level,
                          title: Text(activityLevelLabel(l10n, level)),
                          subtitle: Text(activityLevelDescription(l10n, level)),
                        ),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              _sectionCard(l10n.nutritionGoalTitle, [
                RadioGroup<NutritionGoal>(
                  groupValue: _goal,
                  onChanged: (v) => setState(() {
                    _goal = v!;
                    if (v == NutritionGoal.custom) _manualMode = true;
                    _recalculate();
                  }),
                  child: Column(
                    children: [
                      for (final goal in NutritionGoal.values)
                        RadioListTile<NutritionGoal>(
                          contentPadding: EdgeInsets.zero,
                          value: goal,
                          title: Text(nutritionGoalLabel(l10n, goal)),
                        ),
                    ],
                  ),
                ),
                const Divider(),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _isUnder18,
                  onChanged: (v) => setState(() {
                    _isUnder18 = v ?? false;
                    _recalculate();
                  }),
                  title: Text(l10n.nutritionUnder18Label),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _isPregnant,
                  onChanged: (v) => setState(() {
                    _isPregnant = v ?? false;
                    _recalculate();
                  }),
                  title: Text(l10n.nutritionPregnantLabel),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _hasMedicalDiet,
                  onChanged: (v) => setState(() {
                    _hasMedicalDiet = v ?? false;
                    _recalculate();
                  }),
                  title: Text(l10n.nutritionMedicalDietLabel),
                ),
                if (_blockAutoCalculation)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l10n.nutritionSafetyRedirectMessage,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
              if (_lastCalculation != null && !_blockAutoCalculation)
                _collapsibleSectionCard(
                  title: l10n.nutritionCalculationExplanationTitle,
                  subtitle: l10n.nutritionSeeCalculationSubtitle,
                  children: [_calculationExplanationBody(l10n)],
                ),
              const SizedBox(height: 16),
              _sectionCard(l10n.nutritionCalculatedTargetTitle, [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _manualMode,
                  onChanged: _goal == NutritionGoal.custom
                      ? null
                      : (v) => setState(() {
                            _manualMode = v;
                            if (!v) _recalculate();
                          }),
                  title: Text(l10n.nutritionManualModeToggle),
                ),
                if (_manualMode) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.customTargetsExplanationNote,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 8),
                _numberField(_caloriesController, l10n.nutritionDailyCalories),
                _numberField(_proteinController, l10n.nutritionDailyProtein),
                _numberField(_carbsController, l10n.nutritionDailyCarbs),
                _numberField(_fatController, l10n.nutritionDailyFat),
                _numberField(_fiberController, l10n.nutritionDailyFiber),
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: Text(l10n.nutritionAdvancedLimitsTitle, style: Theme.of(context).textTheme.labelLarge),
                    children: [
                      _numberField(_sodiumLimitController, l10n.nutritionSodiumLimit),
                      _numberField(_sugarLimitController, l10n.nutritionSugarLimit),
                      _numberField(_satFatLimitController, l10n.nutritionSatFatLimit),
                    ],
                  ),
                ),
                Text(l10n.nutritionEstimateNotPrescription, style: Theme.of(context).textTheme.bodySmall),
              ]),
              const SizedBox(height: 16),
              _collapsibleSectionCard(
                title: l10n.nutritionBudgetSectionTitle,
                subtitle: _parse(_budgetAmountController) == null
                    ? l10n.nutritionNoneSelected
                    : '${formatCostEgp(l10n, _parse(_budgetAmountController)!)} / ${_budgetPeriodLabel(l10n, _budgetPeriod)}',
                initiallyExpanded: _budgetAmountController.text.isNotEmpty,
                children: [
                  Text(
                    l10n.nutritionBudgetSubtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  _numberField(_budgetAmountController, l10n.nutritionBudgetAmountLabel,
                      onChanged: (_) => setState(() {})),
                  Text(l10n.nutritionBudgetPeriodLabel, style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<BudgetPeriod>(
                    segments: [
                      for (final period in BudgetPeriod.values)
                        ButtonSegment(value: period, label: Text(_budgetPeriodLabel(l10n, period))),
                    ],
                    selected: {_budgetPeriod},
                    onSelectionChanged: (selected) => setState(() => _budgetPeriod = selected.first),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _collapsibleSectionCard(
                title: l10n.nutritionAllergiesTitle,
                subtitle: _allergies.isEmpty ? l10n.nutritionNoneSelected : l10n.nutritionSelectedCount(_allergies.length),
                initiallyExpanded: _allergies.isNotEmpty,
                children: [
                  Text(
                    l10n.nutritionAllergiesSubtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  _chipWrap([
                    for (final allergy in AllergyOrIntolerance.values)
                      _restrictionChip(_allergyLabel(l10n, allergy), allergy.name, _allergies, defaultStrict: true),
                  ]),
                ],
              ),
              const SizedBox(height: 16),
              _collapsibleSectionCard(
                title: l10n.nutritionPreferencesTitle,
                subtitle:
                    _preferences.isEmpty ? l10n.nutritionNoneSelected : l10n.nutritionSelectedCount(_preferences.length),
                initiallyExpanded: _preferences.isNotEmpty,
                children: [
                  Text(
                    l10n.nutritionPreferencesSubtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  _chipWrap([
                    for (final kind in DietaryPreferenceKind.values)
                      _restrictionChip(_preferenceLabel(l10n, kind), kind.name, _preferences, defaultStrict: false),
                  ]),
                ],
              ),
              const SizedBox(height: 16),
              _collapsibleSectionCard(
                title: l10n.nutritionReligiousTitle,
                subtitle: _religious.isEmpty ? l10n.nutritionNoneSelected : l10n.nutritionSelectedCount(_religious.length),
                initiallyExpanded: _religious.isNotEmpty,
                children: [
                  Text(
                    l10n.nutritionReligiousSubtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  _chipWrap([
                    for (final pref in ReligiousOrIngredientPreference.values)
                      _restrictionChip(_religiousLabel(l10n, pref), pref.name, _religious, defaultStrict: true),
                  ]),
                ],
              ),
              const SizedBox(height: 16),
              _sectionCard(l10n.nutritionExcludedIngredientsTitle, [
                Text(
                  l10n.nutritionExcludedIngredientsSubtitle,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                _ingredientChipList(_excludedIngredientIds, ingredients, languageCode),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.nutritionAddIngredient),
                  onPressed: () => _addIngredient(_excludedIngredientIds, ingredients, languageCode),
                ),
              ]),
              const SizedBox(height: 16),
              _sectionCard(l10n.nutritionDislikedIngredientsTitle, [
                Text(
                  l10n.nutritionDislikedIngredientsSubtitle,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                _ingredientChipList(_dislikedIngredientIds, ingredients, languageCode),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.nutritionAddIngredient),
                  onPressed: () => _addIngredient(_dislikedIngredientIds, ingredients, languageCode),
                ),
              ]),
              const SizedBox(height: 24),
              FilledButton(onPressed: _isSaving || !_isFormValid ? null : _save, child: Text(l10n.nutritionSaveCta)),
              if (profile != null) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _delete,
                  style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  child: Text(l10n.nutritionDeleteCta),
                ),
              ],
            ],
            ),
          );
        },
      ),
    );
  }

  Widget _disclaimerCard(AppLocalizations l10n) {
    return Card(
      color: AppTheme.accentGold.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.nutritionDisclaimerTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(l10n.nutritionDisclaimerBody, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _numberField(
    TextEditingController controller,
    String label, {
    ValueChanged<String>? onChanged,
    String? errorText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, errorText: errorText),
        onChanged: onChanged,
      ),
    );
  }

  /// A collapsed-by-default section — used for anything optional or
  /// supplementary (an already-completed calculation's breakdown, a long
  /// list of mostly-not-applicable choices) so a first-time visitor sees a
  /// short one-line summary instead of the whole thing expanded. Defaults
  /// open when [initiallyExpanded] is true, e.g. someone returning to a
  /// section they've already made selections in.
  Widget _collapsibleSectionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          subtitle: Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          initiallyExpanded: initiallyExpanded,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _calculationExplanationBody(AppLocalizations l10n) {
    final result = _lastCalculation!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _explanationRow(l10n.nutritionRestingCalories,
            formatKcal(l10n, result.restingCalories.round().toString())),
        _explanationRow(l10n.nutritionActivityAdjustment,
            formatKcal(l10n, result.activityAdjustedCalories.round().toString())),
        _explanationRow(
          l10n.nutritionGoalAdjustment,
          formatKcal(l10n,
              '${result.goalAdjustmentKcal >= 0 ? '+' : ''}${result.goalAdjustmentKcal.round()}'),
        ),
        _explanationRow(l10n.nutritionFinalEstimate,
            formatKcal(l10n, result.recommendedCalories.round().toString())),
      ],
    );
  }

  Widget _explanationRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _chipWrap(List<Widget> chips) => Wrap(spacing: 8, runSpacing: 8, children: chips);

  Widget _restrictionChip(String label, String key, Map<String, bool> store, {required bool defaultStrict}) {
    final isSelected = store.containsKey(key);
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) => setState(() {
        if (selected) {
          store[key] = defaultStrict;
        } else {
          store.remove(key);
        }
      }),
    );
  }

  Widget _ingredientChipList(List<String> ids, List<Ingredient> ingredients, String languageCode) {
    final byId = {for (final i in ingredients) i.id: i};
    if (ids.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final id in ids)
          Chip(
            label: Text(byId[id]?.name(languageCode) ?? id),
            onDeleted: () => setState(() => ids.remove(id)),
          ),
      ],
    );
  }

  Future<void> _addIngredient(List<String> targetList, List<Ingredient> ingredients, String languageCode) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _IngredientPickerDialog(ingredients: ingredients, languageCode: languageCode),
    );
    if (selected != null) setState(() => targetList.add(selected));
  }

  String _allergyLabel(AppLocalizations l10n, AllergyOrIntolerance a) => allergyLabel(l10n, a);

  String _preferenceLabel(AppLocalizations l10n, DietaryPreferenceKind k) => preferenceLabel(l10n, k);

  String _religiousLabel(AppLocalizations l10n, ReligiousOrIngredientPreference p) => religiousLabel(l10n, p);
}

class _IngredientPickerDialog extends StatefulWidget {
  final List<Ingredient> ingredients;
  final String languageCode;

  const _IngredientPickerDialog({required this.ingredients, required this.languageCode});

  @override
  State<_IngredientPickerDialog> createState() => _IngredientPickerDialogState();
}

class _IngredientPickerDialogState extends State<_IngredientPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final normalized = _query.trim().toLowerCase();
    final results = normalized.isEmpty
        ? widget.ingredients
        : widget.ingredients.where((i) => i.name(widget.languageCode).toLowerCase().contains(normalized)).toList();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.cardRadius)),
      child: SizedBox(
        width: 400,
        height: 500,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                autofocus: true,
                decoration: InputDecoration(hintText: l10n.searchIngredientHint, prefixIcon: const Icon(Icons.search)),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final ingredient = results[index];
                    return ListTile(
                      title: Text(ingredient.name(widget.languageCode)),
                      onTap: () => Navigator.of(context).pop(ingredient.id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
