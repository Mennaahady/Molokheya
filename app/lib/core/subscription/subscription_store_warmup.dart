import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'subscription_service.dart';

/// Starts the short-lived store lookup after the signed-in UI has rendered.
/// Server account preparation remains on the paywall, avoiding database writes
/// for people who never open subscription options.
class SubscriptionStoreWarmup extends ConsumerStatefulWidget {
  final Widget child;
  const SubscriptionStoreWarmup({super.key, required this.child});

  @override
  ConsumerState<SubscriptionStoreWarmup> createState() =>
      _SubscriptionStoreWarmupState();
}

class _SubscriptionStoreWarmupState
    extends ConsumerState<SubscriptionStoreWarmup> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetch());
  }

  void _prefetch() {
    if (!mounted) return;
    ref
        .read(subscriptionProductsProvider.future)
        .then<void>((_) {}, onError: (Object error, StackTrace stack) {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.invalidate(subscriptionProductsProvider);
      _prefetch();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
