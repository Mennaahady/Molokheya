import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/widgets/chalk.dart';
import 'package:molokheya/widgets/shop_front.dart';

Widget _app(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('chalk lettering is read once by a screen reader, not twice', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const ChalkText('Plan it. Cook it.')));
    // The blurred dust copy is decoration and is excluded from semantics.
    expect(find.bySemanticsLabel('Plan it. Cook it.'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the lettering is the bundled hand face, whatever the caller asks for', (tester) async {
    await tester.pumpWidget(_app(const ChalkText(
      'Hello',
      style: TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 20, color: Colors.red),
    )));
    final styles = tester.widgetList<Text>(find.text('Hello')).map((t) => t.style!);
    expect(styles, hasLength(2)); // the chalk and its dust
    for (final style in styles) {
      expect(style.fontFamily, 'Playpen Sans Arabic');
      expect(style.color == null || style.foreground == null, isTrue,
          reason: 'a text style cannot hold a colour and a paint at once');
      expect(style.color, isNot(Colors.red), reason: 'the caller\'s colour is ignored');
    }
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('the sign board holds its content at $width wide without overflow', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(_app(const SingleChildScrollView(
        child: SignBoardCard(
          margin: EdgeInsets.fromLTRB(16, 16, 21, 21),
          child: SizedBox(
            width: double.infinity,
            child: ChalkText('From our kitchen to yours.', style: TextStyle(fontSize: 24)),
          ),
        ),
      )));
      expect(tester.takeException(), isNull);
      expect(find.byType(ChalkText), findsOneWidget);
    });
  }

  test('the board never repaints: its smudges are fixed', () {
    expect(const ChalkBoardPainter().shouldRepaint(const ChalkBoardPainter()), isFalse);
  });
}
