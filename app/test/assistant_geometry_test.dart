
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/features/assistant/assistant_geometry.dart';

const _screen = Size(400, 800);
const _safe = EdgeInsets.only(top: 40, bottom: 20);

void main() {
  group('clamp', () {
    test('keeps an on-screen position unchanged', () {
      final p = AssistantGeometry.clamp(position: const Offset(100, 300), screen: _screen, safe: _safe);
      expect(p, const Offset(100, 300));
    });

    test('pulls a position back inside the margins and safe area', () {
      final p = AssistantGeometry.clamp(position: const Offset(-50, -50), screen: _screen, safe: _safe);
      expect(p, const Offset(8, 48)); // margin, safe.top + margin
      final q = AssistantGeometry.clamp(position: const Offset(999, 999), screen: _screen, safe: _safe);
      expect(q, const Offset(400 - 56 - 8, 800 - 56 - 8 - 20));
    });

    test('survives a screen smaller than the button area without throwing', () {
      final p = AssistantGeometry.clamp(
        position: const Offset(10, 10),
        screen: const Size(60, 60),
        safe: EdgeInsets.zero,
      );
      expect(p.dx, 8);
      expect(p.dy, 8);
    });
  });

  group('snapToEdge', () {
    test('snaps to the left edge when released in the left half', () {
      final p = AssistantGeometry.snapToEdge(position: const Offset(120, 300), screen: _screen, safe: _safe);
      expect(p, const Offset(8, 300));
    });

    test('snaps to the right edge when released in the right half', () {
      final p = AssistantGeometry.snapToEdge(position: const Offset(260, 300), screen: _screen, safe: _safe);
      expect(p, const Offset(400 - 56 - 8, 300));
    });

    test('also clamps vertically', () {
      final p = AssistantGeometry.snapToEdge(position: const Offset(260, -100), screen: _screen, safe: _safe);
      expect(p.dy, 48);
    });
  });

  group('fractions', () {
    test('round-trip a position', () {
      const original = Offset(8, 300);
      final f = AssistantGeometry.toFractions(position: original, screen: _screen, safe: _safe);
      final back = AssistantGeometry.fromFractions(fractions: f, screen: _screen, safe: _safe);
      expect(back.dx, closeTo(original.dx, 0.001));
      expect(back.dy, closeTo(original.dy, 0.001));
    });

    test('stay on screen after the window is resized smaller', () {
      const f = Offset(1.0, 1.0); // bottom-right corner
      final p = AssistantGeometry.fromFractions(
        fractions: f,
        screen: const Size(300, 500),
        safe: EdgeInsets.zero,
      );
      expect(p.dx, 300 - 56 - 8);
      expect(p.dy, 500 - 56 - 8);
    });

    test('out-of-range stored values are clamped to 0..1', () {
      final p = AssistantGeometry.fromFractions(
        fractions: const Offset(-3, 7),
        screen: _screen,
        safe: _safe,
      );
      expect(p, AssistantGeometry.fromFractions(fractions: const Offset(0, 1), screen: _screen, safe: _safe));
    });

    test('the default sits on the trailing edge above the bottom bar', () {
      final ltr = AssistantGeometry.defaultFractionsFor(TextDirection.ltr);
      final rtl = AssistantGeometry.defaultFractionsFor(TextDirection.rtl);
      expect(ltr.dx, 1.0, reason: 'English: right edge');
      expect(rtl.dx, 0.0, reason: 'Arabic: left edge, away from where the text starts');
      for (final f in [ltr, rtl]) {
        expect(f.dy, greaterThan(0.6));
        expect(f.dy, lessThan(1.0));
      }
    });
  });
}
