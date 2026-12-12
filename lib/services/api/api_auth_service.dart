import 'dart:convert';

import '../account_scope.dart';
import '../app_feedback.dart';
import '../auth_service.dart';
import '../profile_data_store.dart';
import '../profile_photo_store.dart';
import '../reminders/reminder_coordinator.dart';
import '../reminders/reminder_scheduler.dart';
import '../storage/secure_store.dart';
import 'api_client.dart';
import 'api_config.dart';
import 'api_exception.dart';
import 'api_routes.dart';
import 'api_tokens.dart';
import 'local_account_upgrade.dart';
import 'server_pull.dart';

/// What one password action did, in the server's own words.
///
/// The reset flow has no screen in the app yet; these methods are here so the
/// screens can call them without a second change to the service.
class ApiActionResult {
  const ApiActionResult({
    required this.ok,
    this.message,
    this.token,
    this.fieldErrors = const <String, List<String>>{},
  });

  final bool ok;

  /// The first message the server sent, usually Arabic.
  final String? message;

  /// The reset token [ApiAuthService.verifyPasswordResetOtp] received.
  final String? token;

  /// Field name to messages, when the server rejected the values.
  final Map<String, List<String>> fieldErrors;
}

/// The account layer of the backend, behind the same [AuthService] the screens
/// already use.
///
/// What it does:
/// - sign-in, sign-up, forgot password, OTP verification and reset all go to
///   HealthyPlatform.WebAPI;
/// - the JWT and the refresh token live in [SecureStore], never in
///   SharedPreferences;
/// - the server's Arabic messages reach the caller, so a screen shows what the
///   server said instead of a generic failure.
///
/// What it cannot do yet, because the API has no endpoint for it: change the
/// password, delete the server account, sign out on the server, and exchange a
/// refresh token for a new access token. Those are reported gaps; the device
/// side keeps working as before.
class ApiAuthService implements AuthService {
  ApiAuthService({
    ApiConfig config = ApiConfig.live,
    ApiClient? client,
    ApiTokenStore? tokens,
    LocalAccountUpgrade? upgrade,
    DateTime Function()? clock,
  }) : _tokens = tokens ?? ApiTokenStore.shared,
       _upgrade = upgrade ?? LocalAccountUpgrade.instance,
       _clock = clock ?? DateTime.now {
    _client =
        client ??
        ApiClient(
          config: config,
          readAccessToken: _tokens.readAccessToken,
        );
  }

  /// The signed-in account and its tokens. The session record is what a later
  /// launch restores from; it holds the account fields, never the password.
  static const String _sessionKey = 'healthylife.api.session.v1';

  /// How long a saved session stays usable before the password is asked again,
  /// the same window the on-device service used.
  static const Duration _sessionMaxAge = Duration(days: 30);

  /// Failed sign-ins before a pause is applied, and the longest pause. The
  /// keys are the ones the on-device service wrote, so the counter carries
  /// over from a build that signed in locally.
  static const int _failuresBeforePause = 5;
  static const Duration _maxPause = Duration(seconds: 30);
  static const String _failuresKey = 'healthylife.auth.failures.v1';
  static const String _pauseKey = 'healthylife.auth.pause_until.v1';

  final ApiTokenStore _tokens;
  final LocalAccountUpgrade _upgrade;
  final DateTime Function() _clock;
  late final ApiClient _client;

  final Map<String, int> _failures = <String, int>{};
  DateTime? _pausedUntil;
  bool _countersLoaded = false;

  Account? _active;
  UpgradeResult? _lastUpgrade;

  /// What the last sign-in found on this device: whether the account's records
  /// come from an account that was already here, and why. Null before anyone
  /// signs in.
  UpgradeResult? get lastUpgrade => _lastUpgrade;

  @override
  bool get isServerConnected => true;

  @override
  Account? get currentAccount => _active;

  @override
  String? lastSessionIssue;

  @override
  void clearSessionIssue() => lastSessionIssue = null;

  @override
  Duration get pauseRemaining {
    final DateTime? until = _pausedUntil;
    if (until == null) return Duration.zero;
    final Duration left = until.difference(_clock());
    return left.isNegative ? Duration.zero : left;
  }

  /// Brings back the account saved by a sign-in with "remember me".
  ///
  /// This reads the device only: a launch with no network still opens on the
  /// last account. The server is asked again by the first call that needs it,
  /// and a 401 sends the user back to the sign-in screen.
  @override
  Future<Account?> restoreSession() async {
    final SecureStore store = SecureStore.instance;
    String? raw;
    try {
      raw = await store.read(_sessionKey);
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      lastSessionIssue = 'unreadable';
      return null;
    }
    if (raw == null || raw.isEmpty) return null;

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) {
        await store.delete(_sessionKey);
        lastSessionIssue = 'unreadable';
        return null;
      }
      final DateTime? createdAt = DateTime.tryParse(
        '${decoded['createdAt'] ?? ''}',
      );
      if (createdAt == null ||
          _clock().difference(createdAt) > _sessionMaxAge) {
        await store.delete(_sessionKey);
        lastSessionIssue = 'expired';
        return null;
      }
      final Object? accountJson = decoded['account'];
      final Account? account = accountJson is Map
          ? Account.fromJson(Map<String, dynamic>.from(accountJson))
          : null;
      if (account == null || account.id.isEmpty) {
        await store.delete(_sessionKey);
        lastSessionIssue = 'missing';
        return null;
      }
      final ApiTokens? tokens = await _tokens.read();
      if (tokens == null) {
        await store.delete(_sessionKey);
        lastSessionIssue = 'expired';
        return null;
      }
      await _activate(account);
      return account;
    } catch (_) {
      // The exception text can quote the saved record, so it is not logged.
      AppLog.warn('lib/services/api/api_auth_service.dart', 'saved session unreadable');
      await store.delete(_sessionKey);
      lastSessionIssue = 'unreadable';
      return null;
    }
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final String normalized = _normalizeEmail(email);
    await _loadCounters();
    if (_isPaused()) {
      // The pause is the reason the sign-in did not run; saying "wrong
      // password" here would be untrue.
      return const AuthResult(ok: false, error: AuthError.tooManyAttempts);
    }

    try {
      final ApiResponse response = await _client.post(
        ApiRoutes.login,
        body: <String, String>{'email': email.trim(), 'password': password},
      );
      final _ApiSession? session = _sessionFrom(
        response.json,
        email: email.trim(),
      );
      if (session == null) {
        // A 200 without a token is not a sign-in; the screen says so in its
        // own words instead of guessing.
        AppLog.warn(
          'lib/services/api/api_auth_service.dart',
          'sign-in answered without an access token',
        );
        return const AuthResult(ok: false, error: AuthError.unknown);
      }
      await _clearFailures(normalized);
      await _startSession(session, rememberMe: rememberMe);
      return AuthResult(ok: true, account: session.account);
    } on ApiException catch (error) {
      await _recordServerFailure(normalized, error);
      final AuthError mapped = _authErrorFor(error);
      return AuthResult(
        ok: false,
        error: mapped,
        message: mapped == AuthError.unknown ? error.message : null,
      );
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      return const AuthResult(ok: false, error: AuthError.unknown);
    }
  }

  /// Registers the account on the server.
  ///
  /// The API is two steps: register, then confirm the code it emails. A
  /// successful first step returns [AuthError.registrationPendingVerification]
  /// with the server's message and no tokens, and the sign-up screen opens
  /// [RegistrationOtpScreen] for the code. Nothing here pretends the sign-up
  /// finished before the code is confirmed.
  @override
  Future<AuthResult> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String dateOfBirth,
    required String password,
  }) async {
    try {
      final ApiResponse response = await _client.post(
        ApiRoutes.register,
        body: <String, String>{
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'dateOfBirth': _isoDateOfBirth(dateOfBirth),
          'phoneNumber': phoneNumber.trim(),
          'email': email.trim(),
          'password': password,
          'confirmPassword': password,
        },
      );

      // Some builds of the API answer with tokens straight away. When they do,
      // the account is usable here and now.
      final _ApiSession? session = _sessionFrom(
        response.json,
        email: email.trim(),
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        phoneNumber: phoneNumber.trim(),
        dateOfBirth: dateOfBirth.trim(),
      );
      if (session != null) {
        await _startSession(session, rememberMe: true);
        return AuthResult(ok: true, account: session.account);
      }

      return AuthResult(
        ok: false,
        error: AuthError.registrationPendingVerification,
        message: _infoMessage(response),
      );
    } on ApiException catch (error) {
      final AuthError mapped = _authErrorFor(error);
      return AuthResult(
        ok: false,
        error: mapped,
        message: mapped == AuthError.unknown ? error.message : null,
      );
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      return const AuthResult(ok: false, error: AuthError.unknown);
    }
  }

  /// Confirms the code the register step emailed, and signs the account in.
  ///
  /// This is the half that makes the account usable: the answer carries the
  /// same access and refresh tokens [signIn] gets, so the session starts here
  /// exactly as it does after a sign-in.
  @override
  Future<AuthResult> verifyRegistrationOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final ApiResponse response = await _client.post(
        ApiRoutes.verifyRegistrationOtp,
        body: <String, String>{'email': email.trim(), 'otp': otp.trim()},
      );
      final _ApiSession? session = _sessionFrom(
        response.json,
        email: email.trim(),
      );
      if (session == null) {
        // A 200 without a token is not a signed-in account. The server's own
        // sentence is what the screen shows.
        AppLog.warn(
          'lib/services/api/api_auth_service.dart',
          'the registration code was accepted without an access token',
        );
        return AuthResult(
          ok: false,
          error: AuthError.unknown,
          message: _infoMessage(response),
        );
      }
      await _startSession(session, rememberMe: true);
      return AuthResult(ok: true, account: session.account);
    } on ApiException catch (error) {
      // A wrong or expired code is a 400 whose message the user needs as it
      // was written: "الكود غير صحيح أو انتهت صلاحيته".
      return AuthResult(
        ok: false,
        error: _authErrorFor(error),
        message: error.message,
      );
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      return const AuthResult(ok: false, error: AuthError.unknown);
    }
  }

  /// Asks the API to email a new registration code for the same address.
  @override
  Future<AuthResult> resendRegistrationOtp({required String email}) async {
    try {
      final ApiResponse response = await _client.post(
        ApiRoutes.resendRegistrationOtp,
        body: <String, String>{'email': email.trim()},
      );
      return AuthResult(ok: true, message: _infoMessage(response));
    } on ApiException catch (error) {
      return AuthResult(
        ok: false,
        error: _authErrorFor(error),
        message: error.message,
      );
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      return const AuthResult(ok: false, error: AuthError.unknown);
    }
  }

  /// Sends the reset code to [email].
  Future<ApiActionResult> requestPasswordReset({required String email}) async {
    try {
      final ApiResponse response = await _client.post(
        ApiRoutes.forgotPassword,
        body: <String, String>{'email': email.trim()},
      );
      return ApiActionResult(ok: true, message: _infoMessage(response));
    } on ApiException catch (error) {
      return ApiActionResult(
        ok: false,
        message: error.message,
        fieldErrors: error.fieldErrors,
      );
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      return const ApiActionResult(ok: false);
    }
  }

  /// Checks the six-digit code and returns the reset token it unlocks.
  Future<ApiActionResult> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final ApiResponse response = await _client.post(
        ApiRoutes.verifyOtp,
        body: <String, String>{'email': email.trim(), 'otp': otp.trim()},
      );
      return ApiActionResult(
        ok: true,
        message: _infoMessage(response),
        token: _resetTokenFrom(response),
      );
    } on ApiException catch (error) {
      return ApiActionResult(
        ok: false,
        message: error.message,
        fieldErrors: error.fieldErrors,
      );
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      return const ApiActionResult(ok: false);
    }
  }

  /// Sets the new password with the token [verifyPasswordResetOtp] returned.
  Future<ApiActionResult> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    try {
      final ApiResponse response = await _client.post(
        ApiRoutes.resetPassword,
        body: <String, String>{
          'email': email.trim(),
          'token': token,
          'newPassword': newPassword,
          'confirmNewPassword': newPassword,
        },
      );
      return ApiActionResult(ok: true, message: _infoMessage(response));
    } on ApiException catch (error) {
      return ApiActionResult(
        ok: false,
        message: error.message,
        fieldErrors: error.fieldErrors,
      );
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      return const ApiActionResult(ok: false);
    }
  }

  /// Not available: the API has no change-password endpoint. Reporting success
  /// would leave the user with a password the server never accepted.
  @override
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    AppLog.warn(
      'lib/services/api/api_auth_service.dart',
      'changePassword: the API has no change-password endpoint',
    );
    return false;
  }

  /// Clears this device: the saved session, the tokens and everything stored
  /// for the account.
  ///
  /// The password is checked against the sign-in endpoint first, so a typo
  /// never wipes the device. The server account itself is NOT deleted: the API
  /// has no endpoint for that yet, and it is a reported gap.
  @override
  Future<bool> deleteCurrentAccount({required String password}) async {
    final Account? active = _active;
    if (active == null) return false;
    if (!await _passwordIsCorrect(active.email, password)) return false;

    // The records are namespaced by the scope the session is using, which is
    // the device account's id when this install held one. Deleting the server
    // id's namespace would leave the real records behind.
    final String scope = AccountScope.accountId ?? active.id;
    try {
      await AccountScope.deleteAccountData(scope);
      await ProfileDataStore.deleteForAccount(scope);
      await ProfilePhotoStore.deleteLegacySharedFiles();
    } catch (error) {
      // Wiping the device is the point of this call; a file that will not go
      // must not leave the user signed in to a half-deleted account.
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
    }
    await _cancelReminders();

    _active = null;
    _lastUpgrade = null;
    AccountScope.set(null);
    // The link goes with the account: signing in again starts from whatever
    // this device holds then, not from a record that pointed at deleted data.
    await _upgrade.unlink(active.id);
    await _tokens.clear();
    await SecureStore.instance.delete(_sessionKey);
    return true;
  }

  @override
  Future<void> signOut() async {
    _active = null;
    _lastUpgrade = null;
    AccountScope.set(null);
    // Reminders belong to the account that scheduled them.
    await _cancelReminders();
    // The API has no sign-out endpoint, so the tokens are dropped here.
    await _tokens.clear();
    await SecureStore.instance.delete(_sessionKey);
  }

  Future<void> _startSession(
    _ApiSession session, {
    required bool rememberMe,
  }) async {
    await _tokens.save(session.tokens, persist: rememberMe);
    await _saveSession(session.account, rememberMe: rememberMe);
    final String scope = await _activate(session.account);
    // Health data saved before accounts existed belongs to this account now,
    // and the account id is what the local stores are namespaced by.
    await AccountScope.claimLegacyData(scope);
    await _syncReminders();
    await _pullFromServer();
  }

  /// Brings in what the account already has on the server, so the first screen
  /// shows the account and not an empty device. A slow or missing network must
  /// not hold the sign-in, so the wait is capped and a failure is only logged.
  Future<void> _pullFromServer() async {
    try {
      await ServerPull.instance.pullAll().timeout(ServerPull.signInBudget);
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
    }
  }

  /// Points the local stores at this account's records and returns the id they
  /// are namespaced by.
  ///
  /// The id is the server account's own, except when this device already held
  /// an account with the same email: then it is that account's id, so the
  /// history already on the device stays visible instead of the app opening
  /// empty. See [LocalAccountUpgrade] for what that link is and how it is
  /// undone.
  Future<String> _activate(Account account) async {
    _active = account;
    final UpgradeResult upgrade = await _upgrade.storageScopeFor(account);
    _lastUpgrade = upgrade;
    AccountScope.set(upgrade.storageScope);
    return upgrade.storageScope;
  }

  /// Stops using this device's earlier account for the signed-in server
  /// account.
  ///
  /// The records are not touched: they stay on the device under the id they
  /// were given. The session simply moves to the server account's own scope,
  /// which is what an install that never held a local account would see.
  Future<void> detachLocalData() async {
    final Account? active = _active;
    if (active == null) return;
    await _upgrade.unlink(active.id);
    _lastUpgrade = null;
    AccountScope.set(active.id);
  }

  Future<void> _saveSession(Account account, {required bool rememberMe}) async {
    if (!rememberMe) {
      await SecureStore.instance.delete(_sessionKey);
      return;
    }
    try {
      await SecureStore.instance.write(
        _sessionKey,
        jsonEncode(<String, dynamic>{
          'createdAt': _clock().toIso8601String(),
          'account': account.toJson(),
        }),
      );
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
    }
  }

  Future<bool> _passwordIsCorrect(String email, String password) async {
    try {
      await _client.post(
        ApiRoutes.login,
        body: <String, String>{'email': email, 'password': password},
      );
      return true;
    } on ApiException {
      return false;
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
      return false;
    }
  }

  Future<void> _syncReminders() async {
    try {
      await ReminderCoordinator.sync();
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
    }
  }

  Future<void> _cancelReminders() async {
    try {
      await ReminderScheduler.instance.cancelAll();
    } catch (error) {
      AppLog.warn('lib/services/api/api_auth_service.dart', error);
    }
  }

  // ---------------------------------------------------------------------
  // Response reading. The Swagger document declares no response schemas for
  // any of these endpoints, so every field is looked for in the shapes an
  // ASP.NET API of this kind produces, and a missing one falls back to what
  // the app already knows (the email the user typed, the id in the JWT).
  // ---------------------------------------------------------------------

  _ApiSession? _sessionFrom(
    Map<String, dynamic> payload, {
    required String email,
    String? firstName,
    String? lastName,
    String? phoneNumber,
    String? dateOfBirth,
  }) {
    final Map<String, dynamic> data = _dataOf(payload);
    final ApiTokens? tokens = _tokensFrom(payload, data);
    if (tokens == null) return null;
    return _ApiSession(
      tokens: tokens,
      account: _accountFrom(
        data,
        tokens: tokens,
        email: email,
        firstName: firstName,
        lastName: lastName,
        phoneNumber: phoneNumber,
        dateOfBirth: dateOfBirth,
      ),
    );
  }

  /// The object the useful fields sit in: `data` when the envelope has one.
  Map<String, dynamic> _dataOf(Map<String, dynamic> payload) {
    final Object? data = payload['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return payload;
  }

  ApiTokens? _tokensFrom(
    Map<String, dynamic> payload,
    Map<String, dynamic> data,
  ) {
    final List<Map<String, dynamic>> candidates = <Map<String, dynamic>>[
      if (data['tokens'] is Map) Map<String, dynamic>.from(data['tokens'] as Map),
      if (payload['tokens'] is Map) Map<String, dynamic>.from(payload['tokens'] as Map),
      data,
      payload,
    ];

    String? access;
    String? refresh;
    DateTime? expiresAt;
    for (final Map<String, dynamic> candidate in candidates) {
      access ??= _stringOf(
        candidate['accessToken'] ??
            candidate['access_token'] ??
            candidate['token'] ??
            candidate['jwt'] ??
            candidate['accessJwt'],
      );
      refresh ??= _stringOf(
        candidate['refreshToken'] ?? candidate['refresh_token'],
      );
      expiresAt ??= DateTime.tryParse(
        '${candidate['expiresAt'] ?? candidate['expiresOn'] ?? ''}',
      );
    }
    if (access == null || access.isEmpty) return null;
    return ApiTokens(
      accessToken: access,
      refreshToken: refresh,
      expiresAt: expiresAt ?? ApiTokens.expiryOf(access),
    );
  }

  Account _accountFrom(
    Map<String, dynamic> data, {
    required ApiTokens tokens,
    required String email,
    String? firstName,
    String? lastName,
    String? phoneNumber,
    String? dateOfBirth,
  }) {
    final Object? user = data['user'] ?? data['account'] ?? data['profile'];
    final Map<String, dynamic> fields = user is Map
        ? Map<String, dynamic>.from(user)
        : data;

    final Map<String, dynamic> claims = ApiTokens.claimsOf(tokens.accessToken);
    final String id =
        _stringOf(fields['id'] ?? fields['userId'] ?? fields['userID']) ??
        _stringOf(claims['sub'] ?? claims['nameid'] ?? claims['userId']) ??
        'api_${email.toLowerCase()}';

    final String? first = _stringOf(fields['firstName'] ?? fields['givenName']);
    final String? last = _stringOf(fields['lastName'] ?? fields['familyName']);
    final String fullName =
        _stringOf(fields['fullName'] ?? fields['name']) ??
        <String?>[first ?? firstName, last ?? lastName]
            .whereType<String>()
            .where((value) => value.isNotEmpty)
            .join(' ');

    return Account(
      id: id,
      email: _stringOf(fields['email']) ?? email,
      fullName: fullName,
      phoneNumber:
          _stringOf(fields['phoneNumber'] ?? fields['phone']) ??
          phoneNumber ??
          '',
      dateOfBirth:
          _stringOf(fields['dateOfBirth'] ?? fields['birthDate']) ??
          dateOfBirth ??
          '',
      salt: '',
      passwordHash: '',
      createdAt: _clock().toIso8601String(),
    );
  }

  /// The token [verifyPasswordResetOtp] unlocks, wherever the API put it.
  String? _resetTokenFrom(ApiResponse response) {
    final Object? body = response.body;
    if (body is String) return _stringOf(body);
    if (body is Map) {
      final Object? data = body['data'];
      if (data is String) return _stringOf(data);
      if (data is Map) {
        final String? token = _stringOf(
          data['resetToken'] ?? data['token'] ?? data['code'],
        );
        if (token != null) return token;
      }
      return _stringOf(body['resetToken'] ?? body['token']);
    }
    return null;
  }

  /// The server's own sentence about what it did, when it wrote one.
  String? _infoMessage(ApiResponse response) {
    final Object? body = response.body;
    if (body is Map) {
      final Object? data = body['data'];
      if (data is String) {
        final String? text = _stringOf(data);
        if (text != null) return text;
      }
      if (data is Map) {
        final String? text = _stringOf(data['message']);
        if (text != null) return text;
      }
      final String? message = _stringOf(body['message']);
      if (message != null) return message;
    }
    if (body is String) return _stringOf(body);
    return null;
  }

  static String? _stringOf(Object? value) {
    if (value is String) {
      final String text = value.trim();
      return text.isEmpty ? null : text;
    }
    if (value is num) return '$value';
    return null;
  }

  /// The date the sign-up form holds ("06/05/2004") as the ISO date-time the
  /// API requires. An unreadable value is sent as typed, and the server
  /// answers with its own Arabic message.
  String _isoDateOfBirth(String raw) {
    final String text = _latinDigits(raw).trim();
    final RegExpMatch? match = RegExp(
      r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$',
    ).firstMatch(text);
    if (match != null) {
      final int day = int.parse(match.group(1)!);
      final int month = int.parse(match.group(2)!);
      final int year = int.parse(match.group(3)!);
      final DateTime date = DateTime(year, month, day);
      if (date.year == year && date.month == month && date.day == day) {
        return date.toIso8601String();
      }
    }
    final DateTime? parsed = DateTime.tryParse(text);
    if (parsed != null) return parsed.toIso8601String();
    return text;
  }

  static String _latinDigits(String input) {
    final StringBuffer buffer = StringBuffer();
    for (final int rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + rune - 0x06F0);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  /// Which of the app's own errors a server failure is, judged by the message
  /// the server wrote. Anything unrecognised stays [AuthError.unknown], so the
  /// server's own sentence is what the screen shows.
  AuthError _authErrorFor(ApiException error) {
    if (error.isUnauthorized) return AuthError.invalidCredentials;
    final String text = error.messages.join(' ').toLowerCase();
    if (text.isEmpty) return AuthError.unknown;
    if (_mentions(text, const <String>[
      'مسجل بالفعل',
      'مسجل مسبقا',
      'مسجل مسبقاً',
      'مستخدم بالفعل',
      'موجود بالفعل',
      'already',
      'exists',
    ])) {
      return AuthError.emailExists;
    }
    if (_mentions(text, const <String>[
      'كلمة السر غير صحيحة',
      'كلمة المرور غير صحيحة',
      'البريد الإلكتروني أو كلمة السر غير صحيحة',
      'invalid credentials',
      'incorrect password',
      'invalid password',
      'wrong password',
    ])) {
      return AuthError.invalidCredentials;
    }
    if (_mentions(text, const <String>[
      'محاولات',
      'حاول لاحقا',
      'حاول لاحقاً',
      'too many',
      'locked',
      'rate limit',
    ])) {
      return AuthError.tooManyAttempts;
    }
    return AuthError.unknown;
  }

  static bool _mentions(String text, List<String> needles) =>
      needles.any((needle) => text.contains(needle));

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  // The client-side pause after repeated wrong passwords. The server may lock
  // an account too, but the app should not hammer it either.

  bool _isPaused() {
    final DateTime? until = _pausedUntil;
    if (until == null) return false;
    if (_clock().isBefore(until)) return true;
    _pausedUntil = null;
    return false;
  }

  Future<void> _recordServerFailure(String email, ApiException error) async {
    // A network failure says nothing about the password.
    if (error.failure == ApiFailure.network ||
        error.failure == ApiFailure.timeout ||
        error.failure == ApiFailure.server) {
      return;
    }
    await _recordFailure(email);
  }

  Future<void> _recordFailure(String email) async {
    final int count = (_failures[email] ?? 0) + 1;
    _failures[email] = count;
    if (_failures.length > 50) {
      _failures.remove(_failures.keys.first);
    }
    if (count >= _failuresBeforePause) {
      final int seconds = 1 << (count - _failuresBeforePause).clamp(0, 5);
      final Duration pause = Duration(seconds: seconds);
      _pausedUntil = _clock().add(pause > _maxPause ? _maxPause : pause);
    }
    await _saveCounters();
  }

  Future<void> _clearFailures(String email) async {
    _failures.remove(email);
    _pausedUntil = null;
    await _saveCounters();
  }

  Future<void> _loadCounters() async {
    if (_countersLoaded) return;
    _countersLoaded = true;
    try {
      final SecureStore store = SecureStore.instance;
      final String? raw = await store.read(_failuresKey);
      if (raw != null && raw.isNotEmpty) {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final Object? value = entry.value;
            if (value is int) _failures['${entry.key}'] = value;
          }
        }
      }
      final String? paused = await store.read(_pauseKey);
      if (paused != null && paused.isNotEmpty) {
        _pausedUntil = DateTime.tryParse(paused);
      }
    } catch (_) {
      // An unreadable store must not block signing in.
    }
  }

  Future<void> _saveCounters() async {
    try {
      final SecureStore store = SecureStore.instance;
      await store.write(_failuresKey, jsonEncode(_failures));
      final DateTime? until = _pausedUntil;
      if (until == null) {
        await store.delete(_pauseKey);
      } else {
        await store.write(_pauseKey, until.toIso8601String());
      }
    } catch (_) {
      // Losing the counter is better than failing the sign-in.
    }
  }
}

/// One successful sign-in: who it is and what to send with later calls.
class _ApiSession {
  const _ApiSession({required this.account, required this.tokens});

  final Account account;
  final ApiTokens tokens;
}
