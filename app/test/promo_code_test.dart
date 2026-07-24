import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/promo_code.dart';

void main() {
  group('PromoCode.isRedeemable', () {
    test('an active, unexpired, uncapped code is redeemable', () {
      const code = PromoCode(code: 'WELCOME', grantsDays: 30);
      expect(code.isRedeemable, isTrue);
    });

    test('an inactive code is not redeemable', () {
      const code = PromoCode(code: 'PAUSED', grantsDays: 30, active: false);
      expect(code.isRedeemable, isFalse);
    });

    test('a code past its own expiry date is not redeemable', () {
      final code = PromoCode(
        code: 'EXPIRED',
        grantsDays: 30,
        expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(code.isExpired, isTrue);
      expect(code.isRedeemable, isFalse);
    });

    test('a code with a future expiry is not expired', () {
      final code = PromoCode(
        code: 'STILL_VALID',
        grantsDays: 30,
        expiresAt: DateTime.now().add(const Duration(days: 1)),
      );
      expect(code.isExpired, isFalse);
    });

    test('a code at its redemption cap is not redeemable', () {
      const code = PromoCode(code: 'POPULAR', grantsDays: 30, maxRedemptions: 100, redeemedCount: 100);
      expect(code.isAtRedemptionLimit, isTrue);
      expect(code.isRedeemable, isFalse);
    });

    test('a code under its redemption cap is still redeemable', () {
      const code = PromoCode(code: 'ROOM_LEFT', grantsDays: 30, maxRedemptions: 100, redeemedCount: 99);
      expect(code.isAtRedemptionLimit, isFalse);
      expect(code.isRedeemable, isTrue);
    });

    test('a null maxRedemptions means unlimited', () {
      const code = PromoCode(code: 'UNLIMITED', grantsDays: 30, redeemedCount: 999999);
      expect(code.isAtRedemptionLimit, isFalse);
    });
  });

  test('JSON round-trip preserves every field', () {
    final code = PromoCode(
      code: 'ROUNDTRIP',
      grantsDays: 14,
      maxRedemptions: 50,
      redeemedCount: 3,
      active: true,
      expiresAt: DateTime.utc(2026, 6, 1),
    );

    final restored = PromoCode.fromJson('ROUNDTRIP', code.toJson());

    expect(restored.grantsDays, 14);
    expect(restored.maxRedemptions, 50);
    expect(restored.redeemedCount, 3);
    expect(restored.active, isTrue);
    expect(restored.expiresAt, DateTime.utc(2026, 6, 1));
  });
}
