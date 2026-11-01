import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

extension PushOnce on BuildContext {
  /// Whether the screen this context belongs to is at [location].
  ///
  /// Reads the route state of the screen itself, not the router's overall
  /// configuration: after a `push` the configuration still describes the
  /// page underneath, so it cannot tell that Settings is already on top.
  /// False when there is no router above (a widget under test) or this
  /// context sits outside any route.
  bool isAt(String location) {
    if (GoRouter.maybeOf(this) == null) return false;
    try {
      return GoRouterState.of(this).uri.toString() == location;
    } catch (_) {
      return false;
    }
  }

  /// Like `push`, but does nothing when [location] is already the screen the
  /// person is on.
  ///
  /// `push` always stacks. The gear in the header is on the Settings screen
  /// too, so tapping it there opened Settings on top of Settings, and the back
  /// arrow then had to be pressed once per tap to get out.
  Future<T?> pushOnce<T extends Object?>(String location) {
    if (isAt(location)) return Future<T?>.value();
    return GoRouter.of(this).push<T>(location);
  }
}
