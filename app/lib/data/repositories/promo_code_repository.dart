import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firestore_service.dart';
import 'meal_repository.dart';

/// Every way a redemption attempt can resolve — deliberately explicit
/// (not a single bool) so the UI can give a specific, honest reason
/// instead of a generic "invalid code."
enum PromoCodeRedemptionResult { success, notFound, inactive, expired, limitReached, alreadyRedeemed }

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
  final FirestoreService _firestore;

  PromoCodeRepository(this._firestore);

  Future<PromoCodeRedemption> redeem(String rawCode, String uid) async {
    final code = rawCode.trim();
    if (code.isEmpty) {
      return const PromoCodeRedemption(result: PromoCodeRedemptionResult.notFound);
    }

    return FirebaseFirestore.instance.runTransaction<PromoCodeRedemption>((transaction) async {
      final codeRef = _firestore.promoCodeDoc(code);
      final redeemedRef = _firestore.redeemedPromoCodeDoc(uid, code);

      final codeSnapshot = await transaction.get(codeRef);
      final promo = codeSnapshot.data();
      if (promo == null) {
        return const PromoCodeRedemption(result: PromoCodeRedemptionResult.notFound);
      }

      final alreadyRedeemedSnapshot = await transaction.get(redeemedRef);
      if (alreadyRedeemedSnapshot.exists) {
        return const PromoCodeRedemption(result: PromoCodeRedemptionResult.alreadyRedeemed);
      }

      if (!promo.active) {
        return const PromoCodeRedemption(result: PromoCodeRedemptionResult.inactive);
      }
      if (promo.isExpired) {
        return const PromoCodeRedemption(result: PromoCodeRedemptionResult.expired);
      }
      if (promo.isAtRedemptionLimit) {
        return const PromoCodeRedemption(result: PromoCodeRedemptionResult.limitReached);
      }

      transaction.update(codeRef, {'redeemed_count': promo.redeemedCount + 1});
      transaction.set(redeemedRef, {'redeemed_at': DateTime.now().toIso8601String()});

      return PromoCodeRedemption(result: PromoCodeRedemptionResult.success, grantsDays: promo.grantsDays);
    });
  }
}

final promoCodeRepositoryProvider = Provider<PromoCodeRepository>(
  (ref) => PromoCodeRepository(ref.watch(firestoreServiceProvider)),
);
