import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/subscription/entitlement_for_free_trial.dart';
import 'package:molokheya/data/models/entitlement.dart';

void main() {
  test('grants premium for exactly 7 days from the given reference time', () {
    final now = DateTime.utc(2026, 1, 1);
    final entitlement = entitlementForFreeTrial(now: now);

    expect(entitlement.tier, SubscriptionTier.premium);
    expect(entitlement.expiresAt, now.add(const Duration(days: 7)));
  });

  test('is marked as a free-trial source, not a store purchase', () {
    final entitlement = entitlementForFreeTrial(now: DateTime.utc(2026, 1, 1));
    expect(entitlement.source, EntitlementSource.freeTrial);
  });

  test('never auto-renews, since nothing is actually being billed', () {
    final entitlement = entitlementForFreeTrial(now: DateTime.utc(2026, 1, 1));
    expect(entitlement.willRenew, isFalse);
  });

  test('has no billing period, since it was never purchased', () {
    final entitlement = entitlementForFreeTrial(now: DateTime.utc(2026, 1, 1));
    expect(entitlement.billingPeriod, isNull);
  });

  test('is active immediately after being granted', () {
    final entitlement = entitlementForFreeTrial();
    expect(entitlement.isActive, isTrue);
  });
}
