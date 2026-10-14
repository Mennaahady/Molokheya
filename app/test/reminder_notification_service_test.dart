import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/reminders/notification_service.dart';
import 'package:molokheya/core/reminders/reminder_plan.dart';

/// Found on the emulator on 2026-10-14: the release build stripped the
/// reminder's status-bar icon, the plugin threw "invalid_icon" from
/// initialize(), and that error escaped through app start-up and the
/// Settings switch. A notification problem must never reach a person as an
/// error, so every entry point has to fail soft.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(
        code: 'invalid_icon',
        message: 'The resource ic_stat_reminder could not be found.',
      ),
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('a broken platform setup leaves reminders unavailable and throws nothing', () async {
    final service = ReminderNotificationService();

    expect(await service.init(), isFalse);
    expect(await service.permissionGranted(), isFalse);
    expect(await service.requestPermission(), isFalse);
    expect(await service.launchRoute(), isNull);
    await service.openSystemSettings();
    await service.cancelAll();
    await service.showTest(
      text: const ReminderText(title: 't', body: 'b'),
      channel: const ReminderChannelText(channelName: 'n', channelDescription: 'd'),
    );
  });

  test('scheduling a plan against a broken setup completes without an error', () async {
    final service = ReminderNotificationService();
    final plan = [
      PlannedReminder(
        id: 202610141,
        kind: ReminderKind.cookedLog,
        at: DateTime(2026, 10, 14, 20, 30),
        route: '/home',
      ),
    ];

    await service.apply(
      plan: plan,
      textFor: (_) => const ReminderText(title: 't', body: 'b'),
      channel: const ReminderChannelText(channelName: 'n', channelDescription: 'd'),
    );
  });

  permissionSettlingTests();

  test('the web build and unsupported platforms are quiet no-ops', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final service = ReminderNotificationService();

    expect(await service.init(), isFalse);
    expect(await service.requestPermission(), isFalse);
    expect(await service.launchRoute(), isNull);
  });
}

/// Reports each answer in turn, so a test can say "no, then yes".
class _ScriptedService extends ReminderNotificationService {
  final List<bool> answers;
  int calls = 0;

  _ScriptedService(this.answers);

  @override
  Future<bool> permissionGranted() async => answers[(calls++).clamp(0, answers.length - 1)];
}

void permissionSettlingTests() {
  group('permissionGrantedAfterSettling', () {
    test('a stale "no" that turns into a "yes" is believed as a yes', () async {
      final service = _ScriptedService([false, true]);
      expect(await service.permissionGrantedAfterSettling(), isTrue);
      expect(service.calls, 2);
    });

    test('a "no" that stays a "no" is still a no', () async {
      final service = _ScriptedService([false, false]);
      expect(await service.permissionGrantedAfterSettling(), isFalse);
    });

    test('a "yes" is returned at once, with no second check', () async {
      final service = _ScriptedService([true]);
      expect(await service.permissionGrantedAfterSettling(), isTrue);
      expect(service.calls, 1);
    });
  });
}
