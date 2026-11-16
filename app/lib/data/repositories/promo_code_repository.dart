import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/billing_client.dart';

/// Every way a redemption attempt can resolve — deliberately explicit
/// (not a single bool) so the UI can give a specific, honest reason
/// instead of a generic "invalid code."
enum PromoCodeRedemptionResult {
  success,
  notFound,
  inactive,
  expired,
  limitReached,
  alreadyRedeemed,

  /// Free Molokheya+ days from a trial, the waitlist or another code are still
  /// running. One at a time: a second code is refused until they end.
  promoActive,

  /// An invite code (a friend's referral) used on an account that is not new, or
  /// by a signed-out account. Invite codes are for new accounts only.
  notEligible,

  /// The person's own invite code.
  referralOwn
}

class PromoCodeRedemption {
  final PromoCodeRedemptionResult result;

  /// Only populated when [result] is success.
  final int? grantsDays;

  const PromoCodeRedemption({required this.result, this.grantsDays});
}

/// Redeeming a code does not touch what Google Play/App Store actually
/// charge for a real purchase — that would need a server-side integration
/// with each store's promotional-offer signing (Play Developer API / App
/// Store Server API), which this project doesn't have. What this *does*
/// do: atomically check the code is valid and this account hasn't already
/// used it, then hand back how many days of premium it grants — SAME
/// TRUST MODEL as the rest of this app's client-verified entitlement
/// (see SubscriptionService's docs), just extended to codes.
class PromoCodeRepository {
  final BillingClient _billing;
  PromoCodeRepository(this._billing);
  Future<PromoCodeRedemption> redeem(String rawCode, String uid) async {
    final code = rawCode.trim();
    if (code.isEmpty) {
      return const PromoCodeRedemption(
          result: PromoCodeRedemptionResult.notFound);
    }
    final response = await _billing.call('promo', {'code': code});
    final result = PromoCodeRedemptionResult.values.firstWhere(
        (value) => value.name == response['result'],
        orElse: () => PromoCodeRedemptionResult.notFound);
    return PromoCodeRedemption(
        result: result, grantsDays: (response['grantsDays'] as num?)?.toInt());
  }
}

/// A person's own invite code and how many friends have used it.
class ReferralInfo {
  final String code;
  final int count;
  final int max;
  final int days;
  const ReferralInfo({required this.code, required this.count, required this.max, required this.days});
}

class ReferralRepository {
  final BillingClient _billing;
  ReferralRepository(this._billing);

  Future<ReferralInfo> myCode() async {
    final response = await _billing.call('referralCode');
    final code = response['code'];
    if (code is! String || code.isEmpty) {
      throw const BillingClientException('billing_unavailable');
    }
    return ReferralInfo(
      code: code,
      count: (response['count'] as num?)?.toInt() ?? 0,
      max: (response['max'] as num?)?.toInt() ?? 5,
      days: (response['days'] as num?)?.toInt() ?? 30,
    );
  }
}

final referralRepositoryProvider = Provider<ReferralRepository>(
    (ref) => ReferralRepository(ref.watch(billingClientProvider)));

/// Fetched when the invite card opens, never at start-up.
final referralInfoProvider = FutureProvider.autoDispose<ReferralInfo>(
    (ref) => ref.watch(referralRepositoryProvider).myCode());

final promoCodeRepositoryProvider = Provider<PromoCodeRepository>(
    (ref) => PromoCodeRepository(ref.watch(billingClientProvider)));
