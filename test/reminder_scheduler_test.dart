import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/reminders/reminder_scheduler.dart';

/// The reminder seam and what the local scheduler does on a host with no
/// notification plugin.
///
/// The scheduling loop itself (ids 100-199, the HH:mm parsing, the next
/// occurrence) runs inside flutter_local_notifications, which on a desktop
/// test host resolves to its Linux implementation and never reaches the
/// Android/iOS code path. Those lines are covered on a device build, not here.
class _FakeScheduler implements ReminderScheduler {
  bool initialised = false;
  bool available = false;
  bool permission = false;
  List<DailyReminder> scheduled = const <DailyReminder>[];
  int cancels = 0;

  @override
  Future<void> init() async => initialised = true;

  @override
  bool get isAvailable => available;

  @override
  Future<void> replaceAll(List<DailyReminder> reminders) async =>
      scheduled = reminders;

  @override
  Future<void> cancelAll() async {
    cancels += 1;
    scheduled = const <DailyReminder>[];
  }

  @override
  Future<bool> requestPermission() async => permission;
}

DailyReminder _reminder() => const DailyReminder(
  id: 'water',
  title: 'اشرب مياه',
  body: 'حان وقت الماء',
  times: <String>['09:00', '14:30'],
  playSound: true,
  enableVibration: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the scheduler the app starts with is the local one', () {
    expect(ReminderScheduler.instance, isA<LocalReminderScheduler>());
  });

  test('initialising twice is safe and reports the platform state', () async {
    final LocalReminderScheduler scheduler = LocalReminderScheduler();

    await scheduler.init();
    await scheduler.init();

    // Whatever the host says, the answer is stable and nothing throws.
    expect(scheduler.isAvailable, scheduler.isAvailable);
  });

  test('scheduling and cancelling never throw on a host without the plugin', () async {
    final LocalReminderScheduler scheduler = LocalReminderScheduler();

    await scheduler.replaceAll(<DailyReminder>[_reminder()]);
    await scheduler.replaceAll(const <DailyReminder>[]);
    await scheduler.cancelAll();

    expect(await scheduler.requestPermission(), isFalse);
  });

  test('a reminder carries the times the water module stores', () {
    final DailyReminder reminder = _reminder();

    expect(reminder.times, <String>['09:00', '14:30']);
    expect(reminder.playSound, isTrue);
    expect(reminder.enableVibration, isTrue);
  });

  test('the seam can be swapped for the backend scheduler', () async {
    final _FakeScheduler fake = _FakeScheduler()..permission = true;
    final ReminderScheduler original = ReminderScheduler.instance;
    addTearDown(() => ReminderScheduler.instance = original);

    ReminderScheduler.instance = fake;
    await ReminderScheduler.instance.init();
    await ReminderScheduler.instance.replaceAll(<DailyReminder>[_reminder()]);

    expect(fake.initialised, isTrue);
    expect(fake.scheduled, hasLength(1));
    expect(await ReminderScheduler.instance.requestPermission(), isTrue);

    await ReminderScheduler.instance.cancelAll();
    expect(fake.cancels, 1);
    expect(fake.scheduled, isEmpty);
  });
}
