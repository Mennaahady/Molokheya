import 'dart:convert';
import 'package:flutter/foundation.dart' show kReleaseMode, debugPrintStack;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

class BillingClientException implements Exception {
  final String code;
  const BillingClientException(this.code);
  @override
  String toString() => 'BillingClientException($code)';
}

/// Only the authenticated server may grant access; no local receipt-to-tier logic.
class BillingClient {
  final String endpoint;
  final Future<String?> Function() tokenProvider;
  final http.Client? transport;
  BillingClient(
      {this.endpoint = const String.fromEnvironment('BILLING_URL'),
      Future<String?> Function()? tokenProvider,
      this.transport})
      : tokenProvider = tokenProvider ??
            (() async => FirebaseAuth.instance.currentUser?.getIdToken());
  Future<Map<String, dynamic>> call(String action,
      [Map<String, dynamic> values = const {}, String? idToken]) async {
    if (endpoint.isEmpty) {
      throw const BillingClientException('billing_unavailable');
    }
    final uri = Uri.parse(endpoint);
    if (uri.scheme != 'https' &&
        !(!kReleaseMode &&
            uri.scheme == 'http' &&
            const ['localhost', '127.0.0.1', '10.0.2.2'].contains(uri.host))) {
      throw const BillingClientException('billing_unavailable');
    }
    final token = idToken ?? await tokenProvider();
    if (token == null) throw const BillingClientException('unauthorized');
    final client = transport ?? http.Client();
    try {
      final response = await client
          .post(uri,
              headers: {
                'content-type': 'application/json',
                'authorization': 'Bearer $token'
              },
              body: jsonEncode({...values, 'action': action}))
          .timeout(const Duration(seconds: 90));
      if (response.bodyBytes.length > 32000) {
        throw const BillingClientException('billing_unavailable');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        final code = data['error'];
        throw BillingClientException(
            code is String && RegExp(r'^[a-z_]{1,64}$').hasMatch(code)
                ? code
                : 'billing_unavailable');
      }
      return data;
    } on BillingClientException {
      rethrow;
    } catch (error, stack) {
      assert(() {
        debugPrintStack(
            label: 'Billing transport failure (${error.runtimeType})',
            stackTrace: stack);
        return true;
      }());
      throw const BillingClientException('billing_unavailable');
    } finally {
      if (transport == null) client.close();
    }
  }

  Future<String> purchaseContext() async {
    final token = (await call('context'))['accountToken'];
    if (token is! String ||
        !RegExp(r'^[a-fA-F0-9]{8}-(?:[a-fA-F0-9]{4}-){3}[a-fA-F0-9]{12}$')
            .hasMatch(token)) {
      throw const BillingClientException('billing_unavailable');
    }
    return token;
  }

  /// Asks the server to remove this account's private billing records.
  ///
  /// Called after the Firebase user is deleted, with the ID token read just
  /// before: the server accepts it until it expires, and a deleted user can
  /// no longer mint a new one. Repeating the call is safe.
  Future<void> erase(String idToken) async {
    final result = await call('erase', const {}, idToken);
    if (result['erased'] != true) {
      throw const BillingClientException('billing_unavailable');
    }
  }

  Future<void> verify(
      {required String platform,
      required String productId,
      required String proof,
      String? transactionId}) async {
    final result = await call('verify', {
      'platform': platform,
      'productId': productId,
      'proof': proof,
      if (transactionId != null) 'transactionId': transactionId
    });
    if (result['entitlement'] is! Map ||
        (result['entitlement'] as Map)['verification_version'] != 1) {
      throw const BillingClientException('billing_unavailable');
    }
    if (result['activePurchase'] != true) {
      throw const BillingClientException('purchase_inactive');
    }
  }
}

final billingClientProvider = Provider<BillingClient>((ref) => BillingClient());
final billingVerificationBusyProvider = StateProvider<bool>((ref) => false);
final billingVerificationIssueProvider = StateProvider<String?>((ref) => null);
