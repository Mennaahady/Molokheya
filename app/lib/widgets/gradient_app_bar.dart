import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/router/push_once.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import 'language_toggle_button.dart';
import 'molokheya_logo.dart';
import 'shop_front.dart';

/// The header of every screen, built the way the landing page's top is built:
/// the shop awning across the very top edge, then a cream row under it with
/// the round logo badge, the screen's name and ink-outlined buttons, and a
/// heavy ink rule along its bottom. One widget, so free and Plus screens
/// share it.
///
/// The name predates the redesign: the bar was a green gradient. It is kept
/// so the 18 screens that use it need no change, and [flushBottom],
/// [transparentBackground] and [awning] are accepted and ignored for the
/// same reason.
///
/// A title too long for the space is scaled down to fit, never truncated, so
/// callers can pass a real screen name without counting characters. Every
/// title is laid out on one line; a caller wanting the name in the body
/// instead can pass an empty widget (see MealDetailScreen, where the dish name
/// is the page heading).
///
/// Always appends a compact [LanguageToggleButton] and a settings button after
/// any screen-specific actions: both are common enough to want reachable from
/// every screen. A back button leads the row whenever there is a screen to go
/// back to.
class GradientAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget title;
  final List<Widget>? actions;

  /// Accepted for source compatibility; the bar no longer has a rounded
  /// bottom, a gradient or a band beneath it to merge with.
  final bool flushBottom;
  final bool transparentBackground;
  final bool awning;

  const GradientAppBar({
    super.key,
    required this.title,
    this.actions,
    this.flushBottom = false,
    this.transparentBackground = false,
    this.awning = true,
  });

  static const double awningHeight = 22;
  static const double rowHeight = 60;

  /// Awning plus the cream row. The Scaffold adds the status-bar inset on top
  /// of this, and the bar spends that inset on the green strip the awning hangs
  /// from, so the tabs always start right under the status bar.
  @override
  Size get preferredSize => const Size.fromHeight(awningHeight + rowHeight);

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    final canGoBack = Navigator.of(context).canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White status-bar icons over the green strip.
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
        color: AppTheme.surfaceLight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(height: inset, color: AppTheme.primaryGreen),
            const AwningStripe(height: awningHeight),
            SizedBox(
              height: rowHeight,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: AppTheme.darkColor, width: 3)),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 10, end: 6),
                  child: IconTheme(
                    data: const IconThemeData(
                        color: AppTheme.darkColor, size: 20),
                    child: IconButtonTheme(
                      data: IconButtonThemeData(style: _chromeButtonStyle),
                      child: Row(
                        children: [
                          if (canGoBack) ...[
                            IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .backButtonTooltip,
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () => Navigator.of(context).maybePop(),
                            ),
                            const SizedBox(width: 8),
                          ],
                          const Padding(
                            padding: EdgeInsetsDirectional.only(end: 8),
                            child: MolokheyaLogo(size: 32),
                          ),
                          // Scales a long title down rather than cutting it
                          // off. A title that already fits is untouched.
                          Expanded(
                            // Align loosens the constraint, so the FittedBox
                            // wraps a title that fits and scales one that does
                            // not, instead of always filling the gap.
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: DefaultTextStyle.merge(
                                  style: const TextStyle(
                                    fontFamily: 'IBM Plex Sans Arabic',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.darkColor,
                                  ),
                                  child: title,
                                ),
                              ),
                            ),
                          ),
                          for (final action in actions ?? const <Widget>[]) ...[
                            const SizedBox(width: 4),
                            action,
                          ],
                          const SizedBox(width: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 120),
                            child: const LanguageToggleButton(),
                          ),
                          // Not offered on Settings itself: a gear that opens the
                          // screen you are already on only stacks another copy.
                          if (!context.isAt('/settings')) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip:
                                  AppLocalizations.of(context)?.settingsTitle,
                              icon: const Icon(Icons.settings_outlined),
                              onPressed: () => context.pushOnce('/settings'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The ink-outlined round button the landing page's nav uses for its pills.
  static final ButtonStyle _chromeButtonStyle = IconButton.styleFrom(
    foregroundColor: AppTheme.darkColor,
    backgroundColor: Colors.white,
    minimumSize: const Size(36, 36),
    maximumSize: const Size(36, 36),
    padding: EdgeInsets.zero,
    side: const BorderSide(color: AppTheme.darkColor, width: 2),
    shape: const CircleBorder(),
  );
}
