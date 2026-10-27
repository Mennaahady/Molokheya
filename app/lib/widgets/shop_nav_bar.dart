import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// The bottom bar of the tab screens: the counter of the shop the awning hangs
/// over. Cream like the header, a heavy ink rule along its top edge, and the
/// chosen tab as an ink-outlined gold pill. The look itself lives in
/// [AppTheme]'s navigation bar theme; this widget adds the rule.
class ShopNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> destinations;

  const ShopNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // Painted over the bar: the bar's own background would otherwise cover
      // a rule drawn behind it.
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.darkColor, width: 3)),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        destinations: destinations,
      ),
    );
  }
}
