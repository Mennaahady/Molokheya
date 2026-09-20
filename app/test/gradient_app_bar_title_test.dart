import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/gradient_app_bar.dart';

// 375 wide — the phone width that matters, where these titles overflowed.
const Size _phone = Size(375, 812);

Widget _wrapTitle(Widget title) => ProviderScope(
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          appBar: GradientAppBar(title: title),
          body: const SizedBox.shrink(),
        ),
      ),
    );

Widget _wrap(String title) => _wrapTitle(Text(title));

/// The scale FittedBox settled on: <1 means the title was shrunk to fit.
double _titleScale(WidgetTester tester, String title) {
  final fittedBox = tester.renderObject<RenderBox>(
    find.ancestor(of: find.text(title), matching: find.byType(FittedBox)).first,
  );
  final paragraph = tester.renderObject<RenderParagraph>(find.text(title));
  return fittedBox.size.width / paragraph.size.width;
}

void main() {
  testWidgets('a long title is scaled down, not truncated', (tester) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const title = 'Meals within your budget';
    await tester.pumpWidget(_wrap(title));

    expect(tester.takeException(), isNull);
    // The whole string is still laid out — nothing was cut to "Meals
    // within your ...".
    final paragraph = tester.renderObject<RenderParagraph>(find.text(title));
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(_titleScale(tester, title), lessThan(1.0));
  });

  testWidgets('a title that already fits is left at full size', (tester) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const title = 'History';
    await tester.pumpWidget(_wrap(title));

    expect(tester.takeException(), isNull);
    expect(_titleScale(tester, title), closeTo(1.0, 0.001));
  });

  testWidgets('an empty title still lays out (MealDetailScreen passes one)', (tester) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrapTitle(const SizedBox.shrink()));

    expect(tester.takeException(), isNull);
  });

  testWidgets('a Row title (the subscription screen) is not broken by the fit', (tester) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrapTitle(const Row(
      mainAxisSize: MainAxisSize.min,
      children: [Text('Molokheya'), SizedBox(width: 6), Icon(Icons.star, size: 16)],
    )));

    expect(tester.takeException(), isNull);
    expect(find.text('Molokheya'), findsOneWidget);
  });
}
