import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../subscription/subscription_service.dart';
import '../theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/molokheya_logo.dart';

// Ingredient search ('/search', tabFind) is temporarily disabled — the
// route is removed from app_router.dart too. Re-add '/search' here (in its
// original position, before '/subscription') and restore the
// NavigationDestination below to bring it back.
const List<String> _basePaths = ['/home', '/planner', '/shopping-list', '/subscription'];
const String _nutritionPath = '/nutrition';

/// The Nutrition/Profile tab only appears in the bar once a user is
/// actually subscribed — for a free account there's nothing there but a
/// paywall, so it's not worth a permanent slot in primary navigation.
/// The last tab (Molokheya+) is always present for every user, free or
/// premium — it's the comparison/upgrade page, so it's the whole point of
/// putting it in front of free users. General app settings moved out of
/// the bottom nav entirely; reach them via the gear icon in the header
/// (see [GradientAppBar]) instead.
class ScaffoldWithNavBar extends ConsumerWidget {
  final Widget child;

  const ScaffoldWithNavBar({super.key, required this.child});

  int _indexForLocation(String location, List<String> tabPaths) {
    final index = tabPaths.indexWhere((path) => location.startsWith(path));
    return index == -1 ? 0 : index;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final l10n = AppLocalizations.of(context)!;
    final isPremium = ref.watch(isPremiumProvider);

    final tabPaths = [
      ..._basePaths.sublist(0, 3),
      if (isPremium) _nutritionPath,
      _basePaths[3],
    ];
    final currentIndex = _indexForLocation(location, tabPaths);

    return Scaffold(
      body: child,
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (index) => context.go(tabPaths[index]),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.restaurant_menu), label: l10n.tabHome),
            NavigationDestination(
                icon: const Icon(Icons.calendar_view_week), label: l10n.tabPlanner),
            NavigationDestination(
                icon: const Icon(Icons.shopping_cart_outlined), label: l10n.tabShoppingList),
            if (isPremium)
              NavigationDestination(
                // A small gold marker calling out this is the subscriber-only
                // tab — no longer needed to distinguish "locked" from
                // "unlocked" (it only appears once unlocked), but kept as a
                // small visual reward for being a subscriber.
                icon: const Badge(
                  backgroundColor: AppTheme.accentGold,
                  smallSize: 8,
                  child: Icon(Icons.eco_outlined),
                ),
                label: l10n.tabNutrition,
              ),
            NavigationDestination(icon: const _MolokheyaPlusIcon(), label: l10n.tabMolokheyaPlus),
          ],
        ),
      ),
    );
  }
}

/// The Molokheya+ tab's icon — the app's own logo mark with a small gold
/// "+" badge, echoing [PremiumBadge]'s "logo + plus" branding instead of a
/// generic stock icon.
class _MolokheyaPlusIcon extends StatelessWidget {
  const _MolokheyaPlusIcon();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const MolokheyaLogo(size: 22),
        Positioned(
          right: -4,
          bottom: -4,
          child: Container(
            width: 13,
            height: 13,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppTheme.accentGold, shape: BoxShape.circle),
            child: const Icon(Icons.add, size: 10, color: AppTheme.darkColor),
          ),
        ),
      ],
    );
  }
}
