import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';
import 'auth/password_hasher.dart';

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
  });

  final String id;
  final String email;
  final String fullName;
  final String phoneNumber;
  final String dateOfBirth;
  final String salt;
  final String passwordHash;
  final String createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'email': email,
    'fullName': fullName,
    'phoneNumber': phoneNumber,
    'dateOfBirth': dateOfBirth,
    'salt': salt,
    'passwordHash': passwordHash,
    'createdAt': createdAt,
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
  );
}

enum AuthError { none, invalidCredentials, emailExists, weakPassword, unknown }

class AuthResult {
  const AuthResult({
    required this.ok,
    this.error = AuthError.none,
    this.account,
  });

  final bool ok;
  final AuthError error;
  final Account? account;
}

/// Authentication seam.
///
/// Every screen and repository talks only to [AuthService.instance]. Today
/// that is [LocalAuthService], which keeps accounts and salted password
/// hashes on the device. The local version is temporary: the plan is to
/// connect a backend and a server.
///
/// TO CONNECT THE BACKEND (one file changes, no screen does):
/// 1. Write an `ApiAuthService implements AuthService` and assign it to
///    [AuthService.instance] in `main()` before the first frame.
/// 2. Endpoints the local implementation stands in for:
///    - POST /auth/sign-up   {firstName, lastName, email, phoneNumber,
///      dateOfBirth, password} -> {account, accessToken, refreshToken}
///    - POST /auth/sign-in   {email, password} -> {account, accessToken,
///      refreshToken}
///    - POST /auth/sign-out  (authenticated) -> 204
///    - POST /auth/password  {currentPassword, newPassword} (authenticated)
///    - GET  /auth/session   (authenticated) -> {account}
///    - DELETE /auth/account (authenticated) -> 204
///    - POST /auth/password-reset {email} -> 202  (enables the reset screen)
/// 3. Account shape returned by the API (same fields as [Account], minus the
///    password fields): {id, email, fullName, phoneNumber, dateOfBirth,
///    createdAt}.
/// 4. Keep the access/refresh tokens in secure storage in that
///    implementation, not in SharedPreferences.
/// 5. Flip [AuthService.isServerConnected] to true so email reset and Google
///    sign-in stop saying "not available yet".
/// 6. `account.id` stays the storage scope for health data (see
///    AccountScope), so local data must be migrated to the server account id
///    when the API starts returning real ids.
abstract class AuthService {
  static AuthService instance = LocalAuthService();

  /// True when a real account service is connected. Email reset and Google
  /// sign-in stay unavailable until this is true.
  bool get isServerConnected => false;

  Future<Account?> restoreSession();
  Account? get currentAccount;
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
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<void> signOut();
  Future<bool> deleteCurrentAccount();
}

/// On-device accounts with salted PBKDF2-HMAC-SHA256 password hashes.
class LocalAuthService implements AuthService {
  static const String _accountsKey = 'healthylife.accounts.v1';
  static const String _sessionKey = 'healthylife.session.v1';

  Account? _active;

  @override
  bool get isServerConnected => false;

  @override
  Account? get currentAccount => _active;

  @override
  Future<Account?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final accountId = data['accountId'] as String?;
      if (accountId == null) return null;
      Account? account;
      for (final candidate in await _loadAccounts()) {
        if (candidate.id == accountId) {
          account = candidate;
          break;
        }
      }
      if (account == null) {
        await prefs.remove(_sessionKey);
        return null;
      }
      await _activate(account);
      return account;
    } catch (_) {
      await prefs.remove(_sessionKey);
      return null;
    }
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final accounts = await _loadAccounts();
    final normalized = _normalizeEmail(email);
    Account? match;
    for (final account in accounts) {
      if (_normalizeEmail(account.email) == normalized) {
        match = account;
        break;
      }
    }
    if (match == null) {
      return const AuthResult(ok: false, error: AuthError.invalidCredentials);
    }
    if (!PasswordHasher.verify(password, match.salt, match.passwordHash)) {
      return const AuthResult(ok: false, error: AuthError.invalidCredentials);
    }

    await _activate(match);
    await AccountScope.claimLegacyData(match.id);

    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setString(_sessionKey, jsonEncode({'accountId': match.id}));
    } else {
      await prefs.remove(_sessionKey);
    }
    return AuthResult(ok: true, account: match);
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
      passwordHash: PasswordHasher.hash(password, salt),
      createdAt: DateTime.now().toIso8601String(),
    );

    await _saveAccounts(<Account>[...accounts, account]);
    await _activate(account);
    await AccountScope.claimLegacyData(account.id);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode({'accountId': account.id}));
    return AuthResult(ok: true, account: account);
  }

  @override
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final active = _active;
    if (active == null) return false;
    if (!PasswordHasher.verify(
      currentPassword,
      active.salt,
      active.passwordHash,
    )) {
      return false;
    }

    final salt = PasswordHasher.newSalt();
    final updated = Account(
      id: active.id,
      email: active.email,
      fullName: active.fullName,
      phoneNumber: active.phoneNumber,
      dateOfBirth: active.dateOfBirth,
      salt: salt,
      passwordHash: PasswordHasher.hash(newPassword, salt),
      createdAt: active.createdAt,
    );

    final accounts = await _loadAccounts();
    await _saveAccounts(<Account>[
      for (final account in accounts)
        if (account.id == updated.id) updated else account,
    ]);
    _active = updated;
    return true;
  }

  @override
  Future<void> signOut() async {
    _active = null;
    AccountScope.set(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  @override
  Future<bool> deleteCurrentAccount() async {
    final active = _active;
    if (active == null) return false;

    final accounts = await _loadAccounts();
    await _saveAccounts(
      accounts.where((account) => account.id != active.id).toList(),
    );
    await AccountScope.deleteAccountData(active.id);

    _active = null;
    AccountScope.set(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    return true;
  }

  Future<void> _activate(Account account) async {
    _active = account;
    AccountScope.set(account.id);
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  Future<List<Account>> _loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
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
      return <Account>[];
    }
  }

  Future<void> _saveAccounts(List<Account> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _accountsKey,
      jsonEncode(accounts.map((account) => account.toJson()).toList()),
    );
  }
}
