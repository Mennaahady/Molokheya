import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/features/onboarding/onboarding_screen.dart';

void main() {
  for (final scenario in [
    (const Size(320, 568), 2.0),
    (const Size(568, 320), 1.0),
    (const Size(375, 812), 2.0)
  ]) {
    testWidgets(
        'onboarding language choices remain reachable at ${scenario.$1} and ${scenario.$2}x text',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = scenario.$1;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
              theme: AppTheme.light(),
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scenario.$2)),
                  child: child!),
              home: const OnboardingScreen())));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('العربية'));
      await tester.pumpAndSettle();
      final bounds =
          tester.getRect(find.widgetWithText(OutlinedButton, 'العربية'));
      expect(bounds.bottom, lessThanOrEqualTo(scenario.$1.height));
      expect(bounds.top, greaterThanOrEqualTo(0));
      expect(tester.takeException(), isNull);
    });
  }
}
