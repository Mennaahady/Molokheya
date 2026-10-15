import 'dart:convert';

import 'package:http/http.dart' as http;

enum AssistantErrorCode { limitReached, plusRequired, badRequest, unauthorized, unavailable, network }

class AssistantException implements Exception {
  final AssistantErrorCode code;
  const AssistantException(this.code);

  @override
  String toString() => 'AssistantException($code)';
}

class AssistantTurn {
  final bool fromUser;
  final String text;
  const AssistantTurn({required this.fromUser, required this.text});

  Map<String, String> toJson() => {'role': fromUser ? 'user' : 'assistant', 'content': text};
}

class AssistantReply {
  final String reply;
  final int used;
  final int limit;
  const AssistantReply({required this.reply, required this.used, required this.limit});
}

abstract class AssistantTransport {
  Future<AssistantReply> send({
    required String message,
    required List<AssistantTurn> history,
    required String locale,
    Map<String, dynamic>? snapshot,
  });
}

class AssistantClient implements AssistantTransport {
  AssistantClient({required this.baseUrl, required this.tokenProvider, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final String baseUrl;

  /// `forceRefresh: true` asks Firebase for a brand-new ID token; used once,
  /// after a 401, because a tab left open for an hour holds an expired one.
  final Future<String?> Function({required bool forceRefresh}) tokenProvider;
  final http.Client _http;

  @override
  Future<AssistantReply> send({
    required String message,
    required List<AssistantTurn> history,
    required String locale,
    Map<String, dynamic>? snapshot,
  }) async {
    final body = jsonEncode({
      'message': message,
      'history': [for (final t in history) t.toJson()],
      'locale': locale,
      if (snapshot != null) 'snapshot': snapshot,
    });

    var response = await _post(body, forceRefresh: false);
    if (response.statusCode == 401) {
      response = await _post(body, forceRefresh: true);
    }
    return _decode(response);
  }

  Future<http.Response> _post(String body, {required bool forceRefresh}) async {
    final token = await tokenProvider(forceRefresh: forceRefresh);
    if (token == null) throw const AssistantException(AssistantErrorCode.unauthorized);
    try {
      return await _http
          .post(
            Uri.parse('$baseUrl/chat'),
            headers: {'authorization': 'Bearer $token', 'content-type': 'application/json'},
            body: body,
          )
          .timeout(const Duration(seconds: 30));
    } on Exception {
      throw const AssistantException(AssistantErrorCode.network);
    }
  }

  AssistantReply _decode(http.Response response) {
    switch (response.statusCode) {
      case 200:
        try {
          // bodyBytes + utf8, never response.body: without a charset header
          // package:http decodes as Latin-1 and Arabic turns to mojibake.
          final json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
          return AssistantReply(
            reply: json['reply'] as String,
            used: (json['used'] as num).toInt(),
            limit: (json['limit'] as num).toInt(),
          );
        } catch (_) {
          throw const AssistantException(AssistantErrorCode.unavailable);
        }
      case 401:
        throw const AssistantException(AssistantErrorCode.unauthorized);
      case 403:
        throw const AssistantException(AssistantErrorCode.plusRequired);
      case 429:
        throw const AssistantException(AssistantErrorCode.limitReached);
      case 400:
        throw const AssistantException(AssistantErrorCode.badRequest);
      default:
        throw const AssistantException(AssistantErrorCode.unavailable);
    }
  }
}
