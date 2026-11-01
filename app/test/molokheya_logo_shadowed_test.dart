import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/widgets/molokheya_logo.dart';

void main() {
  testWidgets('the shadowed logo has a dark ring and a hard shadow, and takes no extra room', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Center(child: MolokheyaLogo(size: 88, shadowed: true)))),
    );

    final container = tester.widget<Container>(find.descendant(
      of: find.byType(MolokheyaLogo),
      matching: find.byType(Container),
    ));
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect((decoration.border! as Border).top.color, AppTheme.darkColor);

    final shadow = decoration.boxShadow!.single;
    expect(shadow.color, AppTheme.darkColor);
    expect(shadow.blurRadius, 0, reason: 'a hard shadow, like the landing page badge');
    expect(shadow.offset.dx, greaterThan(0));
    expect(shadow.offset.dy, shadow.offset.dx);

    expect(tester.getSize(find.byType(MolokheyaLogo)), const Size(88, 88));
  });

  testWidgets('the shadow takes its colour from shadowColor, gold on the gradient screens', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: MolokheyaLogo(size: 88, shadowed: true, shadowColor: AppTheme.accentGold))),
    ));
    final container = tester.widget<Container>(find.descendant(
      of: find.byType(MolokheyaLogo),
      matching: find.byType(Container),
    ));
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.boxShadow!.single.color, AppTheme.accentGold);
    expect((decoration.border! as Border).top.color, AppTheme.darkColor, reason: 'the ring stays dark');
  });

  testWidgets('every logo is the same badge, at any size', (tester) async {
    for (final size in [18.0, 28.0, 64.0, 120.0]) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: MolokheyaLogo(size: size)))));
      final container = tester.widget<Container>(find.descendant(
        of: find.byType(MolokheyaLogo),
        matching: find.byType(Container),
      ));
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.shape, BoxShape.circle, reason: 'size $size');
      expect((decoration.border! as Border).top.color, AppTheme.darkColor, reason: 'size $size');
      expect(decoration.boxShadow!.single.blurRadius, 0, reason: 'size $size');
      expect(tester.getSize(find.byType(MolokheyaLogo)), Size(size, size));
    }
  });
}
