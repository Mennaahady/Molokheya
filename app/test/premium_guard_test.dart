import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/premium_guard.dart';

Widget _wrap(Widget child, {required bool isPremium}) {
  return ProviderScope(
    overrides: [isPremiumProvider.overrideWithValue(isPremium)],
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  const childKey = Key('premium-child');

  testWidgets('premium users see the real content, with no upgrade card', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const PremiumGuard(
          featureTitle: 'Personalized Nutrition Profile',
          child: Text('real content', key: childKey),
        ),
        isPremium: true,
      ),
    );

    expect(find.byKey(childKey), findsOneWidget);
    expect(find.text('Personalized Nutrition Profile'), findsNothing);
  });

  testWidgets('free users see the feature-specific upgrade card instead, with showBlurredPreview off',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const PremiumGuard(
          featureTitle: 'Personalized Nutrition Profile',
          showBlurredPreview: false,
          child: Text('real content', key: childKey),
        ),
        isPremium: false,
      ),
    );

    expect(find.byKey(childKey), findsNothing);
    expect(find.text('Personalized Nutrition Profile'), findsOneWidget);
  });

  testWidgets('free users still see a blurred glimpse of the real content when showBlurredPreview is on',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const PremiumGuard(
          featureTitle: 'Your Egyptian Diet',
          child: Text('real content', key: childKey),
        ),
        isPremium: false,
      ),
    );

    // The child is still in the tree (blurred behind the paywall card), not
    // removed — "show a blurred preview behind the paywall" per spec.
    expect(find.byKey(childKey), findsOneWidget);
    expect(find.text('Your Egyptian Diet'), findsOneWidget);
    expect(find.byType(ImageFiltered), findsOneWidget);
  });

  testWidgets('a custom feature description overrides the generic one', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const PremiumGuard(
          featureTitle: 'Ingredient Substitutions',
          featureDescription: 'Swap ingredients and see updated nutrition instantly.',
          showBlurredPreview: false,
          child: SizedBox(),
        ),
        isPremium: false,
      ),
    );

    expect(find.text('Swap ingredients and see updated nutrition instantly.'), findsOneWidget);
  });
}
