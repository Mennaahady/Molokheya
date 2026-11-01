import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/services/billing_client.dart';

/// Explicit test entrypoint. Never falls back to the production Firebase project.
Future<void> main() async {
  if (kReleaseMode) {
    throw StateError('The QA entrypoint cannot ship as a release.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  const hostOverride = String.fromEnvironment('QA_EMULATOR_HOST');
  final host = hostOverride.isNotEmpty
      ? hostOverride
      : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? '10.0.2.2'
          : (kIsWeb ? 'localhost' : '127.0.0.1'));
  if (!const ['127.0.0.1', 'localhost', '10.0.2.2'].contains(host)) {
    throw StateError('QA accepts only local emulator hosts.');
  }
  await Firebase.initializeApp(
      options: const FirebaseOptions(
    apiKey: 'demo-molokheya-qa-key',
    appId: '1:123456789:web:localqa',
    messagingSenderId: '123456789',
    projectId: 'demo-molokheya-qa',
    storageBucket: 'demo-molokheya-qa.appspot.com',
  ));
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  FirebaseFirestore.instance.settings = Settings(
      host: '$host:8080', sslEnabled: false, persistenceEnabled: false);
  await FirebaseStorage.instance.useStorageEmulator(host, 9199);
  runApp(ProviderScope(overrides: [
    billingClientProvider.overrideWithValue(BillingClient(
        endpoint: 'http://$host:5001/demo-molokheya-qa/europe-west1/billing')),
  ], child: const MolokheyaApp()));
}
