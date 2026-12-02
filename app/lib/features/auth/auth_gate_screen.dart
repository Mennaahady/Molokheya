import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInput;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/theme/app_theme.dart';

import '../../data/repositories/meal_repository.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/firestore_service.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/molokheya_logo.dart';
import '../../widgets/shop_front.dart';
import 'forgot_password_dialog.dart';
import 'auth_error_message.dart';
import '../legal/privacy_policy_screen.dart';
import '../legal/terms_of_service_screen.dart';

class AuthGateScreen extends ConsumerStatefulWidget {
  /// True when a guest is making a real account from inside the app: the form
  /// is sign-up only, the account is linked to the guest's uid so their plan
  /// is kept, and the screen closes itself when it is done.
  final bool linkMode;

  const AuthGateScreen({super.key, this.linkMode = false});

  @override
  ConsumerState<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends ConsumerState<AuthGateScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late bool _isSignUp = widget.linkMode;
  bool _isSubmitting = false;
  bool _acceptedTerms = false;
  bool _marketingOptIn = false;
  String? _errorMessage;

  // Services are read from the app's container, not through `ref`. A
  // successful sign-in makes app.dart swap this screen out, so by the time an
  // `await signIn...` returns the widget is often already disposed and
  // `ref.read` throws. Every write that runs after the await (consent, the
  // waitlist reward, the sign-up event) was silently lost that way in builds
  // up to 1.0.1. The container outlives the screen, and reading from it on
  // demand means nothing is built just by showing the form.
  late final ProviderContainer _providers;
  AuthService get _auth => _providers.read(authServiceProvider);
  FirestoreService get _firestore => _providers.read(firestoreServiceProvider);
  Analytics get _analytics => _providers.read(analyticsProvider);

  @override
  void initState() {
    super.initState();
    _providers = ProviderScope.containerOf(context, listen: false);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _hasLetter = RegExp(r'[A-Za-z]');
  static final _hasDigit = RegExp(r'\d');

  /// Minimum password length on sign-up. Firebase enforces 6 and nothing
  /// else, which is below what an account holding someone's plan, budget
  /// and health targets should sit behind.
  static const int _minPasswordLength = 8;

  /// Writes the sign-up agreement once the account exists.
  ///
  /// Deliberately swallowed on failure. By this point the account has been
  /// created and the user is about to land in the app; blocking them on a
  /// record of consent they just gave would be the wrong trade. Worst case
  /// the document is missing and the next release can backfill it.
  /// [isNewAccount] and [termsAccepted] are deliberately separate.
  ///
  /// The screen's own sign-up/sign-in toggle used to stand in for both, and
  /// it is wrong for both on the Google and Apple buttons, which sit on
  /// either tab and will happily create an account while the toggle reads
  /// "sign in". A waitlister doing exactly that got no reward: the promise
  /// is attached to their address, not to which tab they happened to be on,
  /// so the grant now follows the account being new.
  ///
  /// Consent stays tied to a real tick. Recording an agreement nobody was
  /// shown would be worse than having no record of it.
  Future<void> _recordConsent({
    required bool isNewAccount,
    required bool termsAccepted,
  }) async {
    if (!isNewAccount) return;
    try {
      final auth = _auth;
      final uid = auth.currentUid;
      final firestore = _firestore;
      if (termsAccepted) {
        await firestore.recordSignUpConsent(uid: uid, marketingOptIn: _marketingOptIn);
      }

      // Anyone who joined the waitlist was promised a reward, and asking
      // them to find and type a code is a step that loses people. Their
      // address is already known here, so it is simply granted.
      final granted = await firestore.grantWaitlistRewardIfOwed(
        uid: uid,
        email: auth.currentUser?.email,
      );
      if (granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!
                .waitlistRewardGranted(FirestoreService.waitlistGrantDays)),
          ),
        );
      }
    } catch (_) {
      // Non-fatal, see above.
    }
  }

  /// Marketing consent, deliberately a separate unticked box.
  ///
  /// Bundling it into the terms tick would make it worthless: consent to
  /// be emailed has to be freely given and separable from the agreement
  /// needed to use the service at all, both under GDPR and under Egypt's
  /// PDPL (Law 151 of 2020). Nothing sends mail today, so this only
  /// records permission for when something does.
  Widget _marketingCheckbox(BuildContext context, AppLocalizations l10n) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _marketingOptIn,
          onChanged: _isSubmitting
              ? null
              : (v) => setState(() => _marketingOptIn = v ?? false),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              l10n.authMarketingOptIn,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ],
    );
  }

  /// Under the guest button: no checkbox (a guest gives nothing but a plan on
  /// this phone), but the same two documents, one tap away.
  Widget _guestNotice(BuildContext context, AppLocalizations l10n) {
    final linkStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppTheme.greenText,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
        );
    final bodyStyle = Theme.of(context).textTheme.bodySmall;
    // Real buttons, not tappable text: the links have to be a 48 point target
    // on a small phone, which the consent row's own links get from the row.
    Widget link(String label, Widget screen) => TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            textStyle: linkStyle,
          ),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => screen)),
          child: Text(label, style: linkStyle),
        );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 2,
      children: [
        Text(l10n.authGuestNoticeLead, style: bodyStyle),
        link(l10n.authTermsLink, const TermsOfServiceScreen()),
        Text(l10n.authAcceptTermsAnd, style: bodyStyle),
        link(l10n.authPrivacyLink, const PrivacyPolicyScreen()),
      ],
    );
  }

  /// The consent row. The links open the same screens the Profile tab
  /// does, pushed with [Navigator] rather than the router: this screen is
  /// rendered by app.dart above the GoRouter, so `context.push` has no
  /// route to push onto here.
  Widget _termsCheckbox(BuildContext context, AppLocalizations l10n) {
    final linkStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppTheme.greenText,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
        );
    final bodyStyle = Theme.of(context).textTheme.bodySmall;

    Widget link(String label, Widget screen) => InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => screen),
          ),
          child: Text(label, style: linkStyle),
        );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _acceptedTerms,
          onChanged: _isSubmitting
              ? null
              : (v) => setState(() {
                    _acceptedTerms = v ?? false;
                    if (_acceptedTerms) _errorMessage = null;
                  }),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              runSpacing: 2,
              children: [
                Text(l10n.authAcceptTermsLead, style: bodyStyle),
                link(l10n.authTermsLink, const TermsOfServiceScreen()),
                Text(l10n.authAcceptTermsAnd, style: bodyStyle),
                link(l10n.authPrivacyLink, const PrivacyPolicyScreen()),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _log(String name, [Map<String, Object> parameters = const {}]) =>
      _analytics.log(name, parameters);

  /// After any successful sign-in, sign-up or link: the event, and in link
  /// mode the way back out of this screen (app.dart swaps screens by itself
  /// for a plain sign-in, but a pushed link screen has to close).
  void _finishAuth({required String method, required bool isNewAccount}) {
    if (widget.linkMode) {
      _log(AnalyticsEvents.accountLinked, {'method': method});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.authLinkSuccess)));
        Navigator.of(context).maybePop();
      }
    } else if (isNewAccount) {
      _log(AnalyticsEvents.signUpDone, {'method': method});
    } else {
      _log(AnalyticsEvents.signInDone, {'method': method});
    }
  }

  Future<void> _continueAsGuest() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await _auth.signInAsGuest();
      _log(AnalyticsEvents.guestStarted);
      // currentUserProvider emits the guest and app.dart opens the app.
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = l10n.authGenericError(_messageFor(e)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// The keyboard's Done / Enter key. Same as the button, and like the button
  /// it does nothing while a request is already in flight.
  void _submitIfIdle() {
    if (!_isSubmitting) _submitEmailForm();
  }

  Future<void> _submitEmailForm() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = AppLocalizations.of(context)!;
    final password = _passwordController.text;
    if (!_emailPattern.hasMatch(_emailController.text.trim())) {
      setState(() => _errorMessage = l10n.authInvalidEmail);
      return;
    }
    if (_isSignUp && password.length < _minPasswordLength) {
      setState(() => _errorMessage = l10n.authPasswordTooShort);
      return;
    }
    if (_isSignUp && !(_hasLetter.hasMatch(password) && _hasDigit.hasMatch(password))) {
      setState(() => _errorMessage = l10n.authPasswordNeedsLetterAndNumber);
      return;
    }
    if (_isSignUp && password != _confirmPasswordController.text) {
      setState(() => _errorMessage = l10n.authPasswordMismatch);
      return;
    }
    if (_isSignUp && !_acceptedTerms) {
      setState(() => _errorMessage = l10n.authMustAcceptTerms);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final authService = _auth;
      if (widget.linkMode) {
        await authService.linkWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } else if (_isSignUp) {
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
      // Tells the phone this was a real sign-in, so it offers to save the
      // email and password and fills them in next time.
      TextInput.finishAutofillContext();
      await _recordConsent(isNewAccount: _isSignUp, termsAccepted: _isSignUp);
      _finishAuth(method: 'email', isNewAccount: _isSignUp);
      // On success, currentUserProvider emits the new user and app.dart
      // swaps to the main shell automatically — nothing else to do here.
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = l10n.authGenericError(_messageFor(e)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Sign-up has to be gated on the checkbox however the account is made,
  /// so the social buttons run the same guard as the email form. Signing
  /// *in* is left alone: that account agreed on the way through already.
  bool _blockedByTerms() {
    if (!_isSignUp || _acceptedTerms) return false;
    setState(() => _errorMessage = AppLocalizations.of(context)!.authMustAcceptTerms);
    return true;
  }

  Future<void> _submitGoogle() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = AppLocalizations.of(context)!;
    if (_blockedByTerms()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final auth = _auth;
      final isNewAccount =
          widget.linkMode ? await auth.linkWithGoogle() : await auth.signInWithGoogle();
      await _recordConsent(isNewAccount: isNewAccount, termsAccepted: _isSignUp);
      _finishAuth(method: 'google', isNewAccount: isNewAccount);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = l10n.authGenericError(_messageFor(e)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitApple() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = AppLocalizations.of(context)!;
    if (_blockedByTerms()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final auth = _auth;
      final isNewAccount =
          widget.linkMode ? await auth.linkWithApple() : await auth.signInWithApple();
      await _recordConsent(isNewAccount: isNewAccount, termsAccepted: _isSignUp);
      _finishAuth(method: 'apple', isNewAccount: isNewAccount);
    } catch (e) {
      // Cancelling the sheet is not an error worth showing.
      if (AuthService.isAppleSignInCancelled(e)) return;
      if (!mounted) return;
      setState(() => _errorMessage = l10n.authGenericError(_messageFor(e)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _messageFor(Object error) =>
      authErrorMessage(error, AppLocalizations.of(context)!);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: SizedBox(
        width: double.infinity,
        height: double.infinity,
        // Cream with the shop awning across the top, like every other screen.
        child: ShopBackdrop(
          children: [
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const SizedBox(height: 40),
                    const MolokheyaLogo(size: 88),
                    const SizedBox(height: 16),
                    ShopEntrance(
                      slideY: 14,
                      scaleFrom: 0.92,
                      delay: const Duration(milliseconds: 150),
                      child: ShopSign(text: l10n.appTitle),
                    ),
                    const SizedBox(height: 12),
                    ShopEntrance(
                      slideY: 8,
                      delay: const Duration(milliseconds: 300),
                      child: Text(
                        l10n.heroSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.darkColor.withValues(alpha: 0.8), fontSize: 15),
                      ),
                    ),
                    const SizedBox(height: 22),
                    // A card in the landing page's sticker style: dark outline
                    // and a hard gold shadow.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.darkColor, width: 3),
                        boxShadow: const [BoxShadow(color: AppTheme.darkColor, offset: Offset(5, 5))],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: AutofillGroup(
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
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                              enableSuggestions: false,
                              decoration: InputDecoration(
                                labelText: l10n.authEmailLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordController,
                              obscureText: true,
                              // Sign-up gets a new-password hint so the phone
                              // offers to generate and save one; sign-in gets
                              // password so it fills the saved one in.
                              autofillHints: [
                                _isSignUp
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              textInputAction: _isSignUp
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              onSubmitted: _isSignUp ? null : (_) => _submitIfIdle(),
                              decoration: InputDecoration(
                                labelText: l10n.authPasswordLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            if (!_isSignUp)
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  onPressed: _isSubmitting ? null : () => showDialog<void>(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (_) => ForgotPasswordDialog(initialEmail: _emailController.text),
                                  ),
                                  child: Text(l10n.authForgotPassword),
                                ),
                              ),
                            if (_isSignUp) ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: _confirmPasswordController,
                                obscureText: true,
                                autofillHints: const [AutofillHints.newPassword],
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _submitIfIdle(),
                                decoration: InputDecoration(
                                  labelText: l10n.authConfirmPasswordLabel,
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 4),
                              _termsCheckbox(context, l10n),
                              _marketingCheckbox(context, l10n),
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
                              // Gold with dark type, like the landing page's
                              // "Open app" button (dark on gold clears AA).
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.accentGold,
                                foregroundColor: AppTheme.darkColor,
                                side: const BorderSide(color: AppTheme.darkColor, width: 2),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.darkColor),
                                      )
                                    : Text(_isSignUp ? l10n.authSignUpButton : l10n.authSignInButton),
                              ),
                            ),
                            if (!widget.linkMode)
                            TextButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => setState(() {
                                        _isSignUp = !_isSignUp;
                                        _errorMessage = null;
                                        if (_isSignUp) _log(AnalyticsEvents.signUpStarted);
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
                                  child: Text(l10n.authOrDivider, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.darkColor, fontWeight: FontWeight.w600)),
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
                            if (!widget.linkMode) ...[
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: _isSubmitting ? null : _continueAsGuest,
                                child: Text(l10n.authContinueAsGuest),
                              ),
                              _guestNotice(context, l10n),
                            ],
                          ],
                         ),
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
