import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Pure placement maths for the floating assistant button. Left and right are
/// physical (not start/end) so switching language never moves the button.
class AssistantGeometry {
  AssistantGeometry._();

  static const double size = 56;
  static const double margin = 8;

  /// A little above the bottom navigation bar.
  static const double defaultVerticalFraction = 0.82;

  /// The trailing edge of the reading direction: right for English, left for
  /// Arabic. Content starts on the other side, so the button does not sit on
  /// top of the Arabic labels. Only the first-run default follows the
  /// language; once the person drags the button, their physical position is
  /// stored and kept in either language.
  static Offset defaultFractionsFor(TextDirection direction) =>
      Offset(direction == TextDirection.rtl ? 0.0 : 1.0, defaultVerticalFraction);

  static double _minX(EdgeInsets safe) => margin + safe.left;
  static double _minY(EdgeInsets safe) => margin + safe.top;

  static double _maxX(Size screen, EdgeInsets safe) =>
      math.max(_minX(safe), screen.width - size - margin - safe.right);

  static double _maxY(Size screen, EdgeInsets safe) =>
      math.max(_minY(safe), screen.height - size - margin - safe.bottom);

  static Offset clamp({required Offset position, required Size screen, required EdgeInsets safe}) {
    return Offset(
      position.dx.clamp(_minX(safe), _maxX(screen, safe)).toDouble(),
      position.dy.clamp(_minY(safe), _maxY(screen, safe)).toDouble(),
    );
  }

  static Offset snapToEdge({required Offset position, required Size screen, required EdgeInsets safe}) {
    final clamped = clamp(position: position, screen: screen, safe: safe);
    final centreX = clamped.dx + size / 2;
    final x = centreX < screen.width / 2 ? _minX(safe) : _maxX(screen, safe);
    return Offset(x, clamped.dy);
  }

  static Offset toFractions({required Offset position, required Size screen, required EdgeInsets safe}) {
    final spanX = _maxX(screen, safe) - _minX(safe);
    final spanY = _maxY(screen, safe) - _minY(safe);
    return Offset(
      spanX <= 0 ? 0 : ((position.dx - _minX(safe)) / spanX).clamp(0.0, 1.0).toDouble(),
      spanY <= 0 ? 0 : ((position.dy - _minY(safe)) / spanY).clamp(0.0, 1.0).toDouble(),
    );
  }

  static Offset fromFractions({required Offset fractions, required Size screen, required EdgeInsets safe}) {
    final fx = fractions.dx.clamp(0.0, 1.0).toDouble();
    final fy = fractions.dy.clamp(0.0, 1.0).toDouble();
    return Offset(
      _minX(safe) + (_maxX(screen, safe) - _minX(safe)) * fx,
      _minY(safe) + (_maxY(screen, safe) - _minY(safe)) * fy,
    );
  }
}
