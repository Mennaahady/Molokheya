import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/brand_header_band.dart';
import 'package:molokheya/widgets/gradient_app_bar.dart';
import 'package:molokheya/widgets/molokheya_logo.dart';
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

  testWidgets('under a notch the whole toolbar stays visible above the awning', (tester) async {
    const inset = 47.0; // an iPhone's status bar and notch
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(padding: const EdgeInsets.only(top: inset)),
          child: child!,
        ),
        home: const TexturedScaffold(
          appBar: GradientAppBar(title: Text('Favorites')),
          body: SizedBox(),
        ),
      ),
    ));
    final toolbar = tester.getRect(find.byType(AppBar));
    final awning = tester.getRect(find.byType(AwningStripe));
    // The toolbar proper (below the inset) is the full 56 and ends where the
    // awning starts, so the logo, title and actions are not squeezed or cut.
    expect(toolbar.height, kToolbarHeight + inset);
    expect(awning.top, toolbar.bottom);
    final logo = tester.getCenter(find.byType(MolokheyaLogo).first);
    expect(logo.dy, greaterThan(inset));
    expect(logo.dy, lessThan(toolbar.bottom));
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

  testWidgets('the sticker card has the ink outline and the landing page hard ink shadow', (tester) async {
    await tester.pumpWidget(_app(const Scaffold(body: Center(child: StickerCard(child: Text('Total'))))));
    final box = tester.widget<DecoratedBox>(find.descendant(
      of: find.byType(StickerCard),
      matching: find.byType(DecoratedBox),
    ));
    final decoration = box.decoration as BoxDecoration;
    expect((decoration.border! as Border).top.color, AppTheme.darkColor);
    final shadow = decoration.boxShadow!.single;
    expect(shadow.color, AppTheme.darkColor);
    expect(shadow.blurRadius, 0);
  });

  testWidgets('the everyday card has an outline, a small hard ink shadow and keeps its taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(Scaffold(
      body: Center(
        child: ShopCard(
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: () => taps++, child: const SizedBox(width: 120, height: 60, child: Text('Row'))),
        ),
      ),
    )));
    final box = tester.widget<DecoratedBox>(find.descendant(
      of: find.byType(ShopCard),
      matching: find.byType(DecoratedBox),
    ));
    final decoration = box.decoration as BoxDecoration;
    expect((decoration.border! as Border).top.color, AppTheme.darkColor);
    final shadow = decoration.boxShadow!.single;
    expect(shadow.color, AppTheme.darkColor);
    expect(shadow.blurRadius, 0);
    await tester.tap(find.text('Row'));
    expect(taps, 1);
  });
}
