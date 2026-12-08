import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/reminders/reminder_scheduler.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The real scheduler needs the notification plugin, which tests do not have.
class _NoopScheduler implements ReminderScheduler {
  @override
  Future<void> init() async {}

  @override
  Future<void> replaceAll(List<DailyReminder> reminders) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  bool get isAvailable => true;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SecureStore.instance = InMemorySecureStore();
    ReminderScheduler.instance = _NoopScheduler();
    AccountScope.set(null);
  });

  tearDown(() {
    ReminderScheduler.instance = LocalReminderScheduler();
    SecureStore.instance = const PlatformSecureStore();
    AccountScope.set(null);
  });

  test(
    'a paused sign-in says it is paused instead of blaming the password',
    () async {
      final service = LocalAuthService(iterations: 1000);
      final signUp = await service.signUp(
        firstName: 'Ahmed',
        lastName: 'Test',
        email: 'ahmed@example.com',
        phoneNumber: '+201000000000',
        dateOfBirth: '2000-01-01',
        password: 'Str0ngPass!',
      );
      expect(signUp.ok, isTrue);

      for (var attempt = 0; attempt < 5; attempt++) {
        final result = await service.signIn(
          email: 'ahmed@example.com',
          password: 'wrong-password',
          rememberMe: false,
        );
        expect(result.error, AuthError.invalidCredentials);
      }

      final paused = await service.signIn(
        email: 'ahmed@example.com',
        password: 'Str0ngPass!',
        rememberMe: false,
      );

      // The right password is refused too, so the pause is the reason the
      // sign-in did not run, not the password.
      expect(paused.ok, isFalse);
      expect(paused.error, AuthError.tooManyAttempts);
    },
  );

  test('a fresh service has no pause and no session issue', () {
    final service = LocalAuthService(iterations: 1000);

    expect(service.pauseRemaining, Duration.zero);
    expect(service.lastSessionIssue, isNull);
  });
}
