import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'assistant_report.dart';

/// Asks why an answer is being flagged and sends it. Drawn inside the
/// assistant panel rather than as a dialog: the panel lives above the app's
/// Navigator, so there is no route to push a dialog onto.
class AssistantReportForm extends StatefulWidget {
  const AssistantReportForm({
    super.key,
    required this.sink,
    required this.question,
    required this.answer,
    required this.locale,
    required this.onDone,
  });

  final AssistantReportSink sink;
  final String question;
  final String answer;
  final String locale;

  /// Called with `true` once the report was sent, `false` when cancelled.
  final ValueChanged<bool> onDone;

  @override
  State<AssistantReportForm> createState() => _AssistantReportFormState();
}

class _AssistantReportFormState extends State<AssistantReportForm> {
  final _note = TextEditingController();
  AssistantReportReason? _reason;
  bool _sending = false;
  bool _failed = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null || _sending) return;
    setState(() {
      _sending = true;
      _failed = false;
    });
    try {
      await widget.sink.submit(
        AssistantReport(
          question: widget.question,
          answer: widget.answer,
          reason: reason,
          locale: widget.locale,
          note: _note.text,
        ),
      );
      if (mounted) widget.onDone(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _failed = true;
        });
      }
    }
  }

  Widget _option(AssistantReportReason reason, String label) {
    final selected = _reason == reason;
    return ListTile(
      key: ValueKey('report-reason-${reason.name}'),
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? AppTheme.primaryGreen : null,
      ),
      title: Text(label),
      onTap: _sending ? null : () => setState(() => _reason = reason),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        // Only the form scrolls; the buttons stay pinned, as on the consent card.
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.assistantReportTitle,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: scheme.onSurface),
                ),
                const SizedBox(height: 8),
                Text(l10n.assistantReportIntro, style: const TextStyle(fontSize: 13, height: 1.4)),
                const SizedBox(height: 8),
                _option(AssistantReportReason.offensive, l10n.assistantReportOffensive),
                _option(AssistantReportReason.wrongOrUnsafe, l10n.assistantReportWrong),
                _option(AssistantReportReason.other, l10n.assistantReportOther),
                const SizedBox(height: 8),
                TextField(
                  controller: _note,
                  enabled: !_sending,
                  maxLength: AssistantReport.maxNote,
                  maxLines: 3,
                  minLines: 1,
                  decoration: InputDecoration(
                    hintText: l10n.assistantReportNoteHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (_failed)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l10n.assistantReportFailed,
                      style: TextStyle(color: scheme.error, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            children: [
              TextButton(
                onPressed: _sending ? null : () => widget.onDone(false),
                child: Text(l10n.assistantReportCancel),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
                onPressed: _reason == null || _sending ? null : _send,
                child: Text(l10n.assistantReportSend),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
