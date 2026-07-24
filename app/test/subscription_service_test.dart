import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:molokheya/core/subscription/subscription_config.dart';
import 'package:molokheya/core/subscription/subscription_service.dart';
import 'package:molokheya/data/models/entitlement.dart';
import 'package:molokheya/data/repositories/free_trial_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart';
import 'package:molokheya/data/repositories/promo_code_repository.dart';
import 'package:molokheya/data/repositories/purchase_repository.dart';
import 'package:molokheya/data/repositories/subscription_repository.dart';

// Implements (not extends) the real repositories so no real InAppPurchase
// platform channel or Firestore/FirebaseApp is ever touched — `implements`
// only borrows the public interface, never runs the real constructor.
class _FakePurchaseRepository implements PurchaseRepository {
  final _controller = StreamController<List<PurchaseDetails>>.broadcast();
  final List<PurchaseDetails> completedPurchases = [];

  void emit(PurchaseDetails purchase) => _controller.add([purchase]);

  void close() => _controller.close();

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _controller.stream;

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    completedPurchases.add(purchase);
  }

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProducts() async =>
      ProductDetailsResponse(productDetails: const [], notFoundIDs: const []);

  @override
  Future<bool> buy(ProductDetails product) async => true;

  @override
  Future<void> restorePurchases() async {}
}

class _FakeSubscriptionRepository implements SubscriptionRepository {
  final List<Entitlement> saved = [];

  @override
  Future<void> save(String uid, Entitlement entitlement) async {
    saved.add(entitlement);
  }

  @override
  Stream<Entitlement?> watch(String uid) => const Stream.empty();
}

class _FakePromoCodeRepository implements PromoCodeRepository {
  PromoCodeRedemption Function(String code, String uid)? onRedeem;

  @override
  Future<PromoCodeRedemption> redeem(String rawCode, String uid) async {
    return onRedeem?.call(rawCode, uid) ?? const PromoCodeRedemption(result: PromoCodeRedemptionResult.notFound);
  }
}

class _FakeFreeTrialRepository implements FreeTrialRepository {
  bool claimed = false;

  @override
  Future<bool> claim(String uid) async {
    if (claimed) return false;
    claimed = true;
    return true;
  }

  @override
  Stream<bool> hasClaimed(String uid) => Stream.value(claimed);
}

PurchaseDetails _purchase(String productId, PurchaseStatus status) => PurchaseDetails(
      productID: productId,
      verificationData: PurchaseVerificationData(
        localVerificationData: 'local',
        serverVerificationData: 'server',
        source: 'google_play',
      ),
      transactionDate: DateTime.now().millisecondsSinceEpoch.toString(),
      status: status,
    );

void main() {
  late _FakePurchaseRepository fakePurchases;
  late _FakeSubscriptionRepository fakeRepository;
  late _FakePromoCodeRepository fakePromoCodes;
  late _FakeFreeTrialRepository fakeFreeTrial;
  late ProviderContainer container;

  setUp(() {
    fakePurchases = _FakePurchaseRepository();
    fakeRepository = _FakeSubscriptionRepository();
    fakePromoCodes = _FakePromoCodeRepository();
    fakeFreeTrial = _FakeFreeTrialRepository();
    container = ProviderContainer(overrides: [
      currentUidProvider.overrideWithValue('test-uid'),
      purchaseRepositoryProvider.overrideWithValue(fakePurchases),
      subscriptionRepositoryProvider.overrideWithValue(fakeRepository),
      promoCodeRepositoryProvider.overrideWithValue(fakePromoCodes),
      freeTrialRepositoryProvider.overrideWithValue(fakeFreeTrial),
    ]);
    // Reading the provider (for its side effect: subscribing to the fake
    // purchase stream) is all setUp needs it for.
    container.read(subscriptionServiceProvider);
  });

  tearDown(() {
    container.dispose();
    fakePurchases.close();
  });

  test('a successful purchase saves a premium entitlement', () async {
    fakePurchases.emit(_purchase(SubscriptionConfig.monthlyProductId, PurchaseStatus.purchased));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(fakeRepository.saved, hasLength(1));
    expect(fakeRepository.saved.single.tier, SubscriptionTier.premium);
    expect(fakeRepository.saved.single.billingPeriod, BillingPeriod.monthly);
  });

  test('a failed purchase does not save any entitlement', () async {
    fakePurchases.emit(_purchase(SubscriptionConfig.monthlyProductId, PurchaseStatus.error));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(fakeRepository.saved, isEmpty);
  });

  test('a canceled purchase does not save any entitlement', () async {
    fakePurchases.emit(_purchase(SubscriptionConfig.monthlyProductId, PurchaseStatus.canceled));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(fakeRepository.saved, isEmpty);
  });

  test('a pending purchase does not save any entitlement yet', () async {
    fakePurchases.emit(_purchase(SubscriptionConfig.yearlyProductId, PurchaseStatus.pending));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(fakeRepository.saved, isEmpty);
  });

  test('a restored purchase (from Restore Purchases) saves a premium entitlement same as a fresh purchase', () async {
    fakePurchases.emit(_purchase(SubscriptionConfig.yearlyProductId, PurchaseStatus.restored));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(fakeRepository.saved, hasLength(1));
    expect(fakeRepository.saved.single.tier, SubscriptionTier.premium);
    expect(fakeRepository.saved.single.billingPeriod, BillingPeriod.yearly);
  });

  test('every purchase update is completed on the platform, regardless of status', () async {
    fakePurchases.emit(_purchase(SubscriptionConfig.monthlyProductId, PurchaseStatus.purchased));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    fakePurchases.emit(_purchase(SubscriptionConfig.monthlyProductId, PurchaseStatus.error));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(fakePurchases.completedPurchases, hasLength(2));
  });

  test('entitlementProvider reads free by default (no cached doc yet)', () {
    expect(container.read(entitlementProvider).tier, SubscriptionTier.free);
    expect(container.read(isPremiumProvider), isFalse);
  });

  group('redeemPromoCode', () {
    test('a successful redemption saves a premium entitlement for the granted days', () async {
      fakePromoCodes.onRedeem =
          (code, uid) => const PromoCodeRedemption(result: PromoCodeRedemptionResult.success, grantsDays: 14);

      final result = await container.read(subscriptionServiceProvider).redeemPromoCode('WELCOME14');

      expect(result.result, PromoCodeRedemptionResult.success);
      expect(fakeRepository.saved, hasLength(1));
      expect(fakeRepository.saved.single.tier, SubscriptionTier.premium);
      expect(fakeRepository.saved.single.source, EntitlementSource.promoCode);
      final daysGranted = fakeRepository.saved.single.expiresAt!.difference(DateTime.now()).inDays;
      expect(daysGranted, closeTo(14, 1));
    });

    test('an invalid code does not save any entitlement', () async {
      fakePromoCodes.onRedeem = (code, uid) => const PromoCodeRedemption(result: PromoCodeRedemptionResult.notFound);

      final result = await container.read(subscriptionServiceProvider).redeemPromoCode('DOES_NOT_EXIST');

      expect(result.result, PromoCodeRedemptionResult.notFound);
      expect(fakeRepository.saved, isEmpty);
    });

    test('an already-redeemed code does not save any entitlement', () async {
      fakePromoCodes.onRedeem =
          (code, uid) => const PromoCodeRedemption(result: PromoCodeRedemptionResult.alreadyRedeemed);

      final result = await container.read(subscriptionServiceProvider).redeemPromoCode('USED_BEFORE');

      expect(result.result, PromoCodeRedemptionResult.alreadyRedeemed);
      expect(fakeRepository.saved, isEmpty);
    });

    test('an expired code does not save any entitlement', () async {
      fakePromoCodes.onRedeem = (code, uid) => const PromoCodeRedemption(result: PromoCodeRedemptionResult.expired);

      final result = await container.read(subscriptionServiceProvider).redeemPromoCode('OLD_CODE');

      expect(result.result, PromoCodeRedemptionResult.expired);
      expect(fakeRepository.saved, isEmpty);
    });

    test('a code at its redemption limit does not save any entitlement', () async {
      fakePromoCodes.onRedeem =
          (code, uid) => const PromoCodeRedemption(result: PromoCodeRedemptionResult.limitReached);

      final result = await container.read(subscriptionServiceProvider).redeemPromoCode('POPULAR_CODE');

      expect(result.result, PromoCodeRedemptionResult.limitReached);
      expect(fakeRepository.saved, isEmpty);
    });
  });

  group('startFreeTrial', () {
    test('a fresh account claiming for the first time gets a 7-day premium entitlement', () async {
      final claimed = await container.read(subscriptionServiceProvider).startFreeTrial();

      expect(claimed, isTrue);
      expect(fakeRepository.saved, hasLength(1));
      expect(fakeRepository.saved.single.tier, SubscriptionTier.premium);
      expect(fakeRepository.saved.single.source, EntitlementSource.freeTrial);
      expect(fakeRepository.saved.single.willRenew, isFalse);
      final daysGranted = fakeRepository.saved.single.expiresAt!.difference(DateTime.now()).inDays;
      expect(daysGranted, closeTo(7, 1));
    });

    test('an account that already claimed a trial gets nothing on a second attempt', () async {
      fakeFreeTrial.claimed = true;

      final claimed = await container.read(subscriptionServiceProvider).startFreeTrial();

      expect(claimed, isFalse);
      expect(fakeRepository.saved, isEmpty);
    });

    test('claiming twice in a row only grants the entitlement once', () async {
      final service = container.read(subscriptionServiceProvider);

      final first = await service.startFreeTrial();
      final second = await service.startFreeTrial();

      expect(first, isTrue);
      expect(second, isFalse);
      expect(fakeRepository.saved, hasLength(1));
    });
  });
}
