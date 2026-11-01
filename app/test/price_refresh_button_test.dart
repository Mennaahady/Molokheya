import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/services/brand_price_sync.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/price_refresh_button.dart';

class PendingSync extends BrandPriceSync {
  final pending = Completer<PriceRefreshResult>();
  int calls = 0;
  @override
  Future<PriceRefreshResult> refresh() {
    calls++;
    return pending.future;
  }
}

void main() {
  for (final lang in ['en', 'ar']) {
    testWidgets(
        '$lang refresh is visible, locks duplicate requests and reports offline fallback',
        (tester) async {
      final sync = PendingSync();
      await tester.pumpWidget(ProviderScope(
          overrides: [brandPriceSyncProvider.overrideWithValue(sync)],
          child: MaterialApp(
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const Scaffold(body: PriceRefreshButton()),
          )));
      final text = lang == 'ar' ? 'تحديث الأسعار' : 'Refresh prices';
      expect(find.text(text), findsOneWidget);
      await tester.tap(find.text(text));
      await tester.pump();
      expect(
          tester.widget<TextButton>(find.byType(TextButton)).onPressed, isNull);
      expect(sync.calls, 1);
      sync.pending.complete(PriceRefreshResult.failed);
      await tester.pumpAndSettle();
      expect(
          find.text(lang == 'ar'
              ? 'معرفناش نحدّث الأسعار. الأسعار المحفوظة لسه موجودة.'
              : 'Could not refresh prices. Your saved prices are still available.'),
          findsOneWidget);
      expect(tester.widget<TextButton>(find.byType(TextButton)).onPressed,
          isNotNull);
    });
  }
}
