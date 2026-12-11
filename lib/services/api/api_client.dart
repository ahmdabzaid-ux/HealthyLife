import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';
import 'api_tokens.dart';

/// Reads the access token for the next authenticated call.
typedef AccessTokenReader = Future<String?> Function();

/// Tries to renew the access token. True when a new one is in place.
typedef TokenRefresher = Future<bool> Function();

/// One answer from the API: the status and the decoded body.
class ApiResponse {
  const ApiResponse({required this.statusCode, this.body});

  final int statusCode;

  /// The decoded JSON, or null for an empty body.
  final Object? body;

  bool get ok => statusCode >= 200 && statusCode < 300;

  /// The body as an object. A body that is not an object reads as empty.
  Map<String, dynamic> get json =>
      body is Map<String, dynamic> ? body as Map<String, dynamic> : const <String, dynamic>{};
}

/// The one place that talks HTTP to the backend.
///
/// It sets the JSON headers, attaches the bearer token for authenticated
/// calls, applies the request timeout, and turns every failure into an
/// [ApiException] carrying the server's own messages. Callers never see a
/// socket error, a status code or a raw body.
class ApiClient {
  ApiClient({
    ApiConfig config = ApiConfig.live,
    http.Client? httpClient,
    AccessTokenReader? readAccessToken,
    TokenRefresher? refreshTokens,
  }) : _config = config,
       _http = httpClient ?? http.Client(),
       _readAccessToken = readAccessToken,
       _refreshTokens = refreshTokens;

  /// The client the app uses: the deployed backend and the stored tokens.
  static ApiClient? _shared;

  static ApiClient get shared => _shared ??= ApiClient(
    readAccessToken: ApiTokenStore.shared.readAccessToken,
  );

  final ApiConfig _config;
  final http.Client _http;
  final AccessTokenReader? _readAccessToken;
  final TokenRefresher? _refreshTokens;

  ApiConfig get config => _config;

  Future<ApiResponse> get(
    String path, {
    bool authenticated = true,
    Map<String, String>? query,
  }) => send('GET', path, authenticated: authenticated, query: query);

  Future<ApiResponse> post(
    String path, {
    Object? body,
    bool authenticated = false,
  }) => send('POST', path, body: body, authenticated: authenticated);

  Future<ApiResponse> put(
    String path, {
    Object? body,
    bool authenticated = true,
  }) => send('PUT', path, body: body, authenticated: authenticated);

  Future<ApiResponse> delete(String path, {bool authenticated = true}) =>
      send('DELETE', path, authenticated: authenticated);

  /// Runs one call and returns its answer, or throws [ApiException].
  Future<ApiResponse> send(
    String method,
    String path, {
    Object? body,
    required bool authenticated,
    Map<String, String>? query,
    bool allowRefresh = true,
  }) async {
    final Uri base = _config.uri(path);
    final Uri uri = query == null || query.isEmpty
        ? base
        : base.replace(
            queryParameters: <String, String>{
              ...base.queryParameters,
              ...query,
            },
          );
    final Map<String, String> headers = <String, String>{
      'Accept': 'application/json',
    };
    if (authenticated) {
      final String? token = await _readAccessToken?.call();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    final http.Response response;
    try {
      final http.Request request = http.Request(method, uri)
        ..headers.addAll(headers);
      if (body != null) {
        request.headers['Content-Type'] = 'application/json; charset=utf-8';
        request.body = jsonEncode(body);
      }
      final http.StreamedResponse streamed = await _http
          .send(request)
          .timeout(_config.requestTimeout);
      response = await http.Response.fromStream(
        streamed,
      ).timeout(_config.requestTimeout);
    } on TimeoutException {
      throw ApiException.timedOut();
    } catch (_) {
      // Every other transport failure is the same thing to a screen: the
      // server could not be reached.
      throw ApiException.network();
    }

    // An expired access token is worth one renewal and one retry. The backend
    // has no refresh endpoint yet, so the app passes no refresher today; the
    // path is here for when it does.
    if (response.statusCode == 401 &&
        authenticated &&
        allowRefresh &&
        _refreshTokens != null) {
      final bool renewed = await _refreshTokens().catchError(
        (_) => false,
      );
      if (renewed) {
        return send(
          method,
          path,
          body: body,
          authenticated: authenticated,
          query: query,
          allowRefresh: false,
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return ApiResponse(
        statusCode: response.statusCode,
        body: _decode(response.body),
      );
    }
    throw ApiException.fromResponse(
      statusCode: response.statusCode,
      body: response.body,
    );
  }

  static Object? _decode(String body) {
    final String text = body.trim();
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      // A 200 that is not JSON is not something any caller can use.
      return null;
    }
  }
}
