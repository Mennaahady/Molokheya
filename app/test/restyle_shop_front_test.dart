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

  testWidgets('every header is the awning over a cream row, one awning only', (tester) async {
    await tester.pumpWidget(_app(const TexturedScaffold(
      appBar: GradientAppBar(title: Text('Favorites')),
      body: SizedBox(),
    )));
    expect(find.byType(AwningStripe), findsOneWidget);
    final bar = tester.getSize(find.byType(GradientAppBar));
    expect(bar.height, GradientAppBar.awningHeight + GradientAppBar.rowHeight);
    expect(find.byType(MolokheyaLogo), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
  });

  testWidgets('under a notch the awning starts right below the status bar and nothing is cut', (tester) async {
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
    final awning = tester.getRect(find.byType(AwningStripe));
    expect(awning.top, inset, reason: 'the tabs hang straight from the status bar strip');
    final logo = tester.getRect(find.byType(MolokheyaLogo));
    expect(logo.top, greaterThanOrEqualTo(inset + GradientAppBar.awningHeight));
    final bar = tester.getRect(find.byType(GradientAppBar));
    expect(bar.height, inset + GradientAppBar.awningHeight + GradientAppBar.rowHeight);
  });

  testWidgets('a screen you can go back from shows a back button, a root screen does not', (tester) async {
    await tester.pumpWidget(_app(const TexturedScaffold(
      appBar: GradientAppBar(title: Text('Root')),
      body: SizedBox(),
    )));
    expect(find.byIcon(Icons.arrow_back), findsNothing);

    await tester.pumpWidget(_app(Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const TexturedScaffold(
                appBar: GradientAppBar(title: Text('Detail')),
                body: SizedBox(),
              ),
            )),
            child: const Text('open'),
          ),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsNothing);
  });

  // The two busiest headers in the app: Home (history and favourites, no back
  // button) and the recipe page (back button and one action).
  for (final width in [320.0, 360.0]) {
    for (final withBack in [false, true]) {
      testWidgets('the header fits a $width wide phone ${withBack ? "with a back button and one action" : "with two actions"}',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        final actions = [
          IconButton(icon: const Icon(Icons.history), onPressed: () {}),
          if (!withBack) IconButton(icon: const Icon(Icons.favorite_border), onPressed: () {}),
        ];
        Widget screen() => TexturedScaffold(
              appBar: GradientAppBar(title: const Text('Molokheya'), actions: actions),
              body: const SizedBox(),
            );
        await tester.pumpWidget(withBack
            ? _app(Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen())),
                    child: const Text('open'),
                  ),
                ),
              ))
            : _app(screen()));
        if (withBack) {
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull, reason: 'no overflow at $width');
        expect(find.text('Molokheya'), findsOneWidget);
        final title = tester.getSize(find.text('Molokheya'));
        expect(title.width, greaterThan(40), reason: 'the title keeps a readable width');
      });
    }
  }

  testWidgets('a band screen no longer draws a second awning', (tester) async {
    await tester.pumpWidget(_app(const TexturedScaffold(
      appBar: GradientAppBar(title: Text('Home')),
      band: BrandHeaderBand(child: Text('Hello')),
      body: SizedBox(),
    )));
    expect(find.byType(AwningStripe), findsOneWidget, reason: 'only the header has one');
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
