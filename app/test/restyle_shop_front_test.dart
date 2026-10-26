import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/brand_header_band.dart';
import 'package:molokheya/widgets/gradient_app_bar.dart';
import 'package:molokheya/widgets/shop_front.dart';
import 'package:molokheya/widgets/textured_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home) => ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a plain screen hangs one awning from its app bar', (tester) async {
    await tester.pumpWidget(_app(const TexturedScaffold(
      appBar: GradientAppBar(title: Text('Favorites')),
      body: SizedBox(),
    )));
    expect(find.byType(AwningStripe), findsOneWidget);
    final bar = tester.getSize(find.byType(GradientAppBar));
    expect(bar.height, kToolbarHeight + GradientAppBar.awningHeight);
  });

  testWidgets('a band screen gets the awning from the scaffold, not the bar', (tester) async {
    await tester.pumpWidget(_app(const TexturedScaffold(
      extendBodyBehindAppBar: true,
      appBar: GradientAppBar(title: Text('Planner'), transparentBackground: true, flushBottom: true),
      band: BrandHeaderBand(child: Text('This week')),
      body: SizedBox(),
    )));
    expect(find.byType(AwningStripe), findsOneWidget, reason: 'one awning, hanging from the band');
  });

  testWidgets('a screen that draws its own awning can switch the bar one off', (tester) async {
    await tester.pumpWidget(_app(const TexturedScaffold(
      appBar: GradientAppBar(title: Text('Molokheya+'), awning: false),
      body: AwningStripe(height: 30, topBand: 14),
    )));
    expect(find.byType(AwningStripe), findsOneWidget);
  });

  testWidgets('the sticker card has the ink outline and the hard gold shadow', (tester) async {
    await tester.pumpWidget(_app(const Scaffold(body: Center(child: StickerCard(child: Text('Total'))))));
    final box = tester.widget<DecoratedBox>(find.descendant(
      of: find.byType(StickerCard),
      matching: find.byType(DecoratedBox),
    ));
    final decoration = box.decoration as BoxDecoration;
    expect((decoration.border! as Border).top.color, AppTheme.darkColor);
    final shadow = decoration.boxShadow!.single;
    expect(shadow.color, AppTheme.accentGold);
    expect(shadow.blurRadius, 0);
  });
}
