import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/repositories/promo_code_repository.dart';
import '../../l10n/app_localizations.dart';

/// "Invite a friend, you both get 30 free days": the person's own code, how
/// many friends have used it, and Share and Copy buttons. The friend types the
/// code in the existing code box on the Molokheya+ screen.
///
/// The code is fetched when this card is built, never at start-up, and only for
/// signed-in accounts (the screen does not show it to a guest).
class InviteFriendsCard extends ConsumerWidget {
  const InviteFriendsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final info = ref.watch(referralInfoProvider);
    final theme = Theme.of(context);

    // The invite is a bonus. While the code loads, or if it cannot be loaded (offline, server
    // down), the card is simply not there: no spinner and no second error on the payment screen.
    final data = info.valueOrNull;
    if (data == null) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.inviteTitle(data.days),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              l10n.inviteBody(data.days, data.max),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Text(l10n.inviteYourCode, style: theme.textTheme.labelMedium),
            const SizedBox(height: 4),
            // The code is Latin letters and digits, so it stays left to right
            // inside an Arabic layout.
            Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                data.code,
                style: theme.textTheme.headlineSmall?.copyWith(
                  letterSpacing: 3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.inviteCount(data.count, data.max),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.share_outlined),
                  label: Text(l10n.inviteShareCta),
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(
                      text: l10n.inviteShareMessage(data.code, data.days),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(l10n.inviteCopyCta),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: data.code));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.inviteCopied)),
                      );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
