import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'assistant_client.dart';
import 'assistant_consent.dart';
import 'assistant_controller.dart';
import 'assistant_providers.dart';
import 'assistant_report_form.dart';
import 'assistant_text.dart';

/// The waiting line: a pot icon and a kitchen phrase that changes every
/// couple of seconds, instead of a plain "Thinking…". Exists only while a
/// request is in flight, so its timer never outlives the wait. With
/// reduced motion it shows the first phrase and stays still.
class _CookingIndicator extends StatefulWidget {
  const _CookingIndicator({required this.phrases, required this.color});

  final List<String> phrases;
  final Color color;

  @override
  State<_CookingIndicator> createState() => _CookingIndicatorState();
}

class _CookingIndicatorState extends State<_CookingIndicator> {
  static const _interval = Duration(milliseconds: 1600);

  Timer? _timer;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _timer = null;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _timer = Timer.periodic(_interval, (_) {
        if (mounted) setState(() => _index = (_index + 1) % widget.phrases.length);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phrase = widget.phrases[_index % widget.phrases.length];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.soup_kitchen_outlined, size: 18, color: widget.color),
        const SizedBox(width: 6),
        Flexible(child: Text(phrase, style: TextStyle(color: widget.color))),
      ],
    );
  }
}

class AssistantPanel extends ConsumerStatefulWidget {
  const AssistantPanel({super.key, required this.onClose, required this.onSeePlus});

  final VoidCallback onClose;
  final VoidCallback onSeePlus;

  @override
  ConsumerState<AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends ConsumerState<AssistantPanel> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  /// The reply being reported, while the report form is showing.
  ({String question, String answer})? _reporting;
  bool _reportSent = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    if (_reportSent) setState(() => _reportSent = false);
    final future = ref.read(assistantControllerProvider.notifier).send(text);
    _scrollToEnd();
    await future;
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _errorText(AppLocalizations l10n, AssistantErrorCode code) => switch (code) {
        AssistantErrorCode.limitReached => l10n.assistantLimitReached,
        AssistantErrorCode.network => l10n.assistantOffline,
        AssistantErrorCode.badRequest => l10n.assistantBadRequest,
        _ => l10n.assistantUnavailable,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(assistantControllerProvider);
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    // The overlay sits above the Scaffold, so the keyboard does not shrink
    // media.size. Leave room for it, or the header ends up off the top.
    final available = media.size.height - media.viewInsets.bottom - media.padding.top - 24;
    final height = math.max(220.0, math.min(math.min(media.size.height * 0.72, 560.0), available));
    final isPlus = ref.watch(assistantIsPlusProvider);
    final consent = ref.watch(assistantConsentProvider);

    return Material(
      elevation: 12,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      color: scheme.surface,
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(color: AppTheme.darkColor),
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.assistantTitle,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.assistantClose,
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),
            // Nothing is shown to type into, and nothing can be sent, until the
            // user has explicitly agreed to their messages going to the AI service.
            if (consent == AssistantConsentState.unknown)
              const Expanded(child: SizedBox.shrink())
            else if (consent == AssistantConsentState.notGranted)
              Expanded(child: _consentCard(l10n, scheme))
            else if (_reporting != null)
              Expanded(
                child: AssistantReportForm(
                  sink: ref.read(assistantReportSinkProvider),
                  question: _reporting!.question,
                  answer: _reporting!.answer,
                  locale: l10n.localeName,
                  onDone: (sent) => setState(() {
                    _reporting = null;
                    _reportSent = sent;
                  }),
                ),
              )
            else ...[
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                children: [
                  if (state.messages.isEmpty) _welcome(l10n, scheme, isPlus: isPlus),
                  for (var i = 0; i < state.messages.length; i++)
                    _bubble(context, l10n, state.messages[i], question: _questionBefore(state.messages, i)),
                  if (state.sending)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: _CookingIndicator(
                          phrases: [
                            l10n.assistantCooking1,
                            l10n.assistantCooking2,
                            l10n.assistantCooking3,
                            l10n.assistantCooking4,
                            l10n.assistantCooking5,
                          ],
                          color: scheme.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_reportSent)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l10n.assistantReportThanks,
                    style: const TextStyle(fontSize: 12, color: AppTheme.greenText),
                  ),
                ),
              ),
            if (state.used != null && state.limit != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    // A free account counts its five free questions in total; Plus counts today's.
                    isPlus
                        ? l10n.assistantRemaining(math.max(0, state.limit! - state.used!))
                        : l10n.assistantFreeLeft(math.max(0, state.limit! - state.used!)),
                    style: TextStyle(fontSize: 12, color: scheme.onSurface.withValues(alpha: 0.7)),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.assistantNotice,
                      style: TextStyle(fontSize: 11, color: scheme.onSurface.withValues(alpha: 0.7)),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: scheme.onSurface.withValues(alpha: 0.75),
                    ),
                    onPressed: () => ref.read(assistantConsentProvider.notifier).withdraw(),
                    child: Text(
                      l10n.assistantWithdraw,
                      style: const TextStyle(fontSize: 11, decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      enabled: !state.sending,
                      maxLength: 500,
                      maxLines: 3,
                      minLines: 1,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: l10n.assistantHint,
                        counterText: '',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: l10n.assistantSend,
                    style: IconButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
                    onPressed: state.sending ? null : _send,
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            ],
          ],
        ),
      ),
    );
  }

  /// The one-time explicit permission (Apple Guideline 5.1.2(i)): what is
  /// sent, to whom, and what is not. Scrolls, so it fits a small phone.
  Widget _consentCard(AppLocalizations l10n, ColorScheme scheme) {
    return Column(
      children: [
        // Only the text scrolls. The two buttons stay pinned below it, so on a
        // short screen the user can never be left unable to answer.
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.assistantConsentTitle,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: scheme.onSurface),
                ),
                const SizedBox(height: 12),
                Text(l10n.assistantConsentBody, style: TextStyle(height: 1.4, color: scheme.onSurface)),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
                onPressed: () => ref.read(assistantConsentProvider.notifier).grant(),
                child: Text(l10n.assistantConsentAgree),
              ),
              const SizedBox(height: 4),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
                onPressed: widget.onClose,
                child: Text(l10n.assistantConsentDecline),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _welcome(AppLocalizations l10n, ColorScheme scheme, {required bool isPlus}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Text(l10n.assistantWelcome, textAlign: TextAlign.center),
          // Only a Plus user is invited to ask about their plan; a free user
          // who read this line would ask and be refused.
          if (isPlus) ...[
            const SizedBox(height: 6),
            Text(
              l10n.assistantWelcomePlus,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.7)),
            ),
          ],
        ],
      ),
    );
  }

  /// The user's message that this reply answers, for the report.
  String _questionBefore(List<AssistantMessage> messages, int index) {
    for (var i = index - 1; i >= 0; i--) {
      if (messages[i].kind == AssistantMessageKind.user) return messages[i].text;
    }
    return '';
  }

  void _report(String question, String answer) =>
      setState(() => _reporting = (question: question, answer: answer));

  Widget _bubble(BuildContext context, AppLocalizations l10n, AssistantMessage message, {String question = ''}) {
    final scheme = Theme.of(context).colorScheme;
    switch (message.kind) {
      case AssistantMessageKind.user:
        return _bubbleBox(
          alignment: AlignmentDirectional.centerEnd,
          color: AppTheme.primaryGreen,
          child: Text(
            message.text,
            textDirection: textDirectionFor(message.text),
            style: const TextStyle(color: Colors.white),
          ),
        );
      case AssistantMessageKind.assistant:
        return _bubbleBox(
          alignment: AlignmentDirectional.centerStart,
          color: scheme.surfaceContainerHighest,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.text,
                textDirection: textDirectionFor(message.text),
                style: TextStyle(color: scheme.onSurface),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  key: const ValueKey('report-answer'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: scheme.onSurface.withValues(alpha: 0.7),
                  ),
                  onPressed: () => _report(question, message.text),
                  icon: const Icon(Icons.flag_outlined, size: 16),
                  label: Text(l10n.assistantReport, style: const TextStyle(fontSize: 11)),
                ),
              ),
            ],
          ),
        );
      case AssistantMessageKind.error:
        return _bubbleBox(
          alignment: AlignmentDirectional.centerStart,
          color: scheme.surfaceContainerHighest,
          child: Text(_errorText(l10n, message.errorCode!), style: TextStyle(color: scheme.onSurface)),
        );
      case AssistantMessageKind.plusRequired:
        return _bubbleBox(
          alignment: AlignmentDirectional.centerStart,
          color: scheme.surfaceContainerHighest,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.assistantPlusRequiredTitle,
                  style: TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurface)),
              const SizedBox(height: 4),
              Text(l10n.assistantPlusRequiredBody, style: TextStyle(color: scheme.onSurface)),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
                onPressed: widget.onSeePlus,
                child: Text(l10n.assistantSeePlus),
              ),
            ],
          ),
        );
    }
  }

  Widget _bubbleBox({
    required AlignmentGeometry alignment,
    required Color color,
    required Widget child,
  }) {
    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
        child: child,
      ),
    );
  }
}
