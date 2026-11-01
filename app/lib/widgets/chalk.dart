import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// A small tile of chalk grain: mostly solid chalk white, with scattered
/// specks that are thinner and a few that are missing altogether, the way
/// chalk skips on a board. Built once from a fixed seed, so the lettering
/// looks the same on every launch and on every device.
///
/// Used as the fill of [ChalkText]. Any font works, Arabic included, so the
/// chalk look needs no extra typeface.
class ChalkGrain {
  ChalkGrain._();

  static const int _size = 96;
  static Future<ui.Image>? _image;

  static Future<ui.Image> load() => _image ??= _build();

  static Future<ui.Image> _build() {
    final random = math.Random(41);
    // Pressure: a coarse grid of how hard the chalk was pressed, blended
    // smoothly across the tile (and wrapping, so the tile joins up), which
    // makes patches of a stroke solid and patches faint.
    const cells = 6;
    final pressure = List<double>.generate(cells * cells, (_) => 0.62 + random.nextDouble() * 0.38);
    double press(double x, double y) {
      final gx = x / _size * cells;
      final gy = y / _size * cells;
      final x0 = gx.floor();
      final y0 = gy.floor();
      final fx = gx - x0;
      final fy = gy - y0;
      double at(int cx, int cy) => pressure[(cy % cells) * cells + (cx % cells)];
      final top = at(x0, y0) * (1 - fx) + at(x0 + 1, y0) * fx;
      final bottom = at(x0, y0 + 1) * (1 - fx) + at(x0 + 1, y0 + 1) * fx;
      return top * (1 - fy) + bottom * fy;
    }

    final pixels = Uint8List(_size * _size * 4);
    for (var y = 0; y < _size; y++) {
      for (var x = 0; x < _size; x++) {
        final i = y * _size + x;
        final roll = random.nextDouble();
        // Grain: some texels missing, more thin, the rest solid.
        final grain = roll < 0.07
            ? 0.05 + random.nextDouble() * 0.20
            : roll < 0.30
                ? 0.45 + random.nextDouble() * 0.30
                : 0.90 + random.nextDouble() * 0.10;
        final alpha = (255 * grain * press(x.toDouble(), y.toDouble())).clamp(0, 255).round();
        // A touch of tone variation so it is not a flat white.
        final tone = 232 + random.nextInt(24);
        // The engine reads raw pixels as premultiplied, so each colour
        // channel is scaled by the alpha. Straight values would leave the
        // thin specks brighter than they are opaque and they would draw as
        // solid white, which is exactly what the first version did.
        pixels[i * 4] = tone * alpha ~/ 255;
        pixels[i * 4 + 1] = (tone - 2) * alpha ~/ 255;
        pixels[i * 4 + 2] = (tone - 12) * alpha ~/ 255;
        pixels[i * 4 + 3] = alpha;
      }
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(pixels, _size, _size, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }
}

/// Text written in chalk: a grainy fill that breaks up like chalk on slate,
/// over a faint blurred copy that reads as dust around the strokes. Falls
/// back to plain chalk colour for the instant before the grain is ready.
///
/// Takes the colour from [chalk] and ignores any colour on [style], because a
/// text style cannot hold both a colour and a shader fill.
class ChalkText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final Color chalk;

  const ChalkText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.chalk = AppTheme.chalkWhite,
  });

  @override
  State<ChalkText> createState() => _ChalkTextState();
}

class _ChalkTextState extends State<ChalkText> {
  ui.Image? _grain;

  @override
  void initState() {
    super.initState();
    ChalkGrain.load().then((image) {
      if (mounted) setState(() => _grain = image);
    });
  }

  /// [source] without its colour, so a shader fill can be set on it.
  ///
  /// The face is always the hand lettering, at a size a little above the
  /// caller's: handwriting sits smaller on the line than the type it
  /// replaces, so the same number reads undersized.
  static TextStyle _withoutColor(TextStyle source) => TextStyle(
        fontFamily: 'Playpen Sans Arabic',
        fontVariations: const [FontVariation('wght', 600)],
        fontSize: (source.fontSize ?? 14) * 1.12,
        letterSpacing: source.letterSpacing,
        wordSpacing: source.wordSpacing,
        height: source.height ?? 1.35,
      );

  @override
  Widget build(BuildContext context) {
    final base = _withoutColor(widget.style ?? DefaultTextStyle.of(context).style);
    final grain = _grain;

    final TextStyle fill;
    if (grain == null) {
      fill = base.copyWith(color: widget.chalk);
    } else {
      final paint = Paint()
        ..shader = ui.ImageShader(
          grain,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.diagonal3Values(1.2, 1.2, 1).storage,
        );
      // The grain is chalk white; a different chalk colour tints it, so the
      // yellow title is yellow chalk with the same breaks in it.
      if (widget.chalk != AppTheme.chalkWhite) {
        paint.colorFilter = ColorFilter.mode(widget.chalk, BlendMode.modulate);
      }
      fill = base.copyWith(foreground: paint);
    }
    final dust = base.copyWith(
      foreground: Paint()
        ..color = widget.chalk.withValues(alpha: 0.36)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );

    return Stack(
      children: [
        ExcludeSemantics(
          child: Transform.translate(
            offset: const Offset(0.8, 0.8),
            child: Text(widget.text, textAlign: widget.textAlign, style: dust),
          ),
        ),
        Text(widget.text, textAlign: widget.textAlign, style: fill),
      ],
    );
  }
}

/// The board itself: slate green with soft chalk smudges and eraser sweeps,
/// and a darker edge where it sits in its frame. Fixed seed, so the smudges
/// never move.
class ChalkBoardPainter extends CustomPainter {
  const ChalkBoardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas.save();
    canvas.clipRRect(shape);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.boardGreen, AppTheme.boardGreenDark],
        ).createShader(rect),
    );

    final random = math.Random(7);
    // Wide, soft smudges of old chalk dust.
    for (var i = 0; i < 7; i++) {
      final center = Offset(random.nextDouble() * size.width, random.nextDouble() * size.height);
      final w = size.width * (0.35 + random.nextDouble() * 0.4);
      final h = 16 + random.nextDouble() * 26;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate((random.nextDouble() - 0.5) * 0.5);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.035 + random.nextDouble() * 0.035)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      canvas.restore();
    }
    // Two broad strokes where a cloth has been wiped across.
    final sweep = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    canvas.drawLine(Offset(size.width * 0.08, size.height * 0.30), Offset(size.width * 0.62, size.height * 0.18), sweep);
    canvas.drawLine(Offset(size.width * 0.38, size.height * 0.86), Offset(size.width * 0.94, size.height * 0.70), sweep);

    canvas.restore();

    // The board's own edge, a little darker than its face.
    canvas.drawRRect(
      shape.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.black.withValues(alpha: 0.28),
    );
  }

  @override
  bool shouldRepaint(covariant ChalkBoardPainter oldDelegate) => false;
}
