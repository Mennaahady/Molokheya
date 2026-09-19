import 'package:flutter/material.dart';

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
    return Scaffold(
      appBar: appBar,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      floatingActionButton: floatingActionButton,
      body: band == null
          ? body
          : Column(
              children: [
                band!,
                Expanded(child: body),
              ],
            ),
    );
  }
}
