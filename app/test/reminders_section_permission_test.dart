import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/reminders/notification_service.dart';
import 'package:molokheya/core/reminders/reminder_plan.dart';
import 'package:molokheya/core/reminders/reminder_scheduler.dart';
import 'package:molokheya/core/reminders/reminder_settings_controller.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/features/settings/reminders_section.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Found on the emulator on 2026-10-14: a reminder switched on, then the
/// notification permission revoked in the phone's settings, left Settings
/// showing the switch "on" while nothing could fire. The screen must follow
/// the real permission.
class _FakeService extends ReminderNotificationService {
  bool granted;

  _FakeService({required this.granted});

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<bool> requestPermission() async => granted;
}

Future<ReminderSettingsController> _pump(
  WidgetTester tester, {
  required bool granted,
}) async {
  SharedPreferences.setMockInitialValues({});
  final controller = ReminderSettingsController();
  await tester.runAsync(() async {
    await controller.update(
      ReminderKind.idea,
      const ReminderConfig(enabled: true, time: ReminderTime(13, 30)),
    );
    await controller.update(
      ReminderKind.cookedLog,
      const ReminderConfig(enabled: true, time: ReminderTime(20, 30)),
    );
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        reminderSettingsProvider.overrideWith((ref) => controller),
        reminderNotificationServiceProvider.overrideWithValue(_FakeService(granted: granted)),
        isPremiumProvider.overrideWithValue(false),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: RemindersSection())),
      ),
    ),
  );
  // Past the one-second settle that a "no" gets before it is believed.
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return controller;
}

void main() {
  // The override has to be cleared inside each test body: flutter_test
  // verifies its invariants before tearDown runs.
  void androidOnly() => debugDefaultTargetPlatformOverride = TargetPlatform.android;
  void restore() => debugDefaultTargetPlatformOverride = null;

  testWidgets('permission missing: the switches are turned off and stay off', (tester) async {
    androidOnly();
    final controller = await _pump(tester, granted: false);

    expect(controller.state.anyEnabled, isFalse);
    final switches = tester.widgetList<Switch>(find.byType(Switch));
    expect(switches, isNotEmpty);
    expect(switches.every((s) => !s.value), isTrue);
    restore();
  });

  testWidgets('turning them off keeps the times the person chose', (tester) async {
    androidOnly();
    final controller = await _pump(tester, granted: false);

    expect(controller.state.idea.time, const ReminderTime(13, 30));
    expect(controller.state.cookedLog.time, const ReminderTime(20, 30));
    restore();
  });

  testWidgets('permission granted: the switches are left alone', (tester) async {
    androidOnly();
    final controller = await _pump(tester, granted: true);

    expect(controller.state.idea.enabled, isTrue);
    expect(controller.state.cookedLog.enabled, isTrue);
    final on = tester.widgetList<Switch>(find.byType(Switch)).where((s) => s.value);
    expect(on, hasLength(2));
    restore();
  });
}
