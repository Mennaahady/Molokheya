// Scratch layout check — pumps GradientAppBar on its own and confirms it
// lays out with no overflow or exceptions. Handy for eyeballing a change
// to the bar without running the whole suite.
//
// Not collected by `flutter test`, because the filename is not
// *_test.dart. Run it explicitly:
//
//   flutter test test/tool_check_appbar_layout.dart
//
// It needs a ProviderScope even though nothing here reads a provider:
// GradientAppBar always appends a LanguageToggleButton, which watches one.
//
// The regression cover for this widget lives in
// gradient_app_bar_title_test.dart, which makes the same no-exception
// assertion and also pins how a long title behaves at 375 width. This
// file is only a scratch harness and nothing depends on it.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/widgets/gradient_app_bar.dart';

void main() {
  testWidgets('GradientAppBar lays out without overflow', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            appBar: GradientAppBar(title: Text('Molokheya')),
            body: SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
