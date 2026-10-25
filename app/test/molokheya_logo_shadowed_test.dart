import 'dart:io';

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

  testWidgets('the plain logo stays a plain circle', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: MolokheyaLogo(size: 28)))));
    expect(find.descendant(of: find.byType(MolokheyaLogo), matching: find.byType(Container)), findsNothing);
    expect(find.byType(ClipOval), findsOneWidget);
  });

  // Small chrome keeps the plain circle: a 3px ring and a hard shadow turn to
  // mud at 28px. Only these brand moments may ask for the shadow.
  test('only the brand moments use the shadowed logo', () {
    final users = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('molokheya_logo.dart')) continue;
      if (entity.readAsStringSync().contains('shadowed: true')) {
        users.add(entity.path.replaceAll(r'\', '/'));
      }
    }
    users.sort();
    expect(users, [
      'lib/app.dart',
      'lib/features/auth/auth_gate_screen.dart',
      'lib/features/nutrition_hub/nutrition_hub_screen.dart',
      'lib/features/onboarding/onboarding_screen.dart',
      'lib/features/subscription/subscription_screen.dart',
    ]);
  });
}
