import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molokheya/widgets/mark_cooked_dialog.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/star_rating.dart';

void main() {
  for (final language in ['en', 'ar']) {
    testWidgets('rating controls are named and reachable in $language',
        (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        int? selected;
        await tester.pumpWidget(MaterialApp(
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
              body: Column(children: [
            StarRatingPicker(
                initialRating: null,
                onRatingSelected: (value) => selected = value),
            const StarRating(rating: 4),
          ])),
        ));
        await tester.pumpAndSettle();
        final l10n =
            AppLocalizations.of(tester.element(find.byType(StarRatingPicker)))!;
        for (var i = 1; i <= 5; i++) {
          expect(
              find.byTooltip(l10n.ratingStarSemanticLabel(i)), findsOneWidget);
        }
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await tester.tap(find.byTooltip(l10n.ratingStarSemanticLabel(3)));
        await tester.pump();
        expect(selected, 3);
        expect(find.bySemanticsLabel(l10n.ratingStarSemanticLabel(4)),
            findsWidgets);
      } finally {
        semantics.dispose();
      }
    });
  }
  testWidgets('cooked rating dialog fits a 320px screen', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: MarkCookedDialog(entryId: 'qa-rating')),
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
