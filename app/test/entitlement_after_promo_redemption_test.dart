import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/subscription/entitlement_after_promo_redemption.dart';
import 'package:molokheya/data/models/entitlement.dart';

void main() {
  test('a free user redeeming a code gets a fresh grant starting now', () {
    final now = DateTime.utc(2026, 1, 1);
    final free = Entitlement.free();

    final updated = entitlementAfterPromoRedemption(current: free, grantsDays: 30, now: now);

    expect(updated.tier, SubscriptionTier.premium);
    expect(updated.source, EntitlementSource.promoCode);
    expect(updated.expiresAt, now.add(const Duration(days: 30)));
  });

  test('a lapsed (expired) premium user gets a fresh grant starting now, not from the old expiry', () {
    final now = DateTime.utc(2026, 1, 1);
    final lapsed = Entitlement(
      tier: SubscriptionTier.premium,
      expiresAt: now.subtract(const Duration(days: 10)),
      lastVerifiedAt: now.subtract(const Duration(days: 40)),
    );

    final updated = entitlementAfterPromoRedemption(current: lapsed, grantsDays: 7, now: now);

    expect(updated.expiresAt, now.add(const Duration(days: 7)));
  });

  test('a currently-active premium user gets the days added on top of their existing expiry', () {
    final now = DateTime.utc(2026, 1, 1);
    final active = Entitlement(
      tier: SubscriptionTier.premium,
      billingPeriod: BillingPeriod.monthly,
      expiresAt: now.add(const Duration(days: 15)),
      willRenew: true,
      lastVerifiedAt: now,
    );

    final updated = entitlementAfterPromoRedemption(current: active, grantsDays: 30, now: now);

    // 15 days remaining + 30 granted = 45 days from now, not just 30.
    expect(updated.expiresAt, now.add(const Duration(days: 45)));
    expect(updated.billingPeriod, BillingPeriod.monthly);
    expect(updated.willRenew, isTrue);
  });

  test('the result is always active immediately after redemption', () {
    final updated = entitlementAfterPromoRedemption(current: Entitlement.free(), grantsDays: 1);
    expect(updated.isActive, isTrue);
  });
}
