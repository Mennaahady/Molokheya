import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/services/auth_service.dart';
import '../../l10n/app_localizations.dart';
import 'auth_gate_screen.dart';

/// Opens the account form in "link" mode over the app: the guest's own uid is
/// kept, so the plan they built is still theirs when they sign up. Pushed with
/// [Navigator] like the terms pages, because the gate is not a router route.
Future<void> openCreateAccount(BuildContext context) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const AuthGateScreen(linkMode: true)),
    );

/// A card that tells a guest what a real account unlocks, with the button to
/// make one. Renders nothing for a signed-in account, so a screen can drop it
/// in without checking.
class GuestAccountCard extends ConsumerWidget {
  /// Replaces the default body line (which lists everything an account adds)
  /// with the one reason that matters on this screen.
  final String? reason;

  const GuestAccountCard({super.key, this.reason});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isGuestProvider)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppTheme.darkColor, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.guestCardTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(reason ?? l10n.guestCardBody),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => openCreateAccount(context),
              child: Text(l10n.guestCreateAccountCta),
            ),
          ],
        ),
      ),
    );
  }
}
