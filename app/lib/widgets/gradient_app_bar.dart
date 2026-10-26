import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import 'language_toggle_button.dart';
import 'molokheya_logo.dart';
import 'shop_front.dart';

/// A diagonal-gradient, rounded-bottom app bar — used across the app
/// instead of a flat Material default. AppTheme's appBarTheme.backgroundColor
/// is transparent specifically so this gradient shows through; any screen
/// using a plain AppBar directly instead of this widget will look broken
/// (invisible background), so use this everywhere.
///
/// A title too long for the space is scaled down to fit, never truncated
/// — so callers can pass a real screen name without counting characters.
/// Every title is laid out on one line; a caller wanting the name in the
/// body instead can pass an empty widget (see MealDetailScreen, where the
/// dish name is the page heading).
///
/// Always appends a compact [LanguageToggleButton] and a settings icon
/// after any screen-specific actions — both are common enough to want
/// reachable from every screen. The settings icon opens the same Settings
/// screen from anywhere; it's no longer a bottom-nav tab (that slot is now
/// Molokheya+, see ScaffoldWithNavBar).
class GradientAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget title;
  final List<Widget>? actions;

  /// Squares off the bottom so the bar merges into whatever green sits
  /// directly beneath it (see [BrandHeaderBand]).
  ///
  /// The rounded bottom is right when cream content follows, but when the
  /// next thing down is the same gradient, the curve just exposes two
  /// cream wedges at the corners and the two greens read as separate
  /// slabs instead of one field.
  final bool flushBottom;

  /// Draws a flat primaryGreen instead of the diagonal gradient, for
  /// screens followed by a [BrandHeaderBand].
  ///
  /// The band's gradient starts at exactly primaryGreen along its whole
  /// top edge, so a flat bar of the same colour continues into it with no
  /// seam. An earlier attempt made the bar transparent and let the body
  /// paint behind it, which looked right at the top of the page but let
  /// content scroll underneath and collide with the title.
  final bool transparentBackground;

  /// Hangs a row of awning tabs from the bottom of the bar, like the shop
  /// front on Home and the sign-in screen. On by default for every plain
  /// bar. A screen that sits on a [BrandHeaderBand] turns it off here
  /// ([transparentBackground]) because [TexturedScaffold] hangs the awning
  /// from the band's bottom edge instead, where it belongs. The bar's bottom
  /// is square when the awning is on: tabs hang from a square edge.
  final bool awning;

  const GradientAppBar({
    super.key,
    required this.title,
    this.actions,
    this.flushBottom = false,
    this.transparentBackground = false,
    this.awning = true,
  });

  bool get _hasAwning => awning && !transparentBackground;

  static const double awningHeight = 24;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (_hasAwning ? awningHeight : 0));

  @override
  Widget build(BuildContext context) {
    final bar = _bar(context);
    if (!_hasAwning) return bar;
    // The inner AppBar pads itself by the status bar or notch, so its box
    // must be that much taller than the toolbar. With a bare kToolbarHeight
    // an iPhone's 47pt inset left about 9pt of toolbar: the logo was cut off
    // and the back button was out of sight (reported on an iPhone,
    // 2026-10-26). The Scaffold already reserves preferredSize plus this
    // inset, so nothing below moves.
    final topInset = MediaQuery.paddingOf(context).top;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: kToolbarHeight + topInset, child: bar),
        const AwningStripe(height: awningHeight),
      ],
    );
  }

  Widget _bar(BuildContext context) {
    return ClipRRect(
      borderRadius: (flushBottom || _hasAwning)
          ? BorderRadius.zero
          : const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        // One flat green on every screen. The bar used to fade diagonally to
        // near-black on screens without a [BrandHeaderBand], so Settings and
        // the lists read as a different colour from Home, whose bar is flat
        // green (reported on an iPhone, 2026-10-14). Flat green is the colour
        // the band beneath already starts from, so nothing has a seam.
        decoration: const BoxDecoration(color: AppTheme.primaryGreen),
        child: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsetsDirectional.only(end: 8),
                child: MolokheyaLogo(size: 28),
              ),
              // Scales a long title down rather than cutting it off.
              // Between the logo, the back arrow and the two standing
              // actions, the bar leaves roughly 195 logical pixels at 375
              // width, and "Meals within your budget" wants about 265 of
              // them — so it used to render as "Meals within your ...".
              // A title that already fits is untouched; only one that
              // would overflow shrinks, and only as far as it must.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: title,
                ),
              ),
            ],
          ),
          actions: [
            ...?actions,
            const LanguageToggleButton(),
            IconButton(
              icon: const Icon(Icons.settings_outlined, color: Colors.white),
              onPressed: () => context.push('/settings'),
            ),
          ],
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
    );
  }
}
