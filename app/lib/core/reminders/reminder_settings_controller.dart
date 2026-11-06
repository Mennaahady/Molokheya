import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminder_plan.dart';

String _minutesKey(ReminderKind kind) => 'reminder_${kind.name}_minutes';

/// Automatic reminders and their locally stored times.
///
/// Legacy app switches no longer control delivery. OS permission controls
/// whether notifications may appear; previously saved times are preserved.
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
        final minutes = prefs.getInt(_minutesKey(kind));
        restored = restored.with_(
          kind,
          ReminderConfig(
            enabled: true,
            time:
                minutes == null ? base.time : ReminderTime.fromMinutes(minutes),
          ),
        );
      }
      if (mounted) state = restored;
    } catch (_) {
      // Preferences can be unavailable in a test or a locked-down profile.
      // The default schedule still applies, subject to OS permission.
    }
  }

  Future<void> update(ReminderKind kind, ReminderConfig config) async {
    state = state.with_(kind, config.copyWith(enabled: true));
    try {
      final prefs = await SharedPreferences.getInstance();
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
