import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/repositories/brand_price_repository.dart';

void main() {
  final json =
      jsonDecode(File('assets/data/brand_prices.json').readAsStringSync())
          as Map<String, dynamic>;
  final catalog = BrandPriceCatalog.fromJson(json);
  final raw =
      Map<String, dynamic>.from((json['products'] as List).first as Map);

  test(
      'all Egyptian and World Kitchens ingredients have observed prices and estimates',
      () {
    for (final path in [
      '../seed/seed_data/ingredients.json',
      '../seed/world_seed_data/world_ingredients.json'
    ]) {
      final ingredients = jsonDecode(File(path).readAsStringSync()) as List;
      for (final ingredient in ingredients) {
        final id = ingredient['id'] as String;
        expect(catalog.forIngredient(id), isNotEmpty, reason: id);
        expect(catalog.estimates[id], greaterThan(0), reason: id);
      }
    }
    expect(catalog.products.length, (json['products'] as List).length,
        reason:
            'No imported record should silently fail URL/quantity validation.');
  });

  test(
      'every brand, source and product type has English and Arabic presentation',
      () {
    for (final p in catalog.products) {
      expect(catalog.arabicBrands[p.brand], isNotEmpty, reason: p.brand);
      expect(catalog.arabicSellers[p.seller], isNotEmpty, reason: p.seller);
      expect(catalog.groupLabels[p.group]?['ar'], isNotEmpty, reason: p.group);
      expect(catalog.groupLabels[p.group]?['en'], isNotEmpty, reason: p.group);
      expect(catalog.brandLabel(p.brand, 'en'), p.brand);
      expect(catalog.brandLabel(p.brand, 'ar'), catalog.arabicBrands[p.brand]);
    }
  });

  test('unit prices use the full priced quantity and retain cents', () {
    final p = BrandPrice.fromJson(
        {...raw, 'price_egp': 51.99, 'pack_quantity': .045});
    expect(p.unitPrice, closeTo(1155.333333, .000001));
  });

  test('regular prices age out and future observations are not current', () {
    final p = BrandPrice.fromJson({
      ...raw,
      'price_type': 'regular',
      'checked_at_utc': '2026-10-31T08:00:00Z'
    });
    expect(p.currentAt(DateTime.utc(2026, 10, 31, 7)), isFalse);
    expect(p.currentAt(DateTime.utc(2026, 11, 6, 8)), isTrue);
    expect(p.currentAt(DateTime.utc(2026, 11, 7, 8)), isFalse);
  });

  test(
      'offers expire at the observed countdown and unknown expiry is not invented',
      () {
    final p = BrandPrice.fromJson({
      ...raw,
      'price_type': 'promotion',
      'checked_at_utc': '2026-10-31T08:00:00Z',
      'promotion_expiry_display': 'Ends in 2 hrs'
    });
    expect(p.currentAt(DateTime.utc(2026, 10, 31, 9)), isTrue);
    expect(p.currentAt(DateTime.utc(2026, 10, 31, 10)), isFalse);
    final unknown = BrandPrice.fromJson(
        {...raw, 'price_type': 'promotion', 'promotion_expiry_display': null});
    expect(unknown.currentAt(unknown.checkedAt), isFalse);
  });

  test('source links reject tracking, credentials and unapproved hosts', () {
    for (final url in [
      'http://zadnaeg.com/en/products/test',
      'https://example.com/product',
      'https://user:pass@zadnaeg.com/en/products/test',
      'https://zadnaeg.com/en/products/test?affiliate=1',
      'https://www.talabat.com/egypt/restaurant/1/test?aid=7884&ref=tracking',
      'https://www.talabat.com/egypt/restaurant/1/test?aid=not-a-number'
    ]) {
      expect(BrandPrice.fromJson({...raw, 'product_url': url}).valid, isFalse,
          reason: url);
    }
    expect(
        BrandPrice.fromJson({
          ...raw,
          'product_url':
              'https://www.talabat.com/egypt/restaurant/1/test?aid=7884'
        }).valid,
        isTrue);
  });
}
