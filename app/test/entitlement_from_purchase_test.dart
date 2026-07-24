import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/subscription/entitlement_from_purchase.dart';
import 'package:molokheya/core/subscription/subscription_config.dart';
import 'package:molokheya/data/models/entitlement.dart';

void main() {
  test('a monthly purchase grants premium with the monthly period and a ~30-day expiry', () {
    final entitlement = entitlementFromPurchase(
      productId: SubscriptionConfig.monthlyProductId,
      transactionDateMillis: null,
      source: EntitlementSource.googlePlay,
    );

    expect(entitlement.tier, SubscriptionTier.premium);
    expect(entitlement.billingPeriod, BillingPeriod.monthly);
    expect(entitlement.willRenew, isTrue);
    expect(entitlement.source, EntitlementSource.googlePlay);
    expect(entitlement.isActive, isTrue);
    final daysUntilExpiry = entitlement.expiresAt!.difference(DateTime.now()).inDays;
    expect(daysUntilExpiry, closeTo(30, 1));
  });

  test('a yearly purchase grants premium with the yearly period and a ~365-day expiry', () {
    final entitlement = entitlementFromPurchase(
      productId: SubscriptionConfig.yearlyProductId,
      transactionDateMillis: null,
      source: EntitlementSource.appStore,
    );

    expect(entitlement.billingPeriod, BillingPeriod.yearly);
    expect(entitlement.source, EntitlementSource.appStore);
    final daysUntilExpiry = entitlement.expiresAt!.difference(DateTime.now()).inDays;
    expect(daysUntilExpiry, closeTo(365, 1));
  });

  test('expiry is computed from the real transaction date, not always "now"', () {
    final transactionMillis = DateTime.utc(2026, 1, 1).millisecondsSinceEpoch;
    final entitlement = entitlementFromPurchase(
      productId: SubscriptionConfig.monthlyProductId,
      transactionDateMillis: transactionMillis.toString(),
      source: EntitlementSource.googlePlay,
    );

    // Compare via the same local-time construction entitlementFromPurchase
    // itself uses (DateTime.fromMillisecondsSinceEpoch defaults to local),
    // rather than a UTC-flagged DateTime — same instant either way, but
    // DateTime equality also considers the isUtc flag.
    final expectedPurchaseDate = DateTime.fromMillisecondsSinceEpoch(transactionMillis);
    expect(entitlement.expiresAt, expectedPurchaseDate.add(SubscriptionConfig.monthlyPeriod));
  });

  test('an unparseable transaction date falls back to "now" rather than crashing', () {
    final entitlement = entitlementFromPurchase(
      productId: SubscriptionConfig.monthlyProductId,
      transactionDateMillis: 'not-a-timestamp',
      source: EntitlementSource.googlePlay,
    );
    expect(entitlement.expiresAt, isNotNull);
  });

  test('an unrecognized product id defaults to the monthly period rather than throwing', () {
    final entitlement = entitlementFromPurchase(
      productId: 'some_other_product',
      transactionDateMillis: null,
      source: EntitlementSource.googlePlay,
    );
    expect(entitlement.billingPeriod, BillingPeriod.monthly);
  });
}
