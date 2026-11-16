import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/repositories/promo_code_repository.dart';
import 'package:molokheya/data/services/billing_client.dart';

class _Billing extends Fake implements BillingClient {
  _Billing(this.response);
  final Map<String, dynamic> response;
  @override
  Future<Map<String, dynamic>> call(String action,
          [Map<String, dynamic> values = const {}, String? idToken]) async =>
      response;
}

void main() {
  test('the server saying promoActive is not mistaken for a wrong code', () async {
    final repo = PromoCodeRepository(_Billing({'result': 'promoActive'}));
    final r = await repo.redeem('TIKTOK30', 'uid');
    expect(r.result, PromoCodeRedemptionResult.promoActive);
    expect(r.grantsDays, isNull);
  });

  test('success still carries the days', () async {
    final repo = PromoCodeRepository(_Billing({'result': 'success', 'grantsDays': 30}));
    final r = await repo.redeem('TIKTOK30', 'uid');
    expect(r.result, PromoCodeRedemptionResult.success);
    expect(r.grantsDays, 30);
  });
}
