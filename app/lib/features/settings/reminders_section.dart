import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/locale_controller.dart';
import '../../core/reminders/notification_service.dart' show ReminderText;
import '../../core/reminders/reminder_plan.dart';
import '../../core/reminders/reminder_scheduler.dart';
import '../../core/reminders/reminder_settings_controller.dart';
import '../../core/subscription/subscription_service.dart';
import '../../l10n/app_localizations.dart';

/// Settings: the three reminders, each with its own switch and time.
///
/// Turning one on is what raises the system permission prompt, so the prompt
/// arrives with a reason in front of it rather than at launch. If the person
/// says no, the switch stays off and a snackbar points at the system page.
class RemindersSection extends ConsumerWidget {
  const RemindersSection({super.key});

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The web build has no scheduler, so there is nothing to configure.
    if (!_supported) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(reminderSettingsProvider);
    final isPremium = ref.watch(isPremiumProvider);
    final theme = Theme.of(context);

    // Keep the switches honest. If the system permission has been taken
    // away since they were turned on, they are turned off here, so the
    // screen never says "on" for a reminder that cannot appear.
    ref.listen<AsyncValue<bool>>(reminderPermissionProvider, (_, next) {
      // Only a finished check counts. While a refresh is running the provider
      // still carries its previous value, which would switch a reminder off
      // the instant after permission was granted.
      if (next is AsyncData<bool> && next.value == false && ref.read(reminderSettingsProvider).anyEnabled) {
        ref.read(reminderSettingsProvider.notifier).disableAll();
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.remindersSectionTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(
          l10n.remindersSectionSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        _ReminderRow(
          kind: ReminderKind.idea,
          label: l10n.reminderIdeaLabel,
          hint: l10n.reminderIdeaHint,
          config: settings.idea,
        ),
        _ReminderRow(
          kind: ReminderKind.cookedLog,
          label: l10n.reminderCookedLabel,
          hint: l10n.reminderCookedHint,
          config: settings.cookedLog,
        ),
        // Progress lives in the Molokheya+ profile, so the switch is only
        // shown to people who have it.
        if (isPremium)
          _ReminderRow(
            kind: ReminderKind.progress,
            label: l10n.reminderProgressLabel,
            hint: l10n.reminderProgressHint,
            config: settings.progress,
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.notifications_active_outlined, size: 18),
            label: Text(l10n.reminderSendTest),
            onPressed: () => _sendTest(context, ref),
          ),
        ),
      ],
    );
  }

  Future<void> _sendTest(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final service = ref.read(reminderNotificationServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    final locale = ref.read(localeControllerProvider) ?? const Locale('en');
    messenger.hideCurrentSnackBar();

    final granted = await service.requestPermission();
    if (!granted) {
      messenger.showSnackBar(_deniedSnackBar(l10n, service.openSystemSettings));
      return;
    }
    final texts = await reminderTextsFor(locale);
    await service.showTest(
      text: ReminderText(title: l10n.reminderTestTitle, body: l10n.reminderTestBody),
      channel: texts.channel,
    );
  }
}

SnackBar _deniedSnackBar(AppLocalizations l10n, Future<void> Function() openSettings) => SnackBar(
      content: Text(l10n.reminderPermissionDenied),
      action: SnackBarAction(label: l10n.reminderOpenSettings, onPressed: openSettings),
    );

class _ReminderRow extends ConsumerWidget {
  final ReminderKind kind;
  final String label;
  final String hint;
  final ReminderConfig config;

  const _ReminderRow({
    required this.kind,
    required this.label,
    required this.hint,
    required this.config,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodyLarge),
                Text(
                  hint,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (config.enabled)
            TextButton(
              onPressed: () => _pickTime(context, ref),
              // 24-hour digits only: no AM/PM letters to flip in Arabic.
              child: Text(config.time.toString()),
            ),
          Switch(
            value: config.enabled,
            onChanged: (value) => _toggle(context, ref, value),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool value) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(reminderNotificationServiceProvider);
    final controller = ref.read(reminderSettingsProvider.notifier);

    // A "notifications are off" message from an earlier attempt must not
    // stay on screen once the switch has actually worked.
    messenger.hideCurrentSnackBar();

    if (value) {
      final granted = await service.requestPermission();
      if (!granted) {
        messenger.showSnackBar(_deniedSnackBar(l10n, service.openSystemSettings));
        return;
      }
    }
    await controller.update(kind, config.copyWith(enabled: value));
    ref.invalidate(reminderPermissionProvider);
  }

  Future<void> _pickTime(BuildContext context, WidgetRef ref) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: config.time.hour, minute: config.time.minute),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    await ref
        .read(reminderSettingsProvider.notifier)
        .update(kind, config.copyWith(time: ReminderTime(picked.hour, picked.minute)));
  }
}
