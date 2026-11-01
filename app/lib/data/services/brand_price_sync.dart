import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/brand_price_repository.dart';

enum PriceRefreshResult { updated, unchanged, unavailable, failed }

/// Remote reads never trigger collection. The private scheduler owns that work.
class BrandPriceSync {
  static const cacheKey = 'brand_price_catalog_v1';
  final Future<Map<String, dynamic>?> Function()? remote;
  final http.Client? client;
  BrandPriceSync({this.remote, this.client});

  Map<String, dynamic> validate(Map<String, dynamic> snapshot) {
    final payload = snapshot['payload'];
    if (payload is! String ||
        payload.length > 900000 ||
        snapshot['revision'] is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(snapshot['revision'] as String)) {
      throw const FormatException('Invalid price snapshot');
    }
    final json = jsonDecode(payload) as Map<String, dynamic>;
    final catalog = BrandPriceCatalog.fromJson(json);
    if (json['schema_version'] != 1 ||
        catalog.products.isEmpty ||
        catalog.products.length != (json['products'] as List).length ||
        catalog.products.any((p) => p.checkedAt
            .isAfter(DateTime.now().toUtc().add(const Duration(minutes: 5))))) {
      throw const FormatException('Invalid price observations');
    }
    return json;
  }

  Future<BrandPriceCatalog> load() async {
    try {
      final cached =
          (await SharedPreferences.getInstance()).getString(cacheKey);
      if (cached != null) {
        return BrandPriceCatalog.fromJson(
            validate(jsonDecode(cached) as Map<String, dynamic>));
      }
    } catch (_) {/* Corrupt cache falls back to the curated bundled catalog. */}
    return BrandPriceCatalog.fromJson(
        jsonDecode(await rootBundle.loadString('assets/data/brand_prices.json'))
            as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>?> _fetch() async {
    if (remote != null) return remote!();
    const endpoint = String.fromEnvironment('PRICE_SYNC_URL');
    if (endpoint.isNotEmpty) {
      final uri = Uri.parse('$endpoint/catalog');
      if (uri.scheme != 'https' &&
          !(uri.scheme == 'http' &&
              const ['localhost', '127.0.0.1'].contains(uri.host))) {
        throw const FormatException('Insecure price endpoint');
      }
      final transport = client ?? http.Client();
      try {
        final response =
            await transport.get(uri).timeout(const Duration(seconds: 15));
        if (response.statusCode == 503 || response.statusCode == 404) {
          return null;
        }
        if (response.statusCode != 200 || response.bodyBytes.length > 1000000) {
          throw const FormatException('Price service failed');
        }
        return jsonDecode(response.body) as Map<String, dynamic>;
      } finally {
        if (client == null) transport.close();
      }
    }
    final doc = await FirebaseFirestore.instance
        .doc('price_catalogs/current')
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return doc.data();
  }

  Future<PriceRefreshResult> refresh() async {
    try {
      final snapshot = await _fetch();
      if (snapshot == null || snapshot['payload'] == null) {
        return PriceRefreshResult.unavailable;
      }
      validate(snapshot);
      final prefs = await SharedPreferences.getInstance();
      final previous = prefs.getString(cacheKey);
      Map<String, dynamic>? old;
      if (previous != null) {
        try {
          final candidate = jsonDecode(previous) as Map<String, dynamic>;
          validate(candidate);
          DateTime.parse(candidate['published_at'] as String);
          old = candidate;
        } catch (_) {
          /* A valid remote catalog repairs a corrupt local cache. */
        }
      }
      if (old?['revision'] == snapshot['revision']) {
        return PriceRefreshResult.unchanged;
      }
      // A delayed replica must never roll the device back to an older publication.
      final published = DateTime.parse(snapshot['published_at'] as String);
      if (published
          .isAfter(DateTime.now().toUtc().add(const Duration(minutes: 5)))) {
        throw const FormatException('Future publication');
      }
      if (old != null &&
          published.isBefore(DateTime.parse(old['published_at'] as String))) {
        return PriceRefreshResult.unchanged;
      }
      if (!await prefs.setString(cacheKey, jsonEncode(snapshot))) {
        throw StateError('Cache write failed');
      }
      return PriceRefreshResult.updated;
    } catch (_) {
      return PriceRefreshResult.failed;
    }
  }
}

final brandPriceSyncProvider =
    Provider<BrandPriceSync>((ref) => BrandPriceSync());
