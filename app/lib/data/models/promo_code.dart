import 'package:cloud_firestore/cloud_firestore.dart';

/// A redeemable promo/discount code, managed via Firebase console (or a
/// future admin tool) — the same "Firestore is the source of truth,
/// updatable without an app release" pattern already used for meals/
/// ingredients/store_types. Redeeming a valid code grants (or extends)
/// premium access directly; it does not touch what Google Play/App Store
/// actually charges for a real purchase — see PromoCodeRepository for why.
class PromoCode {
  final String code;
  final int grantsDays;

  /// Null means unlimited redemptions.
  final int? maxRedemptions;
  final int redeemedCount;
  final bool active;

  /// The code's own expiry (separate from how long a redemption grants
  /// premium for) — null means it never expires on its own.
  final DateTime? expiresAt;

  const PromoCode({
    required this.code,
    required this.grantsDays,
    this.maxRedemptions,
    this.redeemedCount = 0,
    this.active = true,
    this.expiresAt,
  });

  bool get isExpired => expiresAt != null && expiresAt!.isBefore(DateTime.now());

  bool get isAtRedemptionLimit => maxRedemptions != null && redeemedCount >= maxRedemptions!;

  bool get isRedeemable => active && !isExpired && !isAtRedemptionLimit;

  factory PromoCode.fromJson(String code, Map<String, dynamic> json) => PromoCode(
        code: code,
        grantsDays: (json['grants_days'] as num).toInt(),
        maxRedemptions: (json['max_redemptions'] as num?)?.toInt(),
        redeemedCount: (json['redeemed_count'] as num?)?.toInt() ?? 0,
        active: json['active'] as bool? ?? true,
        expiresAt: json['expires_at'] != null ? DateTime.tryParse(json['expires_at'] as String) : null,
      );

  Map<String, dynamic> toJson() => {
        'grants_days': grantsDays,
        'max_redemptions': maxRedemptions,
        'redeemed_count': redeemedCount,
        'active': active,
        'expires_at': expiresAt?.toIso8601String(),
      };

  static PromoCode? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data();
    if (data == null) return null;
    return PromoCode.fromJson(snapshot.id, data);
  }

  static Map<String, dynamic> toFirestore(PromoCode? code, SetOptions? options) => code?.toJson() ?? {};
}
