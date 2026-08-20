import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The app's one consistent page-to-page motion — a quick fade combined
/// with a small upward slide, replacing go_router's default platform
/// transition everywhere. Applied uniformly via every route's pageBuilder
/// (see app_router.dart) rather than per-screen, so navigation feels the
/// same no matter which screen you're leaving or arriving at.
CustomTransitionPage<void> fadeSlidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position:
              Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)
                  .animate(curved),
          child: child,
        ),
      );
    },
  );
}
