import 'package:flutter/material.dart';

import '../../widgets/molokheya_logo.dart';
import 'assistant_geometry.dart';

/// The draggable logo. Must be a direct child of a [Stack] (it returns an
/// [AnimatedPositioned]). Taps open the assistant; a drag moves it and, on
/// release, it springs to the nearest side edge.
class FloatingAssistantButton extends StatefulWidget {
  const FloatingAssistantButton({
    super.key,
    required this.screen,
    required this.safe,
    required this.fractions,
    required this.onFractionsChanged,
    required this.onTap,
    required this.label,
  });

  final Size screen;
  final EdgeInsets safe;
  final Offset fractions;
  final ValueChanged<Offset> onFractionsChanged;
  final VoidCallback onTap;
  final String label;

  @override
  State<FloatingAssistantButton> createState() => _FloatingAssistantButtonState();
}

class _FloatingAssistantButtonState extends State<FloatingAssistantButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  Offset? _drag;
  bool _dragging = false;

  Offset get _resting => AssistantGeometry.fromFractions(
        fractions: widget.fractions,
        screen: widget.screen,
        safe: widget.safe,
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _idle.stop();
    } else if (!_idle.isAnimating) {
      _idle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails _) => setState(() {
        _dragging = true;
        _drag = _resting;
      });

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _drag = AssistantGeometry.clamp(
        position: (_drag ?? _resting) + details.delta,
        screen: widget.screen,
        safe: widget.safe,
      );
    });
  }

  void _onPanEnd(DragEndDetails _) {
    final snapped = AssistantGeometry.snapToEdge(
      position: _drag ?? _resting,
      screen: widget.screen,
      safe: widget.safe,
    );
    setState(() {
      _dragging = false;
      _drag = null;
    });
    widget.onFractionsChanged(
      AssistantGeometry.toFractions(position: snapped, screen: widget.screen, safe: widget.safe),
    );
  }

  @override
  Widget build(BuildContext context) {
    final position = _drag ?? _resting;
    return AnimatedPositioned(
      duration: _dragging ? Duration.zero : const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      left: position.dx,
      top: position.dy,
      width: AssistantGeometry.size,
      height: AssistantGeometry.size,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        child: Semantics(
          button: true,
          label: widget.label,
          excludeSemantics: true,
          child: AnimatedBuilder(
            animation: _idle,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_idle.value);
              return Transform.translate(
                offset: Offset(0, -4 * t),
                child: Transform.scale(scale: _dragging ? 1.12 : 1 + 0.03 * t, child: child),
              );
            },
            // A circle, like the logo in the app bar: rounded: true would draw
            // the launcher-icon squircle. The shadow is added here because the
            // circular variant carries none.
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const MolokheyaLogo(size: AssistantGeometry.size),
            ),
          ),
        ),
      ),
    );
  }
}
