import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/analytics/analytics.dart';

class _RecordingSink implements AnalyticsSink {
  final events = <(String, Map<String, Object>)>[];
  @override
  Future<void> log(String name, Map<String, Object> parameters) async {
    events.add((name, parameters));
  }
}

class _ThrowsNow implements AnalyticsSink {
  @override
  Future<void> log(String name, Map<String, Object> parameters) =>
      throw StateError('no Firebase');
}

class _ThrowsLater implements AnalyticsSink {
  @override
  Future<void> log(String name, Map<String, Object> parameters) async =>
      throw StateError('platform call failed');
}

void main() {
  group('screenNameForLocation', () {
    test('keeps a plain screen', () {
      expect(screenNameForLocation('/home'), '/home');
      expect(screenNameForLocation('/subscription'), '/subscription');
    });

    test('drops ids and queries so every visit groups together', () {
      expect(screenNameForLocation('/meal/koshari'), '/meal');
      expect(screenNameForLocation('/meal/fattah?from=home'), '/meal');
      expect(screenNameForLocation('/what-can-i-cook?kitchen=italian'), '/what-can-i-cook');
    });

    test('the root is the root', () {
      expect(screenNameForLocation('/'), '/');
      expect(screenNameForLocation(''), '/');
    });
  });

  group('Analytics', () {
    test('passes the event and its parameters to the sink', () {
      final sink = _RecordingSink();
      Analytics(sink).log(AnalyticsEvents.languageChosen, {'language': 'ar'});
      expect(sink.events, hasLength(1));
      expect(sink.events.single.$1, AnalyticsEvents.languageChosen);
      expect(sink.events.single.$2, {'language': 'ar'});
    });

    test('a sink that throws at once never breaks the caller', () {
      expect(() => Analytics(_ThrowsNow()).log('anything'), returnsNormally);
    });

    test('a sink whose future fails never breaks the caller', () async {
      expect(() => Analytics(_ThrowsLater()).log('anything'), returnsNormally);
      await Future<void>.delayed(Duration.zero);
    });

    test('event names are unique, so a typo cannot hide a second event', () {
      const names = [
        AnalyticsEvents.languageChosen,
        AnalyticsEvents.guestStarted,
        AnalyticsEvents.signUpStarted,
        AnalyticsEvents.signUpDone,
        AnalyticsEvents.signInDone,
        AnalyticsEvents.accountLinked,
        AnalyticsEvents.mealOpened,
        AnalyticsEvents.planMealAdded,
        AnalyticsEvents.planGenerated,
        AnalyticsEvents.shoppingListOpened,
        AnalyticsEvents.plusOpened,
        AnalyticsEvents.promoRedeemed,
        AnalyticsEvents.purchaseStarted,
        AnalyticsEvents.assistantOpened,
      ];
      expect(names.toSet().length, names.length);
      for (final n in names) {
        expect(n.length, lessThanOrEqualTo(40));
        expect(RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(n), isTrue, reason: n);
      }
    });
  });
}
