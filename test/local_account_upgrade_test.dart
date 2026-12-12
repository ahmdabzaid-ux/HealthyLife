import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/api/local_account_upgrade.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Account _server = Account(
  id: 'user-42',
  email: 'a@b.com',
  fullName: 'Ahmed Abouzeid',
  phoneNumber: '01013540817',
  dateOfBirth: '2004-05-06',
  salt: '',
  passwordHash: '',
  createdAt: '2026-12-11T00:00:00',
);

String _accountRecord({required String id, required String email}) =>
    jsonEncode(<Map<String, Object?>>[
      <String, Object?>{
        'id': id,
        'email': email,
        'fullName': 'Ahmed Abouzeid',
        'phoneNumber': '01013540817',
        'dateOfBirth': '2004-05-06',
        'salt': 'c2FsdA==',
        'passwordHash': 'aGFzaA==',
        'createdAt': '2026-01-01T00:00:00',
        'iterations': 1000,
      },
    ]);

Future<void> _seedDeviceAccount({
  required String id,
  required String email,
}) => SecureStore.instance.write(
  LocalAuthService.accountsKey,
  _accountRecord(id: id, email: email),
);

void main() {
  late LocalAccountUpgrade upgrade;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    upgrade = LocalAccountUpgrade();
  });

  tearDown(() => SecureStore.instance = const PlatformSecureStore());

  test('an account with the same email uses the records already on the device', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');

    final UpgradeResult result = await upgrade.storageScopeFor(_server);

    expect(result.storageScope, 'acc_1');
    expect(result.outcome, UpgradeOutcome.matchedByEmail);
    expect(result.localAccountId, 'acc_1');
    expect(result.usesDeviceAccount, isTrue);
    expect(await upgrade.hasLink('user-42'), isTrue);
    expect(await upgrade.linkedLocalAccountId('user-42'), 'acc_1');
  });

  test('the link names both accounts, the email and when it was made', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    await upgrade.storageScopeFor(_server);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> links =
        jsonDecode(prefs.getString(LocalAccountUpgrade.linksKey)!)
            as Map<String, dynamic>;
    final Map<String, dynamic> link = links['user-42'] as Map<String, dynamic>;
    expect(link['localAccountId'], 'acc_1');
    expect(link['email'], 'a@b.com');
    expect(DateTime.tryParse(link['linkedAt'] as String), isNotNull);
  });

  test('the match ignores case and spaces in the email', () async {
    await _seedDeviceAccount(id: 'acc_1', email: ' A@B.com ');

    final UpgradeResult result = await upgrade.storageScopeFor(_server);

    expect(result.storageScope, 'acc_1');
    expect(result.outcome, UpgradeOutcome.matchedByEmail);
  });

  test('a different email gets its own empty scope and takes nothing', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'someone.else@b.com');

    final UpgradeResult result = await upgrade.storageScopeFor(_server);

    expect(result.storageScope, 'user-42');
    expect(result.outcome, UpgradeOutcome.none);
    expect(result.localAccountId, isNull);
    expect(await upgrade.hasLink('user-42'), isFalse);
    // The other account is still there, untouched.
    expect(await upgrade.emailsOnDevice(), <String>['someone.else@b.com']);
  });

  test('with nothing on the device the server account stands alone', () async {
    final UpgradeResult result = await upgrade.storageScopeFor(_server);

    expect(result.storageScope, 'user-42');
    expect(result.outcome, UpgradeOutcome.none);
  });

  test('a link already made survives a later email change on the device', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    await upgrade.storageScopeFor(_server);
    await _seedDeviceAccount(id: 'acc_1', email: 'renamed@b.com');

    final UpgradeResult result = await upgrade.storageScopeFor(_server);

    expect(result.storageScope, 'acc_1');
    expect(result.outcome, UpgradeOutcome.linked);
  });

  test('a link to an account this device no longer has is dropped', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      LocalAccountUpgrade.linksKey,
      jsonEncode(<String, Object?>{
        'user-42': <String, Object?>{
          'localAccountId': 'acc_gone',
          'email': 'a@b.com',
          'linkedAt': '2026-12-01T00:00:00',
        },
      }),
    );

    final UpgradeResult result = await upgrade.storageScopeFor(_server);

    expect(result.storageScope, 'user-42');
    expect(result.outcome, UpgradeOutcome.none);
    expect(await upgrade.hasLink('user-42'), isFalse);
  });

  test('unlinking is the way back, and deletes nothing', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    await upgrade.storageScopeFor(_server);

    expect(await upgrade.unlink('user-42'), isTrue);

    expect(await upgrade.hasLink('user-42'), isFalse);
    final UpgradeResult again = await upgrade.storageScopeFor(_server);
    // The device account is still there, so the next sign-in links again.
    expect(again.storageScope, 'acc_1');
    expect(await upgrade.emailsOnDevice(), <String>['a@b.com']);
    expect(await upgrade.unlink('user-42'), isTrue);
    expect(await upgrade.unlink('user-42'), isFalse);
  });

  test('the account record on the device is never written', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    final String before =
        (await SecureStore.instance.read(LocalAuthService.accountsKey))!;

    await upgrade.storageScopeFor(_server);

    final String after =
        (await SecureStore.instance.read(LocalAuthService.accountsKey))!;
    expect(after, before);
  });

  test('an account left by an older build in plain preferences is found', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      LocalAuthService.legacyAccountsKey: _accountRecord(
        id: 'acc_old',
        email: 'a@b.com',
      ),
    });

    final UpgradeResult result = await upgrade.storageScopeFor(_server);

    expect(result.storageScope, 'acc_old');
    expect(result.outcome, UpgradeOutcome.matchedByEmail);
  });

  test('a broken account record is ignored instead of crashing the sign-in', () async {
    await SecureStore.instance.write(LocalAuthService.accountsKey, 'not json');

    final UpgradeResult result = await upgrade.storageScopeFor(_server);

    expect(result.storageScope, 'user-42');
    expect(result.outcome, UpgradeOutcome.none);
  });
}
