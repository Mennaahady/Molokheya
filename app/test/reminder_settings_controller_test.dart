import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/reminders/reminder_plan.dart';
import 'package:molokheya/core/reminders/reminder_settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The controller restores asynchronously, so give the microtask queue a
/// few turns before reading its state.
Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a fresh install has automatic reminders at the agreed times', () async {
    final controller = ReminderSettingsController();
    await _settle();
    expect(controller.state, ReminderSettings.defaults);
    expect(controller.state.anyEnabled, isTrue);
  });

  test('automatic reminders and a saved time survive a restart', () async {
    final first = ReminderSettingsController();
    await _settle();
    await first.update(
      ReminderKind.cookedLog,
      const ReminderConfig(enabled: true, time: ReminderTime(21, 5)),
    );

    final second = ReminderSettingsController();
    await _settle();
    expect(second.state.cookedLog.enabled, isTrue);
    expect(second.state.cookedLog.time, const ReminderTime(21, 5));
    // The others were untouched.
    expect(second.state.idea, ReminderSettings.defaults.idea);
    expect(second.state.progress, ReminderSettings.defaults.progress);
  });

  test('legacy disabled input keeps the time but reminders remain automatic',
      () async {
    final controller = ReminderSettingsController();
    await _settle();
    await controller.update(
      ReminderKind.idea,
      const ReminderConfig(enabled: true, time: ReminderTime(15, 0)),
    );
    await controller.update(
      ReminderKind.idea,
      controller.state.idea.copyWith(enabled: false),
    );

    final restored = ReminderSettingsController();
    await _settle();
    expect(restored.state.idea.enabled, isTrue);
    expect(restored.state.idea.time, const ReminderTime(15, 0));
  });
}
