import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../app_feedback.dart';
import '../auth_service.dart';
import '../storage/secure_store.dart';

/// What a server sign-in found on this device.
enum UpgradeOutcome {
  /// This server account already points at an account on this device.
  linked,

  /// This sign-in matched an account on this device by its email, and the two
  /// are linked from now on.
  matchedByEmail,

  /// Nothing on this device belongs to this account.
  none,
}

/// Where the signed-in account's records live, and why.
class UpgradeResult {
  const UpgradeResult({
    required this.storageScope,
    required this.outcome,
    this.localAccountId,
    this.email,
  });

  /// The account id every local store is namespaced by.
  final String storageScope;
  final UpgradeOutcome outcome;

  /// The account this device already held, when there is one.
  final String? localAccountId;
  final String? email;

  bool get usesDeviceAccount => localAccountId != null;
}

/// Keeps an account's records visible after the app moves from on-device
/// accounts to the backend.
///
/// The problem it solves: a build that signed in locally stored every record
/// under that account's own id (`healthylife.water.entries.v1@acc_123`). A
/// server sign-in brings a different id, so those records would simply stop
/// being read, and an install that had a year of history would open empty.
///
/// What it does about it:
/// - The records are never copied, moved or renamed. They stay exactly where
///   they are, under the id this device gave them.
/// - When a server sign-in matches an account already on this device by its
///   email, the session is pointed at that account's id, so the history is
///   visible again. The link is a separate record that names both ids and when
///   it was made, so it can be read, explained and undone.
/// - Nothing else is taken from the device account: its password hash, name,
///   phone and date of birth stay in its own record, untouched, and none of
///   them is sent anywhere.
/// - A server account whose email matches nothing on the device gets its own
///   empty scope; the other records are left alone, never deleted.
///
/// Removing a link ([unlink]) is the way back: the session returns to the
/// server account's own scope and every record the device held is still there.
class LocalAccountUpgrade {
  LocalAccountUpgrade();

  /// The one instance the app uses. Replaceable in tests.
  static LocalAccountUpgrade instance = LocalAccountUpgrade();

  /// Server account id to the account on this device, with the email that
  /// matched and when it was linked. Deliberately outside [AccountScope]: a
  /// link belongs to the device, not to one account's records.
  static const String linksKey = 'healthylife.account_scope_links.v1';

  /// The scope this account's records live under, linking them first when this
  /// device already holds an account with the same email.
  Future<UpgradeResult> storageScopeFor(Account account) async {
    final Map<String, Map<String, String>> links = await _readLinks();
    final Map<String, String>? existing = links[account.id];
    if (existing != null) {
      final String? localId = existing['localAccountId'];
      if (localId != null && localId.isNotEmpty) {
        if (await _hasAccount(localId)) {
          return UpgradeResult(
            storageScope: localId,
            outcome: UpgradeOutcome.linked,
            localAccountId: localId,
            email: existing['email'],
          );
        }
        // The account this device knew is gone. Drop the stale link and start
        // from the server account's own scope.
        await unlink(account.id);
      }
    }

    final _LocalAccountRef? match = await _accountWithEmail(account.email);
    if (match != null) {
      await _writeLink(
        serverAccountId: account.id,
        localAccountId: match.id,
        email: match.email,
      );
      return UpgradeResult(
        storageScope: match.id,
        outcome: UpgradeOutcome.matchedByEmail,
        localAccountId: match.id,
        email: match.email,
      );
    }

    return UpgradeResult(
      storageScope: account.id,
      outcome: UpgradeOutcome.none,
    );
  }

  /// The account on this device the server account uses, if any.
  Future<String?> linkedLocalAccountId(String serverAccountId) async {
    final Map<String, Map<String, String>> links = await _readLinks();
    return links[serverAccountId]?['localAccountId'];
  }

  /// True when the server account is using an account that was already here.
  Future<bool> hasLink(String serverAccountId) async =>
      (await linkedLocalAccountId(serverAccountId)) != null;

  /// Stops pointing the server account at the device's earlier account.
  ///
  /// Nothing is deleted: the records stay under the id the device gave them,
  /// and the server account goes back to its own scope. Returns true when a
  /// link was there to remove.
  Future<bool> unlink(String serverAccountId) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final Map<String, Map<String, String>> links = await _readLinks();
      if (links.remove(serverAccountId) == null) return false;
      await _writeLinks(prefs, links);
      return true;
    } catch (error) {
      AppLog.warn('lib/services/api/local_account_upgrade.dart', error);
      return false;
    }
  }

  /// Every email this device holds an account for, so a screen can explain the
  /// link without reading the account records itself.
  Future<List<String>> emailsOnDevice() async => <String>[
    for (final _LocalAccountRef account in await _localAccounts())
      if (account.email.isNotEmpty) account.email,
  ];

  Future<void> _writeLink({
    required String serverAccountId,
    required String localAccountId,
    required String email,
  }) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final Map<String, Map<String, String>> links = await _readLinks();
      links[serverAccountId] = <String, String>{
        'localAccountId': localAccountId,
        'email': email,
        'linkedAt': DateTime.now().toIso8601String(),
      };
      await _writeLinks(prefs, links);
    } catch (error) {
      // Without the record the next sign-in simply matches again by email.
      AppLog.warn('lib/services/api/local_account_upgrade.dart', error);
    }
  }

  Future<Map<String, Map<String, String>>> _readLinks() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(linksKey);
      if (raw == null || raw.isEmpty) return <String, Map<String, String>>{};
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, Map<String, String>>{};
      final Map<String, Map<String, String>> links =
          <String, Map<String, String>>{};
      for (final entry in decoded.entries) {
        final Object? value = entry.value;
        if (value is! Map) continue;
        links['${entry.key}'] = <String, String>{
          for (final field in value.entries) '${field.key}': '${field.value}',
        };
      }
      return links;
    } catch (error) {
      AppLog.warn('lib/services/api/local_account_upgrade.dart', error);
      return <String, Map<String, String>>{};
    }
  }

  Future<void> _writeLinks(
    SharedPreferences prefs,
    Map<String, Map<String, String>> links,
  ) => prefs.setString(linksKey, jsonEncode(links));

  Future<_LocalAccountRef?> _accountWithEmail(String email) async {
    final String wanted = email.trim().toLowerCase();
    if (wanted.isEmpty) return null;
    for (final _LocalAccountRef account in await _localAccounts()) {
      if (account.email.trim().toLowerCase() == wanted) return account;
    }
    return null;
  }

  Future<bool> _hasAccount(String id) async {
    for (final _LocalAccountRef account in await _localAccounts()) {
      if (account.id == id) return true;
    }
    return false;
  }

  /// The accounts this device already holds, read and never written.
  ///
  /// Both places are checked: the encrypted record the current build writes,
  /// and the plain one older builds left behind, so an install that skipped a
  /// version is still found.
  Future<List<_LocalAccountRef>> _localAccounts() async {
    final List<_LocalAccountRef> accounts = <_LocalAccountRef>[];
    try {
      accounts.addAll(
        _parse(await SecureStore.instance.read(LocalAuthService.accountsKey)),
      );
    } catch (error) {
      AppLog.warn('lib/services/api/local_account_upgrade.dart', error);
    }
    if (accounts.isNotEmpty) return accounts;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      accounts.addAll(
        _parse(prefs.getString(LocalAuthService.legacyAccountsKey)),
      );
    } catch (error) {
      AppLog.warn('lib/services/api/local_account_upgrade.dart', error);
    }
    return accounts;
  }

  static List<_LocalAccountRef> _parse(String? raw) {
    if (raw == null || raw.isEmpty) return const <_LocalAccountRef>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <_LocalAccountRef>[];
      final List<_LocalAccountRef> accounts = <_LocalAccountRef>[];
      for (final Object? item in decoded) {
        if (item is! Map) continue;
        final Object? id = item['id'];
        final Object? email = item['email'];
        if (id is! String || id.isEmpty) continue;
        accounts.add(
          _LocalAccountRef(id: id, email: email is String ? email : ''),
        );
      }
      return accounts;
    } catch (_) {
      // The record can quote a password hash, so it is not logged.
      return const <_LocalAccountRef>[];
    }
  }
}

class _LocalAccountRef {
  const _LocalAccountRef({required this.id, required this.email});

  final String id;
  final String email;
}
