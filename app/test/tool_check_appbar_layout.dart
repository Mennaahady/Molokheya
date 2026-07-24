// Temporary layout check — confirms GradientAppBar (with the lantern
// garland in its `bottom:` slot) lays out without overflow/exceptions.
// Not a real test; run explicitly: flutter test test/tool_check_appbar_layout.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/widgets/gradient_app_bar.dart';

void main() {
  testWidgets('GradientAppBar lays out without overflow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          appBar: GradientAppBar(title: Text('Molokheya')),
          body: SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
