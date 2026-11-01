import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/billing_client.dart';
import '../../data/services/firestore_service.dart';
import '../../l10n/app_localizations.dart';

/// Email ownership is verified before the server can credit a waitlist reward.
class EmailVerificationCard extends ConsumerStatefulWidget {
  const EmailVerificationCard({super.key, this.verified = false});
  final bool verified;
  @override
  ConsumerState<EmailVerificationCard> createState() =>
      _EmailVerificationCardState();
}

class _EmailVerificationCardState extends ConsumerState<EmailVerificationCard> {
  bool _busy = false;
  String? _message;

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context)!;
    final auth = ref.read(authServiceProvider);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await auth.sendEmailVerification(languageCode: l10n.localeName);
      if (mounted) setState(() => _message = l10n.emailVerificationSent);
    } catch (_) {
      if (mounted) setState(() => _message = l10n.emailVerificationFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() async {
    final l10n = AppLocalizations.of(context)!;
    final auth = ref.read(authServiceProvider);
    final billing = ref.read(billingClientProvider);
    final messenger = ScaffoldMessenger.of(context);
    final uid = auth.currentUser?.uid;
    final checkingReward = widget.verified;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final verified = await auth.reloadEmailVerification();
      if (!verified) {
        if (mounted) setState(() => _message = l10n.emailVerificationNotYet);
        return;
      }
      if (uid == null || auth.currentUser?.uid != uid) return;
      var message = checkingReward
          ? l10n.waitlistRewardUnavailable
          : l10n.emailVerificationVerified;
      try {
        final reward = await billing.call('waitlist');
        if (reward['result'] == 'success') {
          message =
              l10n.waitlistRewardGranted(FirestoreService.waitlistGrantDays);
        }
      } catch (_) {
        message = l10n.emailVerificationRewardPending;
      }
      // userChanges can remove this card during reload; the Settings messenger
      // survives, so a successful verification still receives feedback.
      if (messenger.mounted && auth.currentUser?.uid == uid) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (mounted) setState(() => _message = l10n.emailVerificationFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (widget.verified) {
      return Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
              onPressed: _busy ? null : _check,
              child: Text(l10n.waitlistRewardCheck)));
    }
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.emailVerificationTitle,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(l10n.emailVerificationBody),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(
                      onPressed: _busy ? null : _send,
                      child: Text(l10n.emailVerificationSend)),
                  TextButton(
                      onPressed: _busy ? null : _check,
                      child: Text(l10n.emailVerificationCheck)),
                ]),
                if (_message != null) ...[
                  const SizedBox(height: 8),
                  Text(_message!, semanticsLabel: _message)
                ],
              ],
            )));
  }
}
