import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/auth_service.dart';
import '../../l10n/app_localizations.dart';

class ForgotPasswordDialog extends ConsumerStatefulWidget {
  final String initialEmail;
  const ForgotPasswordDialog({super.key, required this.initialEmail});

  @override
  ConsumerState<ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<ForgotPasswordDialog> {
  late final TextEditingController _email;
  final _form = GlobalKey<FormState>();
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !(_form.currentState?.validate() ?? false)) return;
    final l10n = AppLocalizations.of(context)!;
    final language = Localizations.localeOf(context).languageCode;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(authServiceProvider)
          .sendPasswordReset(email: _email.text, languageCode: language);
      if (mounted) setState(() => _sent = true);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _error = switch (error.code) {
            'invalid-email' => l10n.authInvalidEmail,
            'too-many-requests' => l10n.authResetRateLimited,
            'network-request-failed' => l10n.authResetNetworkError,
            _ => l10n.authResetFailed,
          });
    } catch (_) {
      if (mounted) setState(() => _error = l10n.authResetFailed);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !_sending,
      child: AlertDialog(
        scrollable: true,
        title: Text(_sent ? l10n.authResetSentTitle : l10n.authForgotPassword),
        content: _sent
            ? Semantics(
                liveRegion: true, child: Text(l10n.authResetSentMessage))
            : Form(
                key: _form,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(l10n.authResetInstructions),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    enabled: !_sending,
                    autofocus: true,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.send,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(labelText: l10n.authEmailLabel),
                    validator: (value) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch((value ?? '').trim())
                        ? null
                        : l10n.authInvalidEmail,
                    onFieldSubmitted: (_) => _send(),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                          liveRegion: true,
                          child: Text(_error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error))),
                    ),
                ])),
        actions: [
          if (!_sent)
            TextButton(
                onPressed: _sending ? null : () => Navigator.of(context).pop(),
                child: Text(l10n.authResetCancel)),
          FilledButton(
            onPressed: _sending
                ? null
                : _sent
                    ? () => Navigator.of(context).pop()
                    : _send,
            child: _sending
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, semanticsLabel: l10n.authResetSending))
                : Text(_sent ? l10n.authResetDone : l10n.authResetSend),
          ),
        ],
      ),
    );
  }
}
