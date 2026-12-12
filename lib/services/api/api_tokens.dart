import 'dart:convert';

import '../app_feedback.dart';
import '../storage/secure_store.dart';

/// The token pair the API hands out at sign-in.
///
/// The access token is the JWT every later call sends as
/// `Authorization: Bearer <token>`. The refresh token is kept for the endpoint
/// the backend does not have yet (see [ApiTokenStore]).
class ApiTokens {
  const ApiTokens({
    required this.accessToken,
    this.refreshToken,
    this.expiresAt,
  });

  final String accessToken;
  final String? refreshToken;

  /// When the access token stops working, read from the JWT's `exp` claim or
  /// from an `expiresAt` the server sent. Null when neither said.
  final DateTime? expiresAt;

  bool get hasRefreshToken =>
      refreshToken != null && refreshToken!.isNotEmpty;

  /// True when the token is past its own expiry. A token with no readable
  /// expiry is treated as usable, so the server decides.
  bool isExpiredAt(DateTime now) =>
      expiresAt != null && !expiresAt!.isAfter(now);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresAt': expiresAt?.toIso8601String(),
  };

  static ApiTokens? fromJson(Object? json) {
    if (json is! Map) return null;
    final Object? access = json['accessToken'];
    if (access is! String || access.isEmpty) return null;
    final Object? refresh = json['refreshToken'];
    return ApiTokens(
      accessToken: access,
      refreshToken: refresh is String && refresh.isNotEmpty ? refresh : null,
      expiresAt: DateTime.tryParse('${json['expiresAt'] ?? ''}'),
    );
  }

  /// The `exp` claim of a JWT, or null when the token is not a readable JWT.
  static DateTime? expiryOf(String jwt) {
    final Map<String, dynamic> claims = claimsOf(jwt);
    final Object? exp = claims['exp'];
    if (exp is num) {
      return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000);
    }
    return null;
  }

  /// The claims of a JWT, without checking its signature.
  ///
  /// The app never trusts these for security: the server verifies the token on
  /// every call. They are read only for the user id and the expiry, so the app
  /// can show the right account and know when to ask for a sign-in.
  static Map<String, dynamic> claimsOf(String jwt) {
    final List<String> parts = jwt.split('.');
    if (parts.length < 2) return const <String, dynamic>{};
    try {
      final String normalized = base64Url.normalize(parts[1]);
      final Object? decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      return decoded is Map<String, dynamic> ? decoded : const <String, dynamic>{};
    } catch (_) {
      return const <String, dynamic>{};
    }
  }
}

/// Keeps the JWT pair in [SecureStore]: the Keychain on iOS and the encrypted
/// keystore on Android.
///
/// Tokens never go to SharedPreferences, which is a plain file that device
/// backups copy. A session started without "remember me" keeps its tokens in
/// memory only, so closing the app ends it.
class ApiTokenStore {
  ApiTokenStore();

  /// The store the app uses.
  static final ApiTokenStore shared = ApiTokenStore();

  /// The one key the pair lives under.
  static const String storageKey = 'healthylife.api.tokens.v1';

  ApiTokens? _memory;

  /// The pair in force, or null when nobody is signed in.
  Future<ApiTokens?> read() async {
    if (_memory != null) return _memory;
    try {
      final String? raw = await SecureStore.instance.read(storageKey);
      if (raw == null || raw.isEmpty) return null;
      _memory = ApiTokens.fromJson(jsonDecode(raw));
      return _memory;
    } catch (error) {
      AppLog.warn('lib/services/api/api_tokens.dart', error);
      return null;
    }
  }

  /// Stores [tokens]. With [persist] false they stay in memory for this run
  /// only, which is what a sign-in without "remember me" means.
  Future<void> save(ApiTokens tokens, {required bool persist}) async {
    _memory = tokens;
    try {
      if (persist) {
        await SecureStore.instance.write(storageKey, jsonEncode(tokens.toJson()));
      } else {
        await SecureStore.instance.delete(storageKey);
      }
    } catch (error) {
      // The session still works for this run; only the saved copy is missing.
      AppLog.warn('lib/services/api/api_tokens.dart', error);
    }
  }

  /// Forgets the pair, in memory and on the device.
  Future<void> clear() async {
    _memory = null;
    try {
      await SecureStore.instance.delete(storageKey);
    } catch (error) {
      AppLog.warn('lib/services/api/api_tokens.dart', error);
    }
  }

  /// What [ApiClient] asks for before each authenticated call.
  Future<String?> readAccessToken() async => (await read())?.accessToken;
}
