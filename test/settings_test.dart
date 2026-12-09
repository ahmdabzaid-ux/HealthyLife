import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_locale.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/reminders/notification_preferences.dart';
import 'package:healthylife/services/reminders/reminder_coordinator.dart';
import 'package:healthylife/services/reminders/reminder_scheduler.dart';
import 'package:healthylife/services/settings/unit_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

/// Records what the app asked the OS to schedule.
class FakeScheduler implements ReminderScheduler {
  final List<List<DailyReminder>> calls = <List<DailyReminder>>[];

  List<DailyReminder> get last =>
      calls.isEmpty ? <DailyReminder>[] : calls.last;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> replaceAll(List<DailyReminder> reminders) async {
    calls.add(List<DailyReminder>.of(reminders));
  }

  @override
  Future<void> cancelAll() async {
    calls.add(<DailyReminder>[]);
  }

  @override
  bool get isAvailable => true;
}

void main() {
  late FakeScheduler scheduler;

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    scheduler = FakeScheduler();
    ReminderScheduler.instance = scheduler;
    AccountScope.set(null);
    AppLocale.current.value = const Locale('en');
  });

  tearDown(() {
    ReminderScheduler.instance = LocalReminderScheduler();
    AccountScope.set(null);
  });

  group('notification switches', () {
    test('each account keeps its own switches', () async {
      AccountScope.set('acc-a');
      await NotificationPreferences.setGeneral(false);
      await NotificationPreferences.setSound(false);

      AccountScope.set('acc-b');
      final other = await NotificationPreferences.load();
      expect(other.generalEnabled, isTrue);
      expect(other.soundEnabled, isTrue);

      AccountScope.set('acc-a');
      final mine = await NotificationPreferences.load();
      expect(mine.generalEnabled, isFalse);
      expect(mine.soundEnabled, isFalse);
    });

    test('deleting an account removes its switches', () async {
      AccountScope.set('acc-a');
      await NotificationPreferences.setGeneral(false);
      await UnitPreferences.setMetric(false);

      await AccountScope.deleteAccountData('acc-a');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where((k) => k.contains('acc-a')), isEmpty);
    });
  });

  group('language', () {
    test('each account keeps its own language', () async {
      AccountScope.set('acc-a');
      await AppLocale.set(const Locale('ar'));
      expect(AppLocale.current.value.languageCode, 'ar');

      AccountScope.set('acc-b');
      await AppLocale.load();
      expect(AppLocale.current.value.languageCode, 'en');

      AccountScope.set('acc-a');
      await AppLocale.load();
      expect(AppLocale.current.value.languageCode, 'ar');
    });

    test(
      'a signed-out choice becomes the default for the next sign-in',
      () async {
        await AppLocale.set(const Locale('ar'));
        AccountScope.set('acc-a');
        await AppLocale.load();
        expect(AppLocale.current.value.languageCode, 'ar');
      },
    );

    test('deleting an account removes its language', () async {
      AccountScope.set('acc-a');
      await AppLocale.set(const Locale('ar'));
      await AccountScope.deleteAccountData('acc-a');

      AccountScope.set('acc-a');
      await AppLocale.load();
      expect(AppLocale.current.value.languageCode, 'en');
    });
  });

  group('units', () {
    test('metric is the default and the choice sticks per account', () async {
      AccountScope.set('acc-a');
      expect((await UnitPreferences.load()).weightUnit, 'kg');

      await UnitPreferences.setMetric(false);
      final mine = await UnitPreferences.load();
      expect(mine.heightUnit, 'in');
      expect(mine.weightUnit, 'lb');

      AccountScope.set('acc-b');
      expect((await UnitPreferences.load()).weightUnit, 'kg');
    });
  });

  group('water reminders', () {
    test('Settings and the water module read the same switch', () async {
      AccountScope.set('acc-a');
      final water = LocalWaterRepository();

      expect(await water.getRemindersEnabled(), isFalse);
      await water.setRemindersEnabled(true);

      // The Settings screen shows this value for its water row.
      expect(await LocalWaterRepository().getRemindersEnabled(), isTrue);
    });

    test('a reminder is scheduled at each stored time', () async {
      AccountScope.set('acc-a');
      final water = LocalWaterRepository();
      await water.setRemindersEnabled(true);
      await water.setReminderTimes(<String>['08:30', '20:15']);

      await ReminderCoordinator.sync(waterRepository: water);

      expect(scheduler.last, hasLength(1));
      expect(scheduler.last.single.id, 'water');
      expect(scheduler.last.single.times, <String>['08:30', '20:15']);
    });

    test('turning water reminders off cancels them', () async {
      AccountScope.set('acc-a');
      final water = LocalWaterRepository();
      await water.setRemindersEnabled(false);

      await ReminderCoordinator.sync(waterRepository: water);

      expect(scheduler.last, isEmpty);
    });

    test('general off cancels everything even when water is on', () async {
      AccountScope.set('acc-a');
      final water = LocalWaterRepository();
      await water.setRemindersEnabled(true);
      await NotificationPreferences.setGeneral(false);

      await ReminderCoordinator.sync(waterRepository: water);

      expect(scheduler.last, isEmpty);
    });

    test('sound and vibration follow the switches', () async {
      AccountScope.set('acc-a');
      final water = LocalWaterRepository();
      await water.setRemindersEnabled(true);
      await NotificationPreferences.setSound(false);
      await NotificationPreferences.setVibration(true);

      await ReminderCoordinator.sync(waterRepository: water);

      expect(scheduler.last.single.playSound, isFalse);
      expect(scheduler.last.single.enableVibration, isTrue);
    });

    test('one account cannot see the other account reminders', () async {
      AccountScope.set('acc-a');
      await LocalWaterRepository().setRemindersEnabled(true);

      AccountScope.set('acc-b');
      expect(await LocalWaterRepository().getRemindersEnabled(), isFalse);
    });
  });
}
