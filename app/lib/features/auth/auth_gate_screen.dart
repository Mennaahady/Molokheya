import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../data/services/auth_service.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/molokheya_logo.dart';

class AuthGateScreen extends ConsumerStatefulWidget {
  const AuthGateScreen({super.key});

  @override
  ConsumerState<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends ConsumerState<AuthGateScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSignUp = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<void> _submitEmailForm() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_emailPattern.hasMatch(_emailController.text.trim())) {
      setState(() => _errorMessage = l10n.authInvalidEmail);
      return;
    }
    if (_isSignUp && _passwordController.text.length < 6) {
      setState(() => _errorMessage = l10n.authPasswordTooShort);
      return;
    }
    if (_isSignUp && _passwordController.text != _confirmPasswordController.text) {
      setState(() => _errorMessage = l10n.authPasswordMismatch);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final authService = ref.read(authServiceProvider);
      if (_isSignUp) {
        await authService.signUpWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        await authService.signInWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
      // On success, currentUserProvider emits the new user and app.dart
      // swaps to the main shell automatically — nothing else to do here.
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = l10n.authGenericError(_messageFor(e)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitGoogle() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = l10n.authGenericError(_messageFor(e)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitApple() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authServiceProvider).signInWithApple();
    } on SignInWithAppleAuthorizationException catch (e) {
      // Cancelling the sheet is not an error worth showing.
      if (e.code == AuthorizationErrorCode.canceled) return;
      if (!mounted) return;
      setState(() => _errorMessage = l10n.authGenericError(_messageFor(e)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = l10n.authGenericError(_messageFor(e)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _messageFor(Object error) {
    final text = error.toString();
    // FirebaseAuthException.toString() already includes a readable message;
    // strip the "[firebase_auth/code]" prefix if present for a cleaner display.
    final match = RegExp(r'\]\s*(.+)$').firstMatch(text);
    return match?.group(1) ?? text;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppTheme.brandGradient,
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: MolokheyaTexture()),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    const MolokheyaLogo(size: 88),
                    const SizedBox(height: 24),
                    Card(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _isSignUp ? l10n.authSignUpTitle : l10n.authSignInTitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 20),
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: l10n.authEmailLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordController,
                              obscureText: true,
                              decoration: InputDecoration(
                                labelText: l10n.authPasswordLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            if (_isSignUp) ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: _confirmPasswordController,
                                obscureText: true,
                                decoration: InputDecoration(
                                  labelText: l10n.authConfirmPasswordLabel,
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                            ],
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _errorMessage!,
                                style: TextStyle(color: Theme.of(context).colorScheme.error),
                              ),
                            ],
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _isSubmitting ? null : _submitEmailForm,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Text(_isSignUp ? l10n.authSignUpButton : l10n.authSignInButton),
                              ),
                            ),
                            TextButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => setState(() {
                                        _isSignUp = !_isSignUp;
                                        _errorMessage = null;
                                      }),
                              child: Text(
                                _isSignUp ? l10n.authHaveAccountPrompt : l10n.authNoAccountPrompt,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(l10n.authOrDivider),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: _isSubmitting ? null : _submitGoogle,
                              icon: const Icon(Icons.login),
                              label: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text(l10n.authContinueWithGoogle),
                              ),
                            ),
                            // Apple platforms only: the flow cannot complete
                            // anywhere else, so offering it would be a dead
                            // button. Styled identically to the Google one so
                            // the two read as equal options, which is also
                            // what guideline 4.8 expects.
                            if (AuthService.supportsAppleSignIn) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _isSubmitting ? null : _submitApple,
                                icon: const Icon(Icons.apple),
                                label: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: Text(l10n.authContinueWithApple),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
