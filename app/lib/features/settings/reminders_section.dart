import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/reminders/notification_service.dart' show ReminderText;
import '../../core/reminders/reminder_plan.dart';
import '../../core/reminders/reminder_scheduler.dart';
import '../../core/reminders/reminder_settings_controller.dart';
import '../../core/subscription/subscription_service.dart';
import '../../l10n/app_localizations.dart';

/// Automatic reminder times and the actual OS notification permission.
class RemindersSection extends ConsumerWidget {
  const RemindersSection({super.key});
  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_supported) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(reminderSettingsProvider);
    final isPremium = ref.watch(isPremiumProvider);
    final permission = ref.watch(reminderPermissionProvider);
    final service = ref.watch(reminderNotificationServiceProvider);
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l10n.remindersSectionTitle, style: theme.textTheme.titleSmall),
      const SizedBox(height: 4),
      Text(l10n.remindersSectionSubtitle, style: theme.textTheme.bodySmall),
      const SizedBox(height: 8),
      _ReminderRow(
          label: l10n.reminderIdeaLabel,
          hint: l10n.reminderIdeaHint,
          config: settings.idea),
      _ReminderRow(
          label: l10n.reminderCookedLabel,
          hint: l10n.reminderCookedHint,
          config: settings.cookedLog),
      if (isPremium)
        _ReminderRow(
            label: l10n.reminderProgressLabel,
            hint: l10n.reminderProgressHint,
            config: settings.progress),
      permission.when(
        data: (granted) => Text(granted
            ? l10n.reminderAutomaticStatus
            : l10n.reminderPermissionDenied),
        error: (_, __) => Text(l10n.reminderPermissionDenied),
        loading: () => const SizedBox.shrink(),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        TextButton.icon(
            icon: const Icon(Icons.settings_outlined, size: 18),
            label: Text(l10n.reminderOpenSettings),
            onPressed: service.openSystemSettings),
        TextButton.icon(
            icon: const Icon(Icons.notifications_active_outlined, size: 18),
            label: Text(l10n.reminderSendTest),
            onPressed: () => _sendTest(context, ref)),
      ]),
    ]);
  }

  Future<void> _sendTest(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final service = ref.read(reminderNotificationServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    final locale = ref.read(localeControllerProvider) ?? const Locale('en');
    messenger.hideCurrentSnackBar();
    final granted = await service.requestPermission();
    if (!context.mounted) return;
    ref.invalidate(reminderPermissionProvider);
    ref.read(reminderRefreshTickProvider.notifier).state++;
    if (!granted) {
      messenger.showSnackBar(SnackBar(
          content: Text(l10n.reminderPermissionDenied),
          action: SnackBarAction(
              label: l10n.reminderOpenSettings,
              onPressed: service.openSystemSettings)));
      return;
    }
    final texts = await reminderTextsFor(locale);
    await service.showTest(
        text: ReminderText(
            title: l10n.reminderTestTitle, body: l10n.reminderTestBody),
        channel: texts.channel);
  }
}

class _ReminderRow extends StatelessWidget {
  final String label;
  final String hint;
  final ReminderConfig config;
  const _ReminderRow(
      {required this.label, required this.hint, required this.config});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(label, style: theme.textTheme.bodyLarge),
                Text(hint,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ])),
          const SizedBox(width: 12),
          Text(TimeOfDay(hour: config.time.hour, minute: config.time.minute)
              .format(context)),
        ]));
  }
}
