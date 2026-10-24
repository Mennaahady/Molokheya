import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/cost_figure.dart';
import 'package:molokheya/widgets/shop_front.dart';

Widget _app(Widget child, {Locale locale = const Locale('en')}) => ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: child),
      ),
    );

void main() {
  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets('a price sticker row fits a 320 wide card in ${locale.languageCode}', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          const Padding(
            padding: EdgeInsets.all(16),
            child: CostFigure(
              egp: 1234.5,
              layout: CostFigureLayout.inline,
              alignment: CrossAxisAlignment.start,
              caption: 'per serving',
              sticker: true,
            ),
          ),
          locale: locale,
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(PriceSticker), findsOneWidget);
    });
  }

  testWidgets('the sticker puts dark type on the gold, never green on gold', (tester) async {
    await tester.pumpWidget(
      _app(const CostFigure(egp: 21, layout: CostFigureLayout.inline, caption: 'per serving', sticker: true)),
    );
    await tester.pump();

    final amount = tester.widget<Text>(find.descendant(of: find.byType(PriceSticker), matching: find.byType(Text)));
    expect(amount.style?.color, AppTheme.darkColor);
  });

  testWidgets('the plain figure is unchanged when no sticker is asked for', (tester) async {
    await tester.pumpWidget(_app(const CostFigure(egp: 21)));
    await tester.pump();

    expect(find.byType(PriceSticker), findsNothing);
  });

  testWidgets('the awning and the sign board lay out at phone width', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(const Column(children: [AwningStripe(), ShopSign(text: 'Molokheya'), AwningStripe(color: AppTheme.cream)])),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('the entrance animation ends fully visible and in place', (tester) async {
    await tester.pumpWidget(
      _app(const ShopEntrance(slideY: 14, scaleFrom: 0.9, delay: Duration(milliseconds: 150), child: Text('sign'))),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, lessThan(1));

    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
    expect(find.text('sign'), findsOneWidget);
  });

  testWidgets('the entrance is skipped when the phone asks for reduced motion', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _app(const ShopEntrance(slideY: 14, child: Text('sign'))),
      ),
    );

    expect(find.byType(Opacity), findsNothing);
    expect(find.text('sign'), findsOneWidget);
  });

  testWidgets('an awning with a top band lays out and keeps its height', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const Column(children: [AwningStripe(height: 30, topBand: 14)])));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AwningStripe)).height, 30);
  });
}
