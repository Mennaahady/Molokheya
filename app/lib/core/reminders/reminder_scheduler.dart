import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/cooked_meal_repository.dart';
import '../../data/repositories/nutrition_profile_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../l10n/app_localizations.dart';
import '../localization/locale_controller.dart';
import '../subscription/subscription_service.dart';
import 'notification_service.dart';
import 'reminder_plan.dart';
import 'reminder_settings_controller.dart';

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>(
        (ref) => ReminderNotificationService());

/// Bumped when the app comes back to the foreground, so the 7-day window
/// is rebuilt from "now" every time someone opens the app. That rebuild is
/// what makes reminders stop on their own for someone who has left.
final reminderRefreshTickProvider = StateProvider<int>((ref) => 0);

/// Whether the system currently allows notifications. Re-checked whenever
/// the app returns to the foreground, which is when someone has just been in
/// their phone's settings. Null while the first check is still running.
final reminderPermissionProvider = FutureProvider.autoDispose<bool>((ref) {
  ref.watch(reminderRefreshTickProvider);
  return ref
      .watch(reminderNotificationServiceProvider)
      .permissionGrantedAfterSettling();
});

/// The reminder texts for a language, built from the same arb strings as the
/// rest of the app so English and Arabic cannot drift apart.
Future<
    ({
      ReminderText Function(ReminderKind) textFor,
      ReminderChannelText channel
    })> reminderTextsFor(
  Locale locale,
) async {
  final l10n = await AppLocalizations.delegate.load(locale);
  ReminderText textFor(ReminderKind kind) => switch (kind) {
        ReminderKind.idea => ReminderText(
            title: l10n.reminderIdeaTitle, body: l10n.reminderIdeaBody),
        ReminderKind.cookedLog => ReminderText(
            title: l10n.reminderCookedTitle, body: l10n.reminderCookedBody),
        ReminderKind.progress => ReminderText(
            title: l10n.reminderProgressTitle, body: l10n.reminderProgressBody),
      };
  return (
    textFor: textFor,
    channel: ReminderChannelText(
      channelName: l10n.reminderChannelName,
      channelDescription: l10n.reminderChannelDescription,
    ),
  );
}

/// Watched once from the signed-in app shell. Whenever anything the plan
/// depends on changes, the whole schedule is rebuilt and replaced.
///
/// It is a plain provider that returns nothing: its job is the side effect.
final reminderSchedulerProvider = Provider.autoDispose<void>((ref) {
  final settings = ref.watch(reminderSettingsProvider);
  final cooked = ref.watch(cookedMealsProvider).valueOrNull ?? const [];
  final progress = ref.watch(progressEntriesProvider).valueOrNull ?? const [];
  final isPremium = ref.watch(isPremiumProvider);
  final profile = ref.watch(nutritionProfileProvider).valueOrNull;
  final locale = ref.watch(localeControllerProvider) ?? const Locale('en');
  ref.watch(reminderRefreshTickProvider);
  final service = ref.watch(reminderNotificationServiceProvider);
  var active = true;
  ref.onDispose(() {
    active = false;
    unawaited(service.cancelAll());
  });

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final cookedToday = cooked.any((entry) {
    final at = entry.cookedAt;
    return DateTime(at.year, at.month, at.day) == today;
  });
  DateTime? lastProgress;
  for (final entry in progress) {
    if (lastProgress == null || entry.date.isAfter(lastProgress)) {
      lastProgress = entry.date;
    }
  }

  final plan = buildReminderPlan(
    now: now,
    settings: settings,
    cookedLoggedToday: cookedToday,
    lastProgressAt: lastProgress,
    progressEligible: isPremium && profile != null,
  );

  unawaited(() async {
    final texts = await reminderTextsFor(locale);
    if (!active) return;
    await service.apply(
        plan: plan, textFor: texts.textFor, channel: texts.channel);
  }());
});
