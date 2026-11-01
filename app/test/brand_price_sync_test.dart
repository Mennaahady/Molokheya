import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:molokheya/data/services/brand_price_sync.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final source = File('assets/data/brand_prices.json').readAsStringSync();
  Map<String, dynamic> snapshot(String revision, [String? payload]) => {
        'revision': List.filled(64, revision).join(),
        'published_at': '2026-10-31T00:00:00Z',
        'payload': payload ?? source,
      };
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('new snapshot is saved; repeat refresh is unchanged', () async {
    final sync = BrandPriceSync(remote: () async => snapshot('a'));
    expect(await sync.refresh(), PriceRefreshResult.updated);
    expect(await sync.refresh(), PriceRefreshResult.unchanged);
    expect((await sync.load()).products.length, 586);
  });
  test('offline and invalid responses retain saved prices', () async {
    await BrandPriceSync(remote: () async => snapshot('a')).refresh();
    final before = (await SharedPreferences.getInstance())
        .getString(BrandPriceSync.cacheKey);
    expect(
        await BrandPriceSync(
                remote: () async => throw const SocketException('offline'))
            .refresh(),
        PriceRefreshResult.failed);
    final json = jsonDecode(source) as Map<String, dynamic>;
    (json['products'] as List).first['price_egp'] = 0;
    expect(
        await BrandPriceSync(
            remote: () async => snapshot('b', jsonEncode(json))).refresh(),
        PriceRefreshResult.failed);
    expect(
        (await SharedPreferences.getInstance())
            .getString(BrandPriceSync.cacheKey),
        before);
  });
  test('no publication is reported honestly and corrupt cache falls back',
      () async {
    expect(await BrandPriceSync(remote: () async => null).refresh(),
        PriceRefreshResult.unavailable);
    SharedPreferences.setMockInitialValues({BrandPriceSync.cacheKey: 'broken'});
    expect((await BrandPriceSync().load()).products.length, 586);
    expect(await BrandPriceSync(remote: () async => snapshot('a')).refresh(), PriceRefreshResult.updated);
  });
  test('older publication cannot replace a newer saved snapshot', () async {
    await BrandPriceSync(remote: () async => snapshot('a')).refresh();
    expect(
        await BrandPriceSync(
            remote: () async => {
                  ...snapshot('b'),
                  'published_at': '2026-10-30T00:00:00Z'
                }).refresh(),
        PriceRefreshResult.unchanged);
  });
}
