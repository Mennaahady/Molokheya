import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import 'language_toggle_button.dart';
import 'molokheya_logo.dart';

/// A diagonal-gradient, rounded-bottom app bar — used across the app
/// instead of a flat Material default. AppTheme's appBarTheme.backgroundColor
/// is transparent specifically so this gradient shows through; any screen
/// using a plain AppBar directly instead of this widget will look broken
/// (invisible background), so use this everywhere.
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

  const GradientAppBar({
    super.key,
    required this.title,
    this.actions,
    this.flushBottom = false,
    this.transparentBackground = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: flushBottom
          ? BorderRadius.zero
          : const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        decoration: transparentBackground
            ? const BoxDecoration(color: AppTheme.primaryGreen)
            : const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppTheme.primaryGreen, AppTheme.darkColor],
                ),
              ),
        child: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsetsDirectional.only(end: 8),
                child: MolokheyaLogo(size: 28),
              ),
              Flexible(child: title),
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
