import 'dart:convert';

/// What went wrong with one API call.
enum ApiFailure {
  /// The server could not be reached at all: no network, DNS, TLS.
  network,

  /// The server did not answer in time.
  timeout,

  /// 401: the access token is missing, expired or refused.
  unauthorized,

  /// 403: signed in, but not allowed.
  forbidden,

  /// 400 with per-field messages, the way ASP.NET Core reports validation.
  validation,

  /// 400/409/429 with a message the server wrote itself, such as
  /// "البريد الإلكتروني أو كلمة السر غير صحيحة".
  business,

  /// 5xx.
  server,
}

/// A failed API call, carrying the messages the server wrote.
///
/// The backend answers two shapes, both seen live:
/// - validation: `{"errors": {"Email": ["صيغة البريد الإلكتروني غير صحيحة"]}}`
/// - everything else: `{"succeeded": false, "message": "...", "error": ["..."]}`
///
/// Both are read here, so callers deal in [messages] instead of raw JSON, and
/// a body that is not JSON at all never reaches a screen.
class ApiException implements Exception {
  ApiException({
    required this.failure,
    this.statusCode,
    List<String> messages = const <String>[],
    Map<String, List<String>> fieldErrors = const <String, List<String>>{},
  }) : messages = List<String>.unmodifiable(messages),
       fieldErrors = Map<String, List<String>>.unmodifiable(
         fieldErrors.map(
           (key, value) => MapEntry(key, List<String>.unmodifiable(value)),
         ),
       );

  /// The server never answered.
  factory ApiException.network() =>
      ApiException(failure: ApiFailure.network);

  factory ApiException.timedOut() =>
      ApiException(failure: ApiFailure.timeout);

  /// Reads an error response into the failure kind and the messages.
  factory ApiException.fromResponse({
    required int statusCode,
    required String body,
  }) {
    final List<String> messages = <String>[];
    final Map<String, List<String>> fieldErrors = <String, List<String>>{};

    final Object? decoded = _tryDecode(body);
    if (decoded is Map) {
      // ASP.NET Core validation problem details.
      final Object? errors = decoded['errors'];
      if (errors is Map) {
        for (final entry in errors.entries) {
          final List<String> texts = _textsOf(entry.value);
          if (texts.isEmpty) continue;
          fieldErrors['${entry.key}'] = texts;
          messages.addAll(texts);
        }
      }
      // The API's own envelope: "error" is the list the UI should show.
      final Object? error = decoded['error'];
      if (error is String || error is List) {
        messages.addAll(_textsOf(error));
      }
      if (messages.isEmpty) {
        messages.addAll(_textsOf(decoded['message']));
        messages.addAll(_textsOf(decoded['detail']));
      }
    }

    final ApiFailure failure = switch (statusCode) {
      401 => ApiFailure.unauthorized,
      403 => ApiFailure.forbidden,
      429 => ApiFailure.business,
      >= 500 => ApiFailure.server,
      _ when fieldErrors.isNotEmpty => ApiFailure.validation,
      _ => ApiFailure.business,
    };

    return ApiException(
      failure: failure,
      statusCode: statusCode,
      messages: _unique(messages),
      fieldErrors: fieldErrors,
    );
  }

  final ApiFailure failure;
  final int? statusCode;

  /// The messages the server sent, in its order. Usually Arabic.
  final List<String> messages;

  /// Field name to messages, for a validation failure.
  final Map<String, List<String>> fieldErrors;

  bool get isUnauthorized => failure == ApiFailure.unauthorized;

  /// The first message, which is what a screen shows. Null when the server
  /// said nothing (a 401 with an empty body, for example), so the app can use
  /// its own translated string instead.
  String? get message => messages.isEmpty ? null : messages.first;

  @override
  String toString() =>
      'ApiException(${failure.name}${statusCode == null ? '' : ', $statusCode'})';

  static Object? _tryDecode(String body) {
    final String text = body.trim();
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      // Not JSON: a gateway error page, for example. It is never shown.
      return null;
    }
  }

  static List<String> _textsOf(Object? value) {
    if (value is String) {
      final String text = value.trim();
      return text.isEmpty ? const <String>[] : <String>[text];
    }
    if (value is List) {
      final List<String> texts = <String>[];
      for (final Object? item in value) {
        texts.addAll(_textsOf(item));
      }
      return texts;
    }
    return const <String>[];
  }

  static List<String> _unique(List<String> values) {
    final List<String> seen = <String>[];
    for (final String value in values) {
      if (!seen.contains(value)) seen.add(value);
    }
    return seen;
  }
}
