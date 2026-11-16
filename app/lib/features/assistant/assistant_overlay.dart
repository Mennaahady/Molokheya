import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/analytics/analytics.dart';
import '../../core/router/app_router.dart';
import '../../l10n/app_localizations.dart';
import 'assistant_geometry.dart';
import 'assistant_panel.dart';
import 'assistant_providers.dart';
import 'floating_assistant_button.dart';

const _prefsKeyX = 'assistant_button_fx';
const _prefsKeyY = 'assistant_button_fy';

/// Mounted once in MaterialApp.router's builder. It sits above the
/// Navigator, so it brings its own [Overlay] (text selection needs one) and
/// its own [Material]. Returns [child] untouched when the assistant is off.
class AssistantOverlay extends ConsumerWidget {
  const AssistantOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(assistantEnabledProvider)) return child;
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: Overlay(
            initialEntries: [OverlayEntry(builder: (_) => const _AssistantLayer())],
          ),
        ),
      ],
    );
  }
}

class _AssistantLayer extends ConsumerStatefulWidget {
  const _AssistantLayer();

  @override
  ConsumerState<_AssistantLayer> createState() => _AssistantLayerState();
}

class _AssistantLayerState extends ConsumerState<_AssistantLayer> {
  /// Where the person last left the button; null until they move it, so the
  /// default can follow the language.
  Offset? _stored;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final x = prefs.getDouble(_prefsKeyX);
      final y = prefs.getDouble(_prefsKeyY);
      if (x != null && y != null && mounted) {
        setState(() => _stored = Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0)));
      }
    } catch (_) {
      // A missing preference only means the default position.
    }
  }

  Future<void> _save(Offset fractions) async {
    setState(() => _stored = fractions);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefsKeyX, fractions.dx);
      await prefs.setDouble(_prefsKeyY, fractions.dy);
    } catch (_) {
      // Not persisting is harmless.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final media = MediaQuery.of(context);
    final safe = media.padding;
    final fractions =
        _stored ?? AssistantGeometry.defaultFractionsFor(Directionality.of(context));

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          if (_open)
            Positioned(
              left: 12,
              right: 12,
              bottom: math.max(12, media.viewInsets.bottom + 12),
              child: Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AssistantPanel(
                    onClose: () => setState(() => _open = false),
                    onSeePlus: () {
                      setState(() => _open = false);
                      appRouter.go('/subscription');
                    },
                  ),
                ),
              ),
            )
          else
            FloatingAssistantButton(
              screen: media.size,
              safe: safe,
              fractions: fractions,
              onFractionsChanged: _save,
              onTap: () {
                ref.read(analyticsProvider).log(AnalyticsEvents.assistantOpened);
                setState(() => _open = true);
              },
              label: l10n.assistantButtonLabel,
            ),
        ],
      ),
    );
  }
}
