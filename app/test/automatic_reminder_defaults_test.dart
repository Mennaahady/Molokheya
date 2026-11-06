import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/reminders/reminder_plan.dart';
import 'package:molokheya/core/reminders/reminder_settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('fresh installation automatically enables every eligible reminder',
      () async {
    SharedPreferences.setMockInitialValues({});
    final controller = ReminderSettingsController();
    addTearDown(controller.dispose);
    await settle();
    expect(
        ReminderKind.values.every((kind) => controller.state.of(kind).enabled),
        isTrue);
  });

  test(
      'legacy disabled switches do not suppress automatic reminders; times survive',
      () async {
    SharedPreferences.setMockInitialValues({
      'reminder_idea_enabled': false,
      'reminder_cookedLog_enabled': false,
      'reminder_progress_enabled': false,
      'reminder_idea_minutes': 905,
    });
    final controller = ReminderSettingsController();
    addTearDown(controller.dispose);
    await settle();
    expect(
        ReminderKind.values.every((kind) => controller.state.of(kind).enabled),
        isTrue);
    expect(controller.state.idea.time, const ReminderTime(15, 5));
  });
}
