import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/services/auth_service.dart';
import 'package:molokheya/features/subscription/invite_friends_card.dart';

import 'checkout_preparation_test.dart' as checkout;
import 'subscription_service_test.dart' as fixtures;

/// App Store guideline 3.1.1: nothing in the iPhone app may unlock Molokheya+
/// except In-App Purchase. Apple rejected build 22 on 2026-12-02 for the code
/// box, so the iPhone must not show it, the invite card, or wording that
/// mentions a code. Android keeps all of them.
void main() {
  /// The words a code offer would use on the Molokheya+ page.
  final mentions = {
    'en': RegExp('promo code|invite code|redeem', caseSensitive: false),
    'ar': RegExp('كود'),
  };

  Future<void> onPage(
    WidgetTester tester,
    TargetPlatform platform,
    String language, {
    required bool guest,
    required void Function() check,
  }) async {
    final store = fixtures.Purchases();
    final billing = fixtures.Billing();
    debugDefaultTargetPlatformOverride = platform;
    try {
      await checkout.pumpCheckout(tester, store, billing,
          language: language,
          extra: [isGuestProvider.overrideWithValue(guest)]);
      // Tall enough that the lazy list builds every section, so "not found"
      // cannot mean "not scrolled to yet".
      await tester.binding.setSurfaceSize(const Size(375, 6000));
      await tester.pumpAndSettle();
      check();
    } finally {
      await checkout.cleanup(tester, store, billing);
      debugDefaultTargetPlatformOverride = null;
    }
  }

  for (final language in ['en', 'ar']) {
    for (final guest in [false, true]) {
      final who = guest ? 'a guest' : 'a signed-in free user';

      testWidgets('[$language] iPhone offers $who no code of any kind',
          (tester) async {
        await onPage(tester, TargetPlatform.iOS, language, guest: guest,
            check: () {
          expect(find.textContaining(mentions[language]!), findsNothing);
          expect(find.byType(InviteFriendsCard), findsNothing);
        });
      });

      testWidgets('[$language] Android still offers $who codes',
          (tester) async {
        await onPage(tester, TargetPlatform.android, language, guest: guest,
            check: () {
          expect(find.textContaining(mentions[language]!), findsWidgets);
          if (!guest) expect(find.byType(InviteFriendsCard), findsOneWidget);
        });
      });
    }
  }
}
