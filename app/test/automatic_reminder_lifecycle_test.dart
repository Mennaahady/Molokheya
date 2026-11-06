import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/localization/locale_controller.dart';
import 'package:molokheya/core/reminders/notification_service.dart';
import 'package:molokheya/core/reminders/reminder_plan.dart';
import 'package:molokheya/core/reminders/reminder_scheduler.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/data/repositories/cooked_meal_repository.dart';
import 'package:molokheya/data/repositories/nutrition_profile_repository.dart';
import 'package:molokheya/data/repositories/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReadyService extends ReminderNotificationService {
  @override
  Future<bool> init() async => true;
}

class SchedulingService extends ReminderNotificationService {
  int cancellations = 0;
  final applied = <List<PlannedReminder>>[];
  @override
  Future<void> cancelAll() async {
    cancellations++;
  }

  @override
  Future<void> apply(
      {required List<PlannedReminder> plan,
      required ReminderText Function(ReminderKind) textFor,
      required ReminderChannelText channel}) async {
    applied.add(plan);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('sign-out cancellation waits for an in-flight schedule replacement',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final pending = Completer<void>();
    var calls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'cancelAll');
      calls++;
      if (calls == 1) await pending.future;
      return null;
    });
    final service = ReadyService();
    final replacing = service.apply(
        plan: [],
        textFor: (_) => const ReminderText(title: '', body: ''),
        channel:
            const ReminderChannelText(channelName: '', channelDescription: ''));
    final signingOut = service.cancelAll();
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    pending.complete();
    await Future.wait([replacing, signingOut]);
    expect(calls, 2);
  });

  test('disposal cancels reminders and prevents delayed plan publication',
      () async {
    SharedPreferences.setMockInitialValues({});
    final service = SchedulingService();
    final container = ProviderContainer(overrides: [
      reminderNotificationServiceProvider.overrideWithValue(service),
      cookedMealsProvider.overrideWith((ref) => const Stream.empty()),
      progressEntriesProvider.overrideWith((ref) => const Stream.empty()),
      nutritionProfileProvider.overrideWith((ref) => const Stream.empty()),
      isPremiumProvider.overrideWithValue(false),
    ]);
    // Complete locale restoration before intentionally disposing its owner.
    container.read(localeControllerProvider);
    await Future<void>.delayed(Duration.zero);
    container.listen(reminderSchedulerProvider, (_, __) {});
    container.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(service.cancellations, 1);
    expect(service.applied, isEmpty);
  });
}
