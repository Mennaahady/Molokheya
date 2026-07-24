import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/phone_verification_repository.dart';
import '../../data/services/auth_service.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/molokheya_logo.dart';

const String _countryCode = '+20';

/// The required sign-up phone-OTP step, shown by app.dart for any signed-in
/// account (email/password or Google) that hasn't completed it yet — this
/// links a phone credential to the existing account (see
/// [AuthService.linkPhoneCredential]) rather than creating a new one.
/// Once [PhoneVerificationRepository.markVerified] writes its marker doc,
/// [phoneVerifiedProvider]'s stream flips and app.dart moves on to the main
/// app on its own — no manual navigation from here.
class PhoneVerificationScreen extends ConsumerStatefulWidget {
  const PhoneVerificationScreen({super.key});

  @override
  ConsumerState<PhoneVerificationScreen> createState() => _PhoneVerificationScreenState();
}

class _PhoneVerificationScreenState extends ConsumerState<PhoneVerificationScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();

  bool _codeSent = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _verificationId;

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  /// Egyptian mobile numbers are 10 digits (e.g. 01012345678 with the
  /// leading 0 dropped for E.164) — returns null if what's typed doesn't
  /// match that shape.
  String? _normalizedPhone() {
    var digits = _phoneController.text.trim();
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length != 10) return null;
    return '$_countryCode$digits';
  }

  String _messageFor(Object error) {
    final text = error.toString();
    final match = RegExp(r'\]\s*(.+)$').firstMatch(text);
    return match?.group(1) ?? text;
  }

  Future<void> _sendCode() async {
    final l10n = AppLocalizations.of(context)!;
    final phone = _normalizedPhone();
    if (phone == null) {
      setState(() => _errorMessage = l10n.authPhoneInvalidError);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authServiceProvider).verifyPhoneNumber(
            phoneNumber: phone,
            verificationCompleted: _linkAndMarkVerified,
            verificationFailed: (error) {
              if (!mounted) return;
              setState(() {
                _errorMessage = l10n.authGenericError(_messageFor(error));
                _isSubmitting = false;
              });
            },
            codeSent: (verificationId) {
              if (!mounted) return;
              setState(() {
                _verificationId = verificationId;
                _codeSent = true;
                _isSubmitting = false;
              });
            },
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = l10n.authGenericError(_messageFor(e));
        _isSubmitting = false;
      });
    }
  }

  Future<void> _confirmCode() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _codeController.text.trim();
    if (code.length != 6 || _verificationId == null) {
      setState(() => _errorMessage = l10n.authOtpInvalidError);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final credential = PhoneAuthProvider.credential(verificationId: _verificationId!, smsCode: code);
    try {
      await _linkAndMarkVerified(credential);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = l10n.authGenericError(_messageFor(e));
        _isSubmitting = false;
      });
    }
  }

  Future<void> _linkAndMarkVerified(PhoneAuthCredential credential) async {
    final phone = _normalizedPhone();
    await ref.read(authServiceProvider).linkPhoneCredential(credential);
    final uid = ref.read(currentUidProvider);
    await ref.read(phoneVerificationRepositoryProvider).markVerified(uid, phoneNumber: phone ?? '');
    // On success, phoneVerifiedProvider's stream flips and app.dart swaps
    // away from this screen on its own — nothing else to do here.
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primaryGreen, AppTheme.darkColor],
          ),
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
                              _codeSent ? l10n.authOtpTitle : l10n.authPhoneVerificationTitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _codeSent
                                  ? l10n.authOtpBody(_normalizedPhone() ?? '')
                                  : l10n.authPhoneVerificationBody,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 20),
                            if (!_codeSent)
                              TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                decoration: InputDecoration(
                                  labelText: l10n.authPhoneNumberLabel,
                                  hintText: l10n.authPhoneNumberHint,
                                  prefixText: '$_countryCode ',
                                  border: const OutlineInputBorder(),
                                ),
                              )
                            else
                              TextField(
                                controller: _codeController,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                maxLength: 6,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                decoration: InputDecoration(
                                  labelText: l10n.authOtpCodeLabel,
                                  border: const OutlineInputBorder(),
                                  counterText: '',
                                ),
                              ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Theme.of(context).colorScheme.error),
                              ),
                            ],
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _isSubmitting ? null : (_codeSent ? _confirmCode : _sendCode),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Text(_codeSent ? l10n.authVerifyCodeButton : l10n.authSendCodeButton),
                              ),
                            ),
                            if (_codeSent) ...[
                              TextButton(
                                onPressed: _isSubmitting ? null : _sendCode,
                                child: Text(l10n.authResendCodeButton),
                              ),
                              TextButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : () => setState(() {
                                          _codeSent = false;
                                          _errorMessage = null;
                                          _codeController.clear();
                                        }),
                                child: Text(l10n.authChangeNumberButton),
                              ),
                            ],
                            const SizedBox(height: 4),
                            TextButton(
                              onPressed: _isSubmitting ? null : () => ref.read(authServiceProvider).signOut(),
                              child: Text(l10n.authNotYouSignOut),
                            ),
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
