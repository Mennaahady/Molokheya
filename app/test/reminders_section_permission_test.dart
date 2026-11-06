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

class PermissionService extends ReminderNotificationService {
  final bool granted;
  int settingsOpened = 0;
  PermissionService(this.granted);
  @override
  Future<bool> permissionGrantedAfterSettling() async => granted;
  @override
  Future<void> openSystemSettings() async {
    settingsOpened++;
  }
}

Future<ReminderSettingsController> pumpReminders(
    WidgetTester tester, PermissionService service, String language,
    {bool premium = false}) async {
  SharedPreferences.setMockInitialValues({});
  final controller = ReminderSettingsController();
  await tester.pumpWidget(ProviderScope(
      overrides: [
        reminderSettingsProvider.overrideWith((ref) => controller),
        reminderNotificationServiceProvider.overrideWithValue(service),
        isPremiumProvider.overrideWithValue(premium),
      ],
      child: MaterialApp(
        locale: Locale(language),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate
        ],
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: const Scaffold(
            body: SingleChildScrollView(child: RemindersSection())),
      )));
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  for (final language in ['en', 'ar']) {
    for (final granted in [false, true]) {
      testWidgets(
          '$language: automatic reminder status without switches, permission=$granted',
          (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          await tester.binding.setSurfaceSize(const Size(320, 700));
          final service = PermissionService(granted);
          final controller = await pumpReminders(tester, service, language);
          final l10n = await AppLocalizations.delegate.load(Locale(language));
          expect(find.byType(Switch), findsNothing);
          expect(find.byType(SwitchListTile), findsNothing);
          expect(
              ReminderKind.values
                  .every((kind) => controller.state.of(kind).enabled),
              isTrue);
          expect(
              find.text(granted
                  ? l10n.reminderAutomaticStatus
                  : l10n.reminderPermissionDenied),
              findsOneWidget);
          expect(find.text(l10n.reminderProgressLabel), findsNothing);
          expect(
              Directionality.of(tester.element(find.byType(RemindersSection))),
              language == 'ar' ? TextDirection.rtl : TextDirection.ltr);
          expect(tester.takeException(), isNull);
          final settings = find.text(l10n.reminderOpenSettings);
          await tester.ensureVisible(settings);
          await tester.tap(settings);
          await tester.pumpAndSettle();
          expect(service.settingsOpened, 1);
        } finally {
          debugDefaultTargetPlatformOverride = null;
          await tester.binding.setSurfaceSize(null);
        }
      });
    }
  }
  testWidgets('Plus accounts see the weekly progress reminder without a switch',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await pumpReminders(tester, PermissionService(true), 'en', premium: true);
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(l10n.reminderProgressLabel), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
