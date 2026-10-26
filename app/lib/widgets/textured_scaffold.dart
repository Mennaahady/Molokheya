import 'package:flutter/material.dart';

import 'shop_front.dart';

/// A plain Scaffold on the app's flat cream background — used by every
/// screen instead of building a Scaffold directly, so a future background
/// treatment only needs to change in one place.
class TexturedScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;

  /// Lets the body paint behind the app bar, so a screen whose content
  /// starts with its own gradient can run one unbroken field from the
  /// very top instead of butting two gradients together.
  final bool extendBodyBehindAppBar;

  /// A [BrandHeaderBand] pinned above [body], giving the screen the same
  /// green field Home has.
  ///
  /// Pass this instead of wiring the band into each screen's body: it sets
  /// [extendBodyBehindAppBar] for you, so the band's gradient runs up
  /// behind a transparent app bar and the two read as one surface. The
  /// caller still has to pass `GradientAppBar(transparentBackground: true,
  /// flushBottom: true)`, since the bar is built by the screen.
  final Widget? band;

  const TexturedScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
    this.extendBodyBehindAppBar = false,
    this.band,
  });

  @override
  Widget build(BuildContext context) {
    // Bottom inset only. targetSdk 36 draws edge to edge, so a screen with
    // no bottom nav (recipe, profile, settings, legal) had its last item
    // under the gesture bar; the recipe page's "add to plan" button was
    // the one a tester found (2026-09-23). Inside the tab shell the outer
    // Scaffold's NavigationBar has already consumed the inset, so this
    // adds nothing there. Top is left alone: the app bar handles it, and
    // screens that extend behind it want the full height.
    return Scaffold(
      appBar: appBar,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        top: false,
        child: band == null
            ? body
            : Column(
                children: [
                  band!,
                  // The shop-front awning hangs from the band, as on Home.
                  const AwningStripe(),
                  Expanded(child: body),
                ],
              ),
      ),
    );
  }
}
