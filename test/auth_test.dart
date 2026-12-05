import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/auth/password_hasher.dart';
import 'package:healthylife/services/auth_service.dart';

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
  });

  test('SHA-256 matches the published vector for "abc"', () {
    expect(
      _hex(PasswordHasher.sha256(utf8.encode('abc'))),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
  });

  test('PBKDF2-HMAC-SHA256 matches the published vector', () {
    final derived = PasswordHasher.pbkdf2(
      utf8.encode('password'),
      utf8.encode('salt'),
      1,
      32,
    );
    expect(
      _hex(derived),
      '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
    );
  });

  test('password hashes are salted and verifiable', () {
    final salt = PasswordHasher.newSalt();
    final hash = PasswordHasher.hash('Secret123!', salt);
    expect(PasswordHasher.verify('Secret123!', salt, hash), isTrue);
    expect(PasswordHasher.verify('secret123!', salt, hash), isFalse);
    final otherSalt = PasswordHasher.newSalt();
    expect(PasswordHasher.hash('Secret123!', otherSalt), isNot(hash));
  });

  test('sign up then sign in with the right and wrong password', () async {
    final auth = LocalAuthService();
    final created = await auth.signUp(
      firstName: 'Ahmed',
      lastName: 'Abouzeid',
      email: 'ahmed@example.com',
      phoneNumber: '+20 100 123 4567',
      dateOfBirth: '06/05/2004',
      password: 'Secret123!',
    );
    expect(created.ok, isTrue);
    expect(created.account!.passwordHash, isNot(contains('Secret123!')));
    await auth.signOut();

    final wrong = await auth.signIn(
      email: 'ahmed@example.com',
      password: 'Secret123?',
      rememberMe: false,
    );
    expect(wrong.ok, isFalse);
    expect(wrong.error, AuthError.invalidCredentials);

    final unknown = await auth.signIn(
      email: 'nobody@example.com',
      password: 'Secret123!',
      rememberMe: false,
    );
    expect(unknown.ok, isFalse);

    final right = await auth.signIn(
      email: 'AHMED@example.com ',
      password: 'Secret123!',
      rememberMe: true,
    );
    expect(right.ok, isTrue);
  });

  test('a duplicate email is rejected', () async {
    final auth = LocalAuthService();
    await auth.signUp(
      firstName: 'A',
      lastName: 'B',
      email: 'dup@example.com',
      phoneNumber: '01012345678',
      dateOfBirth: '01/01/2000',
      password: 'Secret123!',
    );
    final second = await auth.signUp(
      firstName: 'C',
      lastName: 'D',
      email: 'DUP@example.com',
      phoneNumber: '01012345678',
      dateOfBirth: '01/01/2000',
      password: 'Secret123!',
    );
    expect(second.ok, isFalse);
    expect(second.error, AuthError.emailExists);
  });

  test(
    'remember me keeps the session, leaving it unchecked does not',
    () async {
      final auth = LocalAuthService();
      await auth.signUp(
        firstName: 'A',
        lastName: 'B',
        email: 'session@example.com',
        phoneNumber: '01012345678',
        dateOfBirth: '01/01/2000',
        password: 'Secret123!',
      );
      await auth.signOut();
      expect(await LocalAuthService().restoreSession(), isNull);

      await auth.signIn(
        email: 'session@example.com',
        password: 'Secret123!',
        rememberMe: true,
      );
      final restored = await LocalAuthService().restoreSession();
      expect(restored, isNotNull);
      expect(restored!.email, 'session@example.com');
    },
  );

  test(
    'health data is stored per account and deleting one keeps the other',
    () async {
      final auth = LocalAuthService();
      final first = await auth.signUp(
        firstName: 'A',
        lastName: 'B',
        email: 'first@example.com',
        phoneNumber: '01012345678',
        dateOfBirth: '01/01/2000',
        password: 'Secret123!',
      );
      final firstId = first.account!.id;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AccountScope.key('healthylife.water.entries.v1'),
        'first-data',
      );
      await auth.signOut();

      final second = await auth.signUp(
        firstName: 'C',
        lastName: 'D',
        email: 'second@example.com',
        phoneNumber: '01012345678',
        dateOfBirth: '01/01/2000',
        password: 'Secret123!',
      );
      final secondId = second.account!.id;
      expect(
        prefs.getString(AccountScope.key('healthylife.water.entries.v1')),
        isNull,
      );
      await prefs.setString(
        AccountScope.key('healthylife.water.entries.v1'),
        'second-data',
      );

      await auth.signIn(
        email: 'first@example.com',
        password: 'Secret123!',
        rememberMe: false,
      );
      expect(
        prefs.getString(AccountScope.key('healthylife.water.entries.v1')),
        'first-data',
      );

      final deleted = await auth.deleteCurrentAccount();
      expect(deleted, isTrue);
      expect(prefs.getString('healthylife.water.entries.v1@$firstId'), isNull);
      expect(
        prefs.getString('healthylife.water.entries.v1@$secondId'),
        'second-data',
      );
      expect(AccountScope.accountId, isNull);
    },
  );

  test('changing the password updates the stored account', () async {
    final auth = LocalAuthService();
    await auth.signUp(
      firstName: 'A',
      lastName: 'B',
      email: 'change@example.com',
      phoneNumber: '01012345678',
      dateOfBirth: '01/01/2000',
      password: 'Secret123!',
    );

    expect(
      await auth.changePassword(
        currentPassword: 'WrongPass1!',
        newPassword: 'Another123!',
      ),
      isFalse,
    );
    expect(
      await auth.changePassword(
        currentPassword: 'Secret123!',
        newPassword: 'Another123!',
      ),
      isTrue,
    );

    await auth.signOut();
    expect(
      (await auth.signIn(
        email: 'change@example.com',
        password: 'Secret123!',
        rememberMe: false,
      )).ok,
      isFalse,
    );
    expect(
      (await auth.signIn(
        email: 'change@example.com',
        password: 'Another123!',
        rememberMe: false,
      )).ok,
      isTrue,
    );
  });
}
