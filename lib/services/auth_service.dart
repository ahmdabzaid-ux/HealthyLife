import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';
import 'auth/password_hasher.dart';
import 'profile_data_store.dart';
import 'profile_photo_store.dart';
import 'reminders/reminder_coordinator.dart';
import 'reminders/reminder_scheduler.dart';
import 'storage/secure_store.dart';
import 'app_feedback.dart';

/// One account stored on this device.
class Account {
  const Account({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phoneNumber,
    required this.dateOfBirth,
    required this.salt,
    required this.passwordHash,
    required this.createdAt,
    this.iterations = PasswordHasher.legacyIterations,
  });

  final String id;
  final String email;
  final String fullName;
  final String phoneNumber;
  final String dateOfBirth;
  final String salt;
  final String passwordHash;
  final String createdAt;

  /// PBKDF2 iterations this hash was derived with. Older accounts carry
  /// [PasswordHasher.legacyIterations] and are upgraded on the next sign-in.
  final int iterations;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'email': email,
    'fullName': fullName,
    'phoneNumber': phoneNumber,
    'dateOfBirth': dateOfBirth,
    'salt': salt,
    'passwordHash': passwordHash,
    'createdAt': createdAt,
    'iterations': iterations,
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] as String? ?? '',
    email: json['email'] as String? ?? '',
    fullName: json['fullName'] as String? ?? '',
    phoneNumber: json['phoneNumber'] as String? ?? '',
    dateOfBirth: json['dateOfBirth'] as String? ?? '',
    salt: json['salt'] as String? ?? '',
    passwordHash: json['passwordHash'] as String? ?? '',
    createdAt: json['createdAt'] as String? ?? '',
    iterations:
        (json['iterations'] as num?)?.toInt() ??
        PasswordHasher.legacyIterations,
  );
}

enum AuthError {
  none,
  invalidCredentials,
  emailExists,
  unknown,

  /// Too many wrong attempts in a row: the sign-in is paused for a moment.
  tooManyAttempts,

  /// The account was created on the server but is not usable until the code
  /// the API emailed is confirmed with
  /// [AuthService.verifyRegistrationOtp]. The sign-up screen opens the code
  /// screen for it.
  registrationPendingVerification,
}

class AuthResult {
  const AuthResult({
    required this.ok,
    this.error = AuthError.none,
    this.account,
    this.message,
  });

  final bool ok;
  final AuthError error;
  final Account? account;

  /// What the account service said, in its own words, when it said something
  /// the app has no string for: an Arabic validation message, or the note that
  /// the sign-up still needs its emailed code. Null when [error] is one the
  /// app already translates.
  final String? message;
}

/// Authentication seam.
///
/// Every screen talks only to [AuthService.instance]. Today that is
/// [LocalAuthService], which keeps accounts and salted password hashes on the
/// device, encrypted (see [SecureStore]). The local version is temporary.
///
/// THE BACKEND CONTRACT (see also `services/api/api_routes.dart`):
/// - `POST /auth/register` -> `{account, accessToken, refreshToken}`
/// - `POST /auth/login` -> `{account, accessToken, refreshToken}`; the access
///   token is a JWT and is sent as `Authorization: Bearer <token>` afterwards
/// - `POST /auth/forgot-password` `{email}` -> 202
/// - `POST /auth/verify-otp` `{email, code}` -> `{resetToken}`
/// - `POST /auth/reset-password` `{resetToken, newPassword}` -> 204
/// - `POST /auth/sign-out`, `POST /auth/password`, `DELETE /auth/account`
///
/// TO CONNECT THE BACKEND (no screen changes):
/// 1. Write `ApiAuthService implements AuthService` and assign it to
///    [AuthService.instance] in `main()` before the first frame.
/// 2. Keep the JWT and the refresh token in [SecureStore], never in
///    SharedPreferences.
/// 3. Flip [isServerConnected] to true so email reset and Google sign-in stop
///    saying "not available yet".
/// 4. `account.id` stays the storage scope for health data (see
///    [AccountScope]), so local data must be migrated to the server account id
///    when the API starts returning real ids.
abstract class AuthService {
  static AuthService instance = LocalAuthService();

  /// True when a real account service is connected. Email reset and Google
  /// sign-in stay unavailable until this is true.
  bool get isServerConnected => false;

  Future<Account?> restoreSession();
  Account? get currentAccount;

  /// How much of the sign-in pause is left, or zero when there is none.
  Duration get pauseRemaining;

  /// Why a saved session could not be restored, so the sign-in screen can say
  /// it instead of dropping the user there without a word. Null when the last
  /// launch had no saved session to restore.
  String? get lastSessionIssue;

  /// Clears [lastSessionIssue] once the sign-in screen has shown it.
  void clearSessionIssue();
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  });
  Future<AuthResult> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String dateOfBirth,
    required String password,
  });

  /// Confirms the six-digit code the account service emailed after sign-up,
  /// and signs the account in when the code is right.
  ///
  /// A service that creates accounts on the device has no code step, so the
  /// default answer is a plain failure. No screen shows it: such a service
  /// never reports [AuthError.registrationPendingVerification].
  Future<AuthResult> verifyRegistrationOtp({
    required String email,
    required String otp,
  }) async => const AuthResult(ok: false, error: AuthError.unknown);

  /// Asks the account service to email a new registration code.
  Future<AuthResult> resendRegistrationOtp({required String email}) async =>
      const AuthResult(ok: false, error: AuthError.unknown);

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<void> signOut();

  /// Deletes the account and everything stored for it. The current password is
  /// required, so someone holding an unlocked device cannot wipe the data.
  Future<bool> deleteCurrentAccount({required String password});
}

/// On-device accounts with salted PBKDF2-HMAC-SHA256 password hashes.
///
/// Account records live in [SecureStore] because they carry the hash and the
/// salt; the session that keeps a user signed in lives there too. Records
/// written by older builds are moved out of SharedPreferences the first time
/// they are read.
class LocalAuthService implements AuthService {
  LocalAuthService({this.iterations = PasswordHasher.defaultIterations});

  /// Iterations used for new hashes and for the upgrade of old ones.
  final int iterations;

  /// Preference keys older builds wrote. They are migrated, then removed.
  static const String legacyAccountsKey = 'healthylife.accounts.v1';
  static const String _legacySessionKey = 'healthylife.session.v1';

  static const String accountsKey = 'healthylife.accounts.v2';
  static const String _sessionKey = 'healthylife.session.v2';

  /// Failed sign-ins before a pause is applied, and the longest pause.
  static const int _failuresBeforePause = 5;
  static const Duration _maxPause = Duration(seconds: 30);

  /// How long a saved session stays usable before the password is asked again.
  static const Duration _sessionMaxAge = Duration(days: 30);

  /// Where the sign-in counter lives, so closing the app does not clear it.
  static const String _failuresKey = 'healthylife.auth.failures.v1';
  static const String _pauseKey = 'healthylife.auth.pause_until.v1';

  /// A fixed salt for the "no such account" path. The hash is thrown away; it
  /// only exists so an unknown email costs the same time as a known one.
  static const String _absentAccountSalt = 'AAAAAAAAAAAAAAAAAAAAAA==';

  final Map<String, int> _failures = <String, int>{};
  DateTime? _pausedUntil;
  bool _countersLoaded = false;

  Account? _active;

  @override
  bool get isServerConnected => false;

  @override
  Account? get currentAccount => _active;

  @override
  String? lastSessionIssue;

  @override
  void clearSessionIssue() => lastSessionIssue = null;

  @override
  Duration get pauseRemaining {
    final until = _pausedUntil;
    if (until == null) return Duration.zero;
    final left = until.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  Future<Account?> restoreSession() async {
    final store = SecureStore.instance;
    String? raw;
    try {
      raw = await store.read(_sessionKey);
      if (raw == null || raw.isEmpty) {
        raw = await _migrateLegacySession(store);
      }
    } catch (error) {
      AppLog.warn('lib/services/auth_service.dart', error);
      // An unreadable keystore (restored backup, cleared credentials) must not
      // trap the user: fall through to the sign-in screen, but say why.
      lastSessionIssue = 'unreadable';
      return null;
    }
    if (raw == null || raw.isEmpty) return null;

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final accountId = data['accountId'] as String?;
      if (accountId == null) return null;
      // A saved session has a lifetime; past it the password is asked again.
      final createdAt = DateTime.tryParse(data['createdAt'] as String? ?? '');
      if (createdAt == null ||
          DateTime.now().difference(createdAt) > _sessionMaxAge) {
        await store.delete(_sessionKey);
        lastSessionIssue = 'expired';
        return null;
      }
      final accounts = await _loadAccounts();
      Account? account;
      for (final candidate in accounts) {
        if (candidate.id == accountId) {
          account = candidate;
          break;
        }
      }
      if (account == null) {
        await store.delete(_sessionKey);
        lastSessionIssue = 'missing';
        return null;
      }
      _activate(account);
      return account;
    } catch (_) {
      // The exception text can quote the saved record, so it is not logged.
      AppLog.warn('lib/services/auth_service.dart', 'saved session unreadable');
      await store.delete(_sessionKey);
      return null;
    }
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final normalized = _normalizeEmail(email);
    await _loadCounters();
    if (_isPaused()) {
      // Saying "wrong password" here would be untrue: the pause is the reason
      // the sign-in did not run.
      return const AuthResult(ok: false, error: AuthError.tooManyAttempts);
    }

    final accounts = await _loadAccounts();
    Account? match;
    for (final account in accounts) {
      if (_normalizeEmail(account.email) == normalized) {
        match = account;
        break;
      }
    }
    if (match == null) {
      // The same work as a real check, so the reply time does not say whether
      // the email is registered.
      await PasswordHasher.hashInBackground(
        password,
        _absentAccountSalt,
        iterations: iterations,
      );
      await _recordFailure(normalized);
      return const AuthResult(ok: false, error: AuthError.invalidCredentials);
    }
    if (!await _verify(password, match)) {
      await _recordFailure(normalized);
      return const AuthResult(ok: false, error: AuthError.invalidCredentials);
    }
    await _clearFailures(normalized);

    final upgraded = await _upgradeHashIfNeeded(match, password);
    _activate(upgraded);
    await AccountScope.claimLegacyData(upgraded.id);

    final store = SecureStore.instance;
    if (rememberMe) {
      await store.write(
        _sessionKey,
        jsonEncode(<String, String>{
          'accountId': upgraded.id,
          'createdAt': DateTime.now().toIso8601String(),
        }),
      );
    } else {
      await store.delete(_sessionKey);
    }
    await _syncReminders();
    return AuthResult(ok: true, account: upgraded);
  }

  @override
  Future<AuthResult> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String dateOfBirth,
    required String password,
  }) async {
    final accounts = await _loadAccounts();
    final normalized = _normalizeEmail(email);
    if (accounts.any(
      (account) => _normalizeEmail(account.email) == normalized,
    )) {
      return const AuthResult(ok: false, error: AuthError.emailExists);
    }

    final salt = PasswordHasher.newSalt();
    final account = Account(
      id: 'acc_${DateTime.now().microsecondsSinceEpoch}',
      email: email.trim(),
      fullName: '$firstName $lastName'.trim(),
      phoneNumber: phoneNumber.trim(),
      dateOfBirth: dateOfBirth.trim(),
      salt: salt,
      passwordHash: await PasswordHasher.hashInBackground(
        password,
        salt,
        iterations: iterations,
      ),
      createdAt: DateTime.now().toIso8601String(),
      iterations: iterations,
    );

    await _saveAccounts(<Account>[...accounts, account]);
    _activate(account);
    await AccountScope.claimLegacyData(account.id);

    await SecureStore.instance.write(
      _sessionKey,
      jsonEncode(<String, String>{
        'accountId': account.id,
        'createdAt': DateTime.now().toIso8601String(),
      }),
    );
    await _syncReminders();
    return AuthResult(ok: true, account: account);
  }

  /// On-device accounts are created in one step: the sign-up itself finishes,
  /// so there is never a code to confirm or to send again.
  @override
  Future<AuthResult> verifyRegistrationOtp({
    required String email,
    required String otp,
  }) async => const AuthResult(ok: false, error: AuthError.unknown);

  @override
  Future<AuthResult> resendRegistrationOtp({required String email}) async =>
      const AuthResult(ok: false, error: AuthError.unknown);

  @override
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final active = _active;
    if (active == null) return false;
    if (!await _verify(currentPassword, active)) return false;

    final salt = PasswordHasher.newSalt();
    final updated = Account(
      id: active.id,
      email: active.email,
      fullName: active.fullName,
      phoneNumber: active.phoneNumber,
      dateOfBirth: active.dateOfBirth,
      salt: salt,
      passwordHash: await PasswordHasher.hashInBackground(
        newPassword,
        salt,
        iterations: iterations,
      ),
      createdAt: active.createdAt,
      iterations: iterations,
    );

    final accounts = await _loadAccounts();
    await _saveAccounts(<Account>[
      for (final account in accounts)
        if (account.id == updated.id) updated else account,
    ]);
    _active = updated;
    // The old password may be known elsewhere: drop the saved session so the
    // next launch asks for the new one.
    await SecureStore.instance.delete(_sessionKey);
    return true;
  }

  @override
  Future<void> signOut() async {
    _active = null;
    AccountScope.set(null);
    // Reminders belong to the account that scheduled them; leaving them behind
    // would make the phone wake up for someone who is no longer signed in.
    await _cancelReminders();
    await SecureStore.instance.delete(_sessionKey);
  }

  @override
  Future<bool> deleteCurrentAccount({required String password}) async {
    final active = _active;
    if (active == null) return false;
    if (!await _verify(password, active)) return false;

    final accounts = await _loadAccounts();
    await _saveAccounts(
      accounts.where((account) => account.id != active.id).toList(),
    );
    // Removes every preference this account owns and its profile photo.
    await AccountScope.deleteAccountData(active.id);
    await ProfileDataStore.deleteForAccount(active.id);
    await ProfilePhotoStore.deleteLegacySharedFiles();
    await _cancelReminders();

    _active = null;
    AccountScope.set(null);
    await SecureStore.instance.delete(_sessionKey);
    return true;
  }

  void _activate(Account account) {
    _active = account;
    AccountScope.set(account.id);
  }

  Future<bool> _verify(String password, Account account) async {
    // Off the UI thread: a wrong password on a real device costs seconds.
    final candidate = await PasswordHasher.hashInBackground(
      password,
      account.salt,
      iterations: account.iterations,
    );
    return _constantTimeEquals(candidate, account.passwordHash);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Re-hashes [account] with the current iteration count after a successful
  /// sign-in, so old accounts get stronger without asking for a new password.
  Future<Account> _upgradeHashIfNeeded(Account account, String password) async {
    if (account.iterations >= iterations) return account;
    final salt = PasswordHasher.newSalt();
    final upgraded = Account(
      id: account.id,
      email: account.email,
      fullName: account.fullName,
      phoneNumber: account.phoneNumber,
      dateOfBirth: account.dateOfBirth,
      salt: salt,
      passwordHash: await PasswordHasher.hashInBackground(
        password,
        salt,
        iterations: iterations,
      ),
      createdAt: account.createdAt,
      iterations: iterations,
    );
    final accounts = await _loadAccounts();
    await _saveAccounts(<Account>[
      for (final other in accounts)
        if (other.id == upgraded.id) upgraded else other,
    ]);
    return upgraded;
  }

  bool _isPaused() {
    final until = _pausedUntil;
    if (until == null) return false;
    if (DateTime.now().isBefore(until)) return true;
    _pausedUntil = null;
    return false;
  }

  Future<void> _recordFailure(String email) async {
    final count = (_failures[email] ?? 0) + 1;
    _failures[email] = count;
    // The map is written to the encrypted store, so it cannot grow forever.
    if (_failures.length > 50) {
      _failures.remove(_failures.keys.first);
    }
    if (count >= _failuresBeforePause) {
      final seconds = 1 << (count - _failuresBeforePause).clamp(0, 5);
      final pause = Duration(seconds: seconds);
      _pausedUntil = DateTime.now().add(pause > _maxPause ? _maxPause : pause);
    }
    await _saveCounters();
  }

  Future<void> _clearFailures(String email) async {
    _failures.remove(email);
    _pausedUntil = null;
    await _saveCounters();
  }

  /// Reads the sign-in counter once, so a restart does not reset the pause.
  Future<void> _loadCounters() async {
    if (_countersLoaded) return;
    _countersLoaded = true;
    try {
      final store = SecureStore.instance;
      final raw = await store.read(_failuresKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final value = entry.value;
            if (value is int) _failures['${entry.key}'] = value;
          }
        }
      }
      final paused = await store.read(_pauseKey);
      if (paused != null && paused.isNotEmpty) {
        _pausedUntil = DateTime.tryParse(paused);
      }
    } catch (_) {
      // An unreadable store must not block signing in.
    }
  }

  Future<void> _saveCounters() async {
    try {
      final store = SecureStore.instance;
      await store.write(_failuresKey, jsonEncode(_failures));
      final until = _pausedUntil;
      if (until == null) {
        await store.delete(_pauseKey);
      } else {
        await store.write(_pauseKey, until.toIso8601String());
      }
    } catch (_) {
      // Losing the counter is better than failing the sign-in.
    }
  }

  Future<void> _syncReminders() async {
    try {
      await ReminderCoordinator.sync();
    } catch (error) {
      AppLog.warn('lib/services/auth_service.dart', error);
      // Reminders are not worth failing a sign-in over; the coordinator is
      // retried from the notifications screen and at the next launch.
    }
  }

  Future<void> _cancelReminders() async {
    try {
      await ReminderScheduler.instance.cancelAll();
    } catch (error) {
      AppLog.warn('lib/services/auth_service.dart', error);
      // Same reasoning as _syncReminders.
    }
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  Future<String?> _migrateLegacySession(SecureStore store) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_legacySessionKey);
    if (raw == null || raw.isEmpty) return null;
    await store.write(_sessionKey, raw);
    await prefs.remove(_legacySessionKey);
    return raw;
  }

  Future<List<Account>> _loadAccounts() async {
    final store = SecureStore.instance;
    String? raw;
    try {
      raw = await store.read(accountsKey);
    } catch (error) {
      AppLog.warn('lib/services/auth_service.dart', error);
      raw = null;
    }
    if (raw == null || raw.isEmpty) {
      raw = await _migrateLegacyAccounts(store);
    }
    if (raw == null || raw.isEmpty) return <Account>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Account>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Account.fromJson)
          .where((account) => account.id.isNotEmpty)
          .toList();
    } catch (_) {
      // The exception text can quote the accounts record, so it is not logged.
      AppLog.warn('lib/services/auth_service.dart', 'accounts unreadable');
      return <Account>[];
    }
  }

  /// Moves accounts written by older builds out of the plain SharedPreferences
  /// file, so the password hashes stop being readable there.
  Future<String?> _migrateLegacyAccounts(SecureStore store) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(legacyAccountsKey);
    if (raw == null || raw.isEmpty) return null;
    await store.write(accountsKey, raw);
    await prefs.remove(legacyAccountsKey);
    return raw;
  }

  Future<void> _saveAccounts(List<Account> accounts) async {
    await SecureStore.instance.write(
      accountsKey,
      jsonEncode(accounts.map((account) => account.toJson()).toList()),
    );
  }
}
