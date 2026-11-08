import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'assistant_client.dart';

enum AssistantMessageKind { user, assistant, error, plusRequired }

class AssistantMessage {
  final AssistantMessageKind kind;
  final String text;
  final AssistantErrorCode? errorCode;

  const AssistantMessage._(this.kind, this.text, this.errorCode);
  const AssistantMessage.user(String text) : this._(AssistantMessageKind.user, text, null);
  const AssistantMessage.assistant(String text) : this._(AssistantMessageKind.assistant, text, null);
  const AssistantMessage.error(AssistantErrorCode code) : this._(AssistantMessageKind.error, '', code);
  const AssistantMessage.plusRequired() : this._(AssistantMessageKind.plusRequired, '', null);
}

class AssistantState {
  final List<AssistantMessage> messages;
  final bool sending;
  final int? used;
  final int? limit;

  const AssistantState({this.messages = const [], this.sending = false, this.used, this.limit});

  AssistantState copyWith({List<AssistantMessage>? messages, bool? sending, int? used, int? limit}) =>
      AssistantState(
        messages: messages ?? this.messages,
        sending: sending ?? this.sending,
        used: used ?? this.used,
        limit: limit ?? this.limit,
      );
}

class AssistantController extends StateNotifier<AssistantState> {
  AssistantController({
    required AssistantTransport transport,
    required Map<String, dynamic>? Function() snapshot,
    required String Function() locale,
    bool Function()? hasConsent,
  })  : _transport = transport,
        _snapshot = snapshot,
        _locale = locale,
        _hasConsent = hasConsent,
        super(const AssistantState());

  static const int maxHistoryTurns = 8;

  final AssistantTransport _transport;
  final Map<String, dynamic>? Function() _snapshot;
  final String Function() _locale;

  /// Null means "no gate" (tests); in the app it is the user's explicit yes.
  final bool Function()? _hasConsent;

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || state.sending) return;
    // Defence in depth: the panel already hides the input without consent,
    // but nothing may leave the device without it.
    if (_hasConsent != null && !_hasConsent()) return;

    final history = [
      for (final m in state.messages)
        if (m.kind == AssistantMessageKind.user || m.kind == AssistantMessageKind.assistant)
          AssistantTurn(fromUser: m.kind == AssistantMessageKind.user, text: m.text),
    ];
    final recent =
        history.length > maxHistoryTurns ? history.sublist(history.length - maxHistoryTurns) : history;

    state = state.copyWith(messages: [...state.messages, AssistantMessage.user(text)], sending: true);

    try {
      final reply = await _transport.send(
        message: text,
        history: recent,
        locale: _locale(),
        snapshot: _snapshot(),
      );
      if (!mounted) return;
      state = state.copyWith(
        messages: [...state.messages, AssistantMessage.assistant(reply.reply)],
        sending: false,
        used: reply.used,
        limit: reply.limit,
      );
    } on AssistantException catch (e) {
      if (!mounted) return;
      final row = e.code == AssistantErrorCode.plusRequired
          ? const AssistantMessage.plusRequired()
          : AssistantMessage.error(e.code);
      state = state.copyWith(messages: [...state.messages, row], sending: false);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        messages: [...state.messages, const AssistantMessage.error(AssistantErrorCode.unavailable)],
        sending: false,
      );
    }
  }

  void clear() => state = const AssistantState();
}
