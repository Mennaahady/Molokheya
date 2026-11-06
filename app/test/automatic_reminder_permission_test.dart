import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/reminders/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PermissionService extends ReminderNotificationService {
  bool granted;
  final bool grantRequest;
  bool ready = true;
  int requests = 0;
  Completer<bool>? pending;
  PermissionService({this.granted = false, this.grantRequest = false});
  @override
  Future<bool> init() async => ready;
  @override
  Future<bool> permissionGrantedAfterSettling() async => granted;
  @override
  Future<bool> requestPermission() async {
    requests++;
    granted = pending == null ? grantRequest : await pending!.future;
    return granted;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('automatically requests permission once and returns a grant', () async {
    final service = PermissionService(grantRequest: true);
    expect(await service.requestPermissionOnce(), isTrue);
    expect(await service.requestPermissionOnce(), isTrue);
    expect(service.requests, 1);
  });
  test('denial is remembered across app launches without another prompt',
      () async {
    final first = PermissionService();
    expect(await first.requestPermissionOnce(), isFalse);
    final second = PermissionService();
    expect(await second.requestPermissionOnce(), isFalse);
    expect(first.requests, 1);
    expect(second.requests, 0);
  });
  test('existing permission needs no prompt; later revocation is respected',
      () async {
    final first = PermissionService(granted: true);
    expect(await first.requestPermissionOnce(), isTrue);
    expect(first.requests, 0);
    final nextLaunch = PermissionService();
    expect(await nextLaunch.requestPermissionOnce(), isFalse);
    expect(nextLaunch.requests, 0);
  });
  test('concurrent activation does not duplicate the system dialog', () async {
    final service = PermissionService()..pending = Completer<bool>();
    final first = service.requestPermissionOnce();
    final second = service.requestPermissionOnce();
    await Future<void>.delayed(Duration.zero);
    service.pending!.complete(true);
    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(service.requests, 1);
  });
  test('unsupported platforms do not request permission', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final service = PermissionService();
    expect(await service.requestPermissionOnce(), isFalse);
    expect(service.requests, 0);
  });
  test('failed setup preserves the permission opportunity for a later launch',
      () async {
    final broken = PermissionService()..ready = false;
    expect(await broken.requestPermissionOnce(), isFalse);
    expect(broken.requests, 0);
    final repaired = PermissionService(grantRequest: true);
    expect(await repaired.requestPermissionOnce(), isTrue);
    expect(repaired.requests, 1);
  });
}
