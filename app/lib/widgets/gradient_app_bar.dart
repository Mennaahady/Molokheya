import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import 'language_toggle_button.dart';
import 'lantern_garland.dart';
import 'molokheya_logo.dart';

/// A diagonal-gradient, rounded-bottom app bar with a hanging-lantern
/// garland along the bottom — used across the app instead of a flat
/// Material default. AppTheme's appBarTheme.backgroundColor is transparent
/// specifically so this gradient shows through; any screen using a plain
/// AppBar directly instead of this widget will look broken (invisible
/// background), so use this everywhere.
///
/// Always appends a compact [LanguageToggleButton] and a settings icon
/// after any screen-specific actions — both are common enough to want
/// reachable from every screen. The settings icon opens the same Settings
/// screen from anywhere; it's no longer a bottom-nav tab (that slot is now
/// Molokheya+, see ScaffoldWithNavBar).
class GradientAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget title;
  final List<Widget>? actions;

  static const double _garlandHeight = 26;

  const GradientAppBar({super.key, required this.title, this.actions});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + _garlandHeight);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        decoration: const BoxDecoration(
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
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(_garlandHeight),
            child: LanternGarland(height: _garlandHeight),
          ),
        ),
      ),
    );
  }
}
