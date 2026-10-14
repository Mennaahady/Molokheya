import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminder_plan.dart';

String _enabledKey(ReminderKind kind) => 'reminder_${kind.name}_enabled';
String _minutesKey(ReminderKind kind) => 'reminder_${kind.name}_minutes';

/// The three reminder switches and their times, kept on the phone.
///
/// Starts at [ReminderSettings.defaults] (everything off) and swaps in what
/// was saved as soon as the preferences have loaded, the same pattern the
/// language setting uses.
class ReminderSettingsController extends StateNotifier<ReminderSettings> {
  ReminderSettingsController() : super(ReminderSettings.defaults) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var restored = ReminderSettings.defaults;
      for (final kind in ReminderKind.values) {
        final base = ReminderSettings.defaults.of(kind);
        final enabled = prefs.getBool(_enabledKey(kind)) ?? base.enabled;
        final minutes = prefs.getInt(_minutesKey(kind));
        restored = restored.with_(
          kind,
          ReminderConfig(
            enabled: enabled,
            time: minutes == null ? base.time : ReminderTime.fromMinutes(minutes),
          ),
        );
      }
      state = restored;
    } catch (_) {
      // Preferences can be unavailable in a test or a locked-down profile.
      // Reminders simply stay off, which is the safe state.
    }
  }

  /// Turns every reminder off and remembers it, keeping each chosen time.
  ///
  /// Used when the system notification permission turns out to be missing:
  /// a switch that reads "on" while nothing can fire is a lie, and the
  /// person would only find out by never getting a reminder.
  Future<void> disableAll() async {
    for (final kind in ReminderKind.values) {
      final config = state.of(kind);
      if (config.enabled) await update(kind, config.copyWith(enabled: false));
    }
  }

  Future<void> update(ReminderKind kind, ReminderConfig config) async {
    state = state.with_(kind, config);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey(kind), config.enabled);
      await prefs.setInt(_minutesKey(kind), config.time.minutesOfDay);
    } catch (_) {
      // The in-memory value still applies for this session.
    }
  }
}

final reminderSettingsProvider =
    StateNotifierProvider<ReminderSettingsController, ReminderSettings>(
  (ref) => ReminderSettingsController(),
);
