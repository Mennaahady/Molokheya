import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_plan.dart';

/// The words on one notification, already in the person's language.
class ReminderText {
  final String title;
  final String body;

  const ReminderText({required this.title, required this.body});
}

/// Everything the notification plugin needs that is not a reminder: the
/// channel name on Android and the words for the test notification.
class ReminderChannelText {
  final String channelName;
  final String channelDescription;

  const ReminderChannelText(
      {required this.channelName, required this.channelDescription});
}

/// The only place that touches the platform notification APIs.
///
/// Local notifications only: schedules live on the phone, nothing is sent
/// from a server and no push token exists. That is why neither store's
/// privacy answers change.
///
/// Every method is a no-op on the web build, which has no scheduler here.
class ReminderNotificationService {
  static const _channelId = 'reminders';

  /// A drawable named in android/app/src/main/res/drawable. A launcher icon
  /// would be drawn as a grey square: Android wants a white-on-transparent
  /// glyph for the status bar.
  static const _androidIcon = 'ic_stat_reminder';

  static const _testId = 9;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialised = false;
  Future<bool>? _initialising;
  Future<bool>? _automaticPermission;
  Future<void> _queue = Future<void>.value();

  /// Called with the in-app route when a notification is tapped.
  void Function(String route)? onOpenRoute;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Prepares the plugin. Returns false, and leaves reminders unavailable,
  /// if anything about the platform setup is wrong. It never throws: a
  /// problem with reminders must not turn into an error on a screen that has
  /// nothing to do with them.
  Future<bool> init() async {
    if (!_supported) return false;
    if (_initialised) return true;
    if (_initialising != null) return _initialising!;
    final work = _initialise();
    _initialising = work;
    final result = await work;
    _initialising = null;
    return result;
  }

  Future<bool> _initialise() async {
    try {
      tz_data.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        // If the zone cannot be read the plugin schedules by absolute
        // instant, which is still the right moment. Only the label is lost.
      }

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_androidIcon),
          // Permission is requested separately after the signed-in screen
          // appears, rather than implicitly during plugin initialization.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final route = response.payload;
          if (route != null && route.isNotEmpty) onOpenRoute?.call(route);
        },
      );
      _initialised = true;
      return true;
    } catch (error) {
      debugPrint('Reminders are unavailable: $error');
      return false;
    }
  }

  /// The route of the notification that cold-started the app, if one did.
  Future<String?> launchRoute() async {
    if (!_supported) return null;
    if (!await init()) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      final route = details.notificationResponse?.payload;
      return (route == null || route.isEmpty) ? null : route;
    } catch (_) {
      return null;
    }
  }

  /// Whether notifications can currently be shown.
  Future<bool> permissionGranted() async {
    if (!_supported) return false;
    if (!await init()) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await android?.areNotificationsEnabled() ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return (await ios?.checkPermissions())?.isEnabled ?? false;
    } catch (_) {
      return false;
    }
  }

  /// [permissionGranted], but a "no" is checked a second time after a short
  /// wait before it is believed.
  ///
  /// Found on the emulator on 2026-10-14: right after a grant, Android's
  /// notifications-enabled flag can lag the grant by a moment, so a check
  /// made at that instant says "off". Acting on it switched a reminder off
  /// again the instant it was switched on, and skipped scheduling it. A
  /// real "no" is still a "no" a second later.
  Future<bool> permissionGrantedAfterSettling() async {
    if (await permissionGranted()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    return permissionGranted();
  }

  /// Raises the system permission prompt. Returns true if reminders can be
  /// shown afterwards. Android below 13 has no prompt and returns true.
  Future<bool> requestPermission() async {
    if (!_supported) return false;
    if (!await init()) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await android?.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(
              alert: true, badge: false, sound: true) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Ask automatically once per installation. Later denial/revocation is
  /// respected; Settings provides an explicit route to the OS controls.
  Future<bool> requestPermissionOnce() {
    if (!_supported) return Future.value(false);
    return _automaticPermission ??= _requestPermissionOnce();
  }

  Future<bool> _requestPermissionOnce() async {
    if (!await init()) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      const key = 'reminder_permission_requested_v1';
      final granted = await permissionGrantedAfterSettling();
      if (prefs.getBool(key) == true) return granted;
      // Persist before opening the dialog, so interrupted sessions and
      // concurrent callers cannot repeatedly ask after a denial.
      if (!await prefs.setBool(key, true)) return granted;
      return granted || await requestPermission();
    } catch (_) {
      return false;
    }
  }

  /// Opens the system page where the person can turn notifications back on.
  Future<void> openSystemSettings() async {
    if (!_supported) return;
    if (!await init()) return;
    await _plugin.openAppNotificationSettings();
  }

  /// Cancels everything and schedules exactly [plan]. Calls are queued so
  /// two quick changes cannot interleave and leave a half-built schedule.
  Future<void> apply({
    required List<PlannedReminder> plan,
    required ReminderText Function(ReminderKind kind) textFor,
    required ReminderChannelText channel,
  }) {
    if (!_supported) return Future<void>.value();
    _queue =
        _queue.then((_) => _apply(plan, textFor, channel)).catchError((_) {});
    return _queue;
  }

  Future<void> _apply(
    List<PlannedReminder> plan,
    ReminderText Function(ReminderKind kind) textFor,
    ReminderChannelText channel,
  ) async {
    if (!await init()) return;
    await _plugin.cancelAll();
    if (plan.isEmpty) return;
    // Scheduling without permission is silently dropped on both platforms,
    // so do not pretend: wait until the person grants it.
    if (!await permissionGrantedAfterSettling()) return;

    final details = _details(channel);
    for (final reminder in plan) {
      final text = textFor(reminder.kind);
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: text.title,
        body: text.body,
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.local),
        notificationDetails: details,
        // Inexact on purpose. A reminder a few minutes late costs nothing,
        // and exact alarms would need a permission Google Play reviews.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: reminder.route,
      );
    }
  }

  /// Shows one notification immediately so the setup can be checked on a
  /// real phone without waiting for the evening.
  Future<void> showTest({
    required ReminderText text,
    required ReminderChannelText channel,
  }) async {
    if (!_supported) return;
    if (!await init()) return;
    await _plugin.show(
      id: _testId,
      title: text.title,
      body: text.body,
      notificationDetails: _details(channel),
      payload: '/home',
    );
  }

  Future<void> cancelAll() {
    if (!_supported) return Future.value();
    _queue = _queue.then((_) => _cancelAll()).catchError((_) {});
    return _queue;
  }

  Future<void> _cancelAll() async {
    if (!_supported) return;
    if (!await init()) return;
    await _plugin.cancelAll();
  }

  NotificationDetails _details(ReminderChannelText channel) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          channel.channelName,
          channelDescription: channel.channelDescription,
          icon: _androidIcon,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          presentBadge: false,
        ),
      );
}
