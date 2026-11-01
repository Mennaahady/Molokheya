import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/entitlement.dart';

void main() {
  group('Entitlement.isActive', () {
    test('a free-tier entitlement is never active', () {
      final entitlement = Entitlement.free();
      expect(entitlement.isActive, isFalse);
    });

    test('premium without a verified expiry fails closed', () {
      final entitlement = Entitlement(
          tier: SubscriptionTier.premium, lastVerifiedAt: DateTime.now());
      expect(entitlement.isActive, isFalse);
    });

    test('premium with a future expiry is active', () {
      final entitlement = Entitlement(
        tier: SubscriptionTier.premium,
        expiresAt: DateTime.now().add(const Duration(days: 10)),
        lastVerifiedAt: DateTime.now(),
      );
      expect(entitlement.isActive, isTrue);
    });

    test('premium with a past expiry is not active — reads as expired', () {
      final entitlement = Entitlement(
        tier: SubscriptionTier.premium,
        expiresAt: DateTime.now().subtract(const Duration(days: 1)),
        lastVerifiedAt: DateTime.now().subtract(const Duration(days: 40)),
      );
      expect(entitlement.isActive, isFalse);
    });

    test(
        'a downgrade to free tier is not active even with a future "expiry" left over',
        () {
      final entitlement = Entitlement(
        tier: SubscriptionTier.free,
        expiresAt: DateTime.now().add(const Duration(days: 10)),
        lastVerifiedAt: DateTime.now(),
      );
      expect(entitlement.isActive, isFalse);
    });
  });

  test('legacy, malformed and missing verification data cannot unlock Plus',
      () {
    final future =
        DateTime.now().add(const Duration(days: 20)).toIso8601String();
    expect(
        Entitlement.fromJson({'tier': 'premium', 'expires_at': future})
            .isActive,
        isFalse);
    expect(
        Entitlement.fromJson({
          'verification_version': 2,
          'tier': 'premium',
          'expires_at': future
        }).isActive,
        isFalse);
    for (final expiry in [null, 'broken']) {
      expect(
          Entitlement.fromJson({
            'verification_version': 1,
            'tier': 'premium',
            'expires_at': expiry
          }).isActive,
          isFalse);
    }
  });

  group('Entitlement JSON round-trip', () {
    test('serializes and restores every field, including a null expiry', () {
      final entitlement = Entitlement(
        tier: SubscriptionTier.premium,
        billingPeriod: BillingPeriod.yearly,
        willRenew: true,
        source: EntitlementSource.googlePlay,
        productId: 'molokheya_plus_yearly',
        lastVerifiedAt: DateTime.utc(2026, 1, 1),
      );

      final restored = Entitlement.fromJson(entitlement.toJson());

      expect(restored.tier, SubscriptionTier.premium);
      expect(restored.billingPeriod, BillingPeriod.yearly);
      expect(restored.expiresAt, isNull);
      expect(restored.willRenew, isTrue);
      expect(restored.source, EntitlementSource.googlePlay);
      expect(restored.productId, 'molokheya_plus_yearly');
    });

    test('a cached free entitlement (no doc yet) round-trips as free', () {
      final restored = Entitlement.fromJson(Entitlement.free().toJson());
      expect(restored.tier, SubscriptionTier.free);
      expect(restored.isActive, isFalse);
    });

    test('an unrecognized tier string falls back to free rather than throwing',
        () {
      expect(subscriptionTierFromId('something_unexpected'),
          SubscriptionTier.free);
    });
  });
}
