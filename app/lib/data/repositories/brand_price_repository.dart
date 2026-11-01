import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/brand_price_sync.dart';

/// A dated research observation, never a promise of stock or a checkout price.
class BrandPrice {
  final String ingredientId, group, brand, product, unit, seller, area;
  final double quantity, price;
  final DateTime checkedAt;
  final Uri url;
  final bool promotion;
  final bool rankable;
  final DateTime? promotionEndsAt;

  BrandPrice.fromJson(Map<String, dynamic> json)
      : ingredientId = json['ingredient_id'] as String,
        group = json['comparison_group'] as String,
        brand = json['brand'] as String,
        product = json['product'] as String,
        unit = json['pack_unit'] as String,
        seller = json['seller'] as String,
        area = json['market_area'] as String,
        quantity = (json['pack_quantity'] as num).toDouble(),
        price = (json['price_egp'] as num).toDouble(),
        checkedAt = DateTime.parse(json['checked_at_utc'] as String).toUtc(),
        url = Uri.parse(json['product_url'] as String),
        rankable = json['rankable'] as bool? ?? true,
        promotion = json['price_type'] == 'promotion',
        promotionEndsAt = _offerEnd(json);

  // Recompute rather than trusting a separately rounded unit-price field.
  double get unitPrice => price / quantity;

  bool get valid =>
      quantity.isFinite &&
      quantity > 0 &&
      price.isFinite &&
      price > 0 &&
      const ['kg', 'l', 'piece'].contains(unit) &&
      brand.trim().isNotEmpty &&
      group.isNotEmpty &&
      url.scheme == 'https' &&
      url.userInfo.isEmpty &&
      const [
        'www.carrefouregypt.com',
        'spinneys-egypt.com',
        'baladyfarms.co',
        'gourmetegypt.com',
        'zadnaeg.com',
        'www.talabat.com'
      ].contains(url.host) &&
      // Talabat's numeric area id is a functional delivery-menu selector.
      // Other query strings, including tracking and affiliate parameters, fail.
      (!url.hasQuery ||
          (url.host == 'www.talabat.com' &&
              url.path.startsWith('/egypt/restaurant/') &&
              url.queryParametersAll.length == 1 &&
              url.queryParametersAll['aid']?.length == 1 &&
              RegExp(r'^\d+$').hasMatch(url.queryParameters['aid'] ?? ''))) &&
      !url.hasFragment;

  /// Regular observations age out after seven days. Offers without an explicit
  /// countdown are marked as needing a price recheck. No timer is invented from 'promotion'.
  bool currentAt(DateTime now) {
    final utc = now.toUtc();
    if (utc.isBefore(checkedAt) ||
        !utc.isBefore(checkedAt.add(const Duration(days: 7)))) {
      return false;
    }
    return !promotion ||
        (promotionEndsAt != null && utc.isBefore(promotionEndsAt!));
  }

  static DateTime? _offerEnd(Map<String, dynamic> json) {
    final display = json['promotion_expiry_display'] as String? ?? '';
    // The visible whole-hour countdown is rounded down conservatively.
    final match = RegExp(r'^Ends in (\d+) hrs?$', caseSensitive: false)
        .firstMatch(display.trim());
    if (match == null) return null;
    return DateTime.parse(json['checked_at_utc'] as String)
        .toUtc()
        .add(Duration(hours: int.parse(match.group(1)!)));
  }
}

class BrandPriceCatalog {
  final List<BrandPrice> products;
  final Map<String, double> estimates;
  final Map<String, String> arabicBrands;
  final Map<String, String> arabicSellers;
  final Map<String, Map<String, String>> groupLabels;

  BrandPriceCatalog.fromJson(Map<String, dynamic> json)
      : arabicBrands =
            Map<String, String>.from(json['brand_names_ar'] as Map? ?? {}),
        arabicSellers =
            Map<String, String>.from(json['seller_names_ar'] as Map? ?? {}),
        estimates =
            (json['ingredient_estimates_per_100g'] as Map<String, dynamic>? ??
                    {})
                .map((key, value) => MapEntry(key, (value as num).toDouble())),
        products = (json['products'] as List)
            .map((row) =>
                BrandPrice.fromJson(Map<String, dynamic>.from(row as Map)))
            .where((p) => p.valid)
            .toList(growable: false),
        groupLabels = (json['group_labels'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(key, Map<String, String>.from(value as Map)),
        );

  List<BrandPrice> forIngredient(String id) =>
      products.where((p) => p.ingredientId == id).toList(growable: false);

  String brandLabel(String brand, String language) =>
      language == 'ar' ? arabicBrands[brand] ?? brand : brand;

  String sellerLabel(String seller, String language) =>
      language == 'ar' ? arabicSellers[seller] ?? seller : seller;

  String groupLabel(String group, String language) =>
      groupLabels[group]?[language] ?? groupLabels[group]?['en'] ?? group;
}

final brandPriceCatalogProvider = FutureProvider<BrandPriceCatalog>(
    (ref) => ref.watch(brandPriceSyncProvider).load());
