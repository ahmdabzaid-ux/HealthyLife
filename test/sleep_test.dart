import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/screens/sleep/sleep_home_screen.dart';
import 'package:healthylife/screens/sleep/sleep_ui.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
import 'package:healthylife/services/sleep_repository.dart';

class FakeSleepRepository implements SleepRepository {
  FakeSleepRepository({List<SleepRecord> records = const <SleepRecord>[]})
    : _records = List<SleepRecord>.from(records);

  final List<SleepRecord> _records;

  @override
  Future<List<SleepRecord>> getRecords() async => List<SleepRecord>.from(
    _records,
  )..sort((SleepRecord a, SleepRecord b) => b.startAt.compareTo(a.startAt));

  @override
  Future<List<SleepRecord>> getRecordsForDate(DateTime sleepDate) async =>
      _records.where((SleepRecord record) {
        final DateTime wake = sleepDateOnly(record.wakeUpAt);
        final DateTime day = sleepDateOnly(sleepDate);
        return wake == day;
      }).toList();

  @override
  Future<SleepRecord?> getRecordById(String id) async {
    for (final SleepRecord record in _records) {
      if (record.id == id) return record;
    }
    return null;
  }

  @override
  Future<SleepRecord> addRecord({
    required DateTime startAt,
    required DateTime wakeUpAt,
    required SleepQuality quality,
    required String notes,
  }) async => throw UnimplementedError();

  @override
  Future<void> updateRecord(SleepRecord record) async {}

  @override
  Future<void> deleteRecord(String id) async {}

  @override
  Future<int> getSleepGoalMinutes() async => 8 * 60;

  @override
  Future<bool> hasCustomSleepGoal() async => false;

  @override
  Future<void> saveSleepGoalMinutes(int minutes) async {}
}

SleepRecord recordAt({
  required String id,
  required DateTime wakeUpAt,
  int durationMinutes = 8 * 60,
  SleepQuality quality = SleepQuality.good,
}) {
  return SleepRecord(
    id: id,
    startAt: wakeUpAt.subtract(Duration(minutes: durationMinutes)),
    wakeUpAt: wakeUpAt,
    quality: quality,
    notes: '',
    createdAt: wakeUpAt,
    updatedAt: wakeUpAt,
  );
}

Widget localizedApp(Widget child, String languageCode) => MaterialApp(
  locale: Locale(languageCode),
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: child,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sleepWallClockMinutes', () {
    test('counts clock time from bedtime to wake-up', () {
      expect(
        sleepWallClockMinutes(
          DateTime(2026, 12, 5, 23),
          DateTime(2026, 12, 6, 7),
        ),
        8 * 60,
      );
      expect(
        sleepWallClockMinutes(
          DateTime(2026, 12, 6, 1),
          DateTime(2026, 12, 6, 7),
        ),
        6 * 60,
      );
      expect(
        sleepWallClockMinutes(
          DateTime(2026, 12, 5, 22, 45),
          DateTime(2026, 12, 6, 7),
        ),
        8 * 60 + 15,
      );
    });

    test('keeps a night at its clock length when the clocks move', () {
      // On the spring-forward night the elapsed time is shorter than the clock
      // time; the record should still read 8 hours.
      final DateTime start = DateTime(2027, 4, 29, 23);
      final DateTime end = DateTime(2027, 4, 30, 7);
      expect(sleepWallClockMinutes(start, end), 8 * 60);
    });
  });

  group('LocalSleepRepository', () {
    setUp(() {
    SecureStore.instance = InMemorySecureStore();
      SharedPreferences.setMockInitialValues(<String, Object>{});
      PrefsCache.clear();
    });

    test('keeps every record when several are saved at once', () async {
      final LocalSleepRepository repository = LocalSleepRepository();
      final DateTime now = DateTime.now();

      await Future.wait(<Future<void>>[
        for (int index = 0; index < 4; index++)
          repository.addRecord(
            startAt: now.subtract(Duration(days: index, hours: 8)),
            wakeUpAt: now.subtract(Duration(days: index, hours: 1)),
            quality: SleepQuality.good,
            notes: '',
          ),
      ]);

      expect((await repository.getRecords()).length, 4);
    });

    test(
      'does not bring back a deleted record when a save runs at once',
      () async {
        final LocalSleepRepository repository = LocalSleepRepository();
        final DateTime now = DateTime.now();
        final SleepRecord first = await repository.addRecord(
          startAt: now.subtract(const Duration(hours: 8)),
          wakeUpAt: now.subtract(const Duration(hours: 1)),
          quality: SleepQuality.good,
          notes: '',
        );
        final SleepRecord second = await repository.addRecord(
          startAt: now.subtract(const Duration(days: 1, hours: 8)),
          wakeUpAt: now.subtract(const Duration(days: 1, hours: 1)),
          quality: SleepQuality.fair,
          notes: '',
        );

        await Future.wait(<Future<void>>[
          repository.deleteRecord(first.id),
          repository.updateRecord(
            SleepRecord(
              id: second.id,
              startAt: second.startAt,
              wakeUpAt: second.wakeUpAt,
              quality: SleepQuality.excellent,
              notes: 'edited',
              createdAt: second.createdAt,
              updatedAt: DateTime.now(),
            ),
          ),
        ]);

        final List<SleepRecord> records = await repository.getRecords();
        expect(records.length, 1);
        expect(records.single.id, second.id);
        expect(records.single.quality, SleepQuality.excellent);
      },
    );

    test('rejects a wake-up time in the future', () async {
      final LocalSleepRepository repository = LocalSleepRepository();
      final DateTime now = DateTime.now();

      expect(
        () => repository.addRecord(
          startAt: now.subtract(const Duration(hours: 1)),
          wakeUpAt: now.add(const Duration(hours: 1)),
          quality: SleepQuality.good,
          notes: '',
        ),
        throwsArgumentError,
      );
    });
  });

  group('localized sleep text', () {
    testWidgets('Arabic durations and record counts use Arabic wording', (
      WidgetTester tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        localizedApp(
          Builder(
            builder: (BuildContext builderContext) {
              context = builderContext;
              return const SizedBox();
            },
          ),
          'ar',
        ),
      );

      expect(sleepLocalizedDuration(context, 8 * 60), '8 ساعات');
      expect(sleepLocalizedDuration(context, 7 * 60 + 30), '7 ساعات و30 دقيقة');
      expect(sleepLocalizedDuration(context, 60), 'ساعة واحدة');
      expect(sleepLocalizedDuration(context, 2 * 60), 'ساعتان');
      expect(sleepLocalizedDuration(context, 45), '45 دقيقة');
      expect(sleepLocalizedDurationShort(context, 7 * 60 + 30), '7 س 30 د');

      expect(sleepLocalizedRecordCount(context, 0), 'لا توجد سجلات محفوظة');
      expect(sleepLocalizedRecordCount(context, 1), 'سجل واحد محفوظ');
      expect(sleepLocalizedRecordCount(context, 3), '3 سجلات محفوظة');
      expect(sleepLocalizedRecordCount(context, 15), '15 سجلًا محفوظًا');
    });

    testWidgets('English keeps the short form', (WidgetTester tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        localizedApp(
          Builder(
            builder: (BuildContext builderContext) {
              context = builderContext;
              return const SizedBox();
            },
          ),
          'en',
        ),
      );

      expect(sleepLocalizedDuration(context, 7 * 60 + 30), '7h 30m');
      expect(sleepLocalizedDuration(context, 8 * 60), '8h');
      expect(sleepLocalizedRecordCount(context, 1), '1 saved record');
      expect(sleepLocalizedRecordCount(context, 3), '3 saved records');
    });

    testWidgets('Arabic sleep home shows Arabic times, not AM/PM', (
      WidgetTester tester,
    ) async {
      final DateTime today = sleepDateOnly(DateTime.now());
      final SleepRecord lastNight = recordAt(
        id: 'a',
        wakeUpAt: DateTime(today.year, today.month, today.day, 7),
        durationMinutes: 7 * 60 + 30,
      );
      final SleepRecord twoNightsAgo = recordAt(
        id: 'b',
        wakeUpAt: DateTime(today.year, today.month, today.day - 2, 7),
      );

      await tester.pumpWidget(
        localizedApp(
          SleepHomeScreen(
            repository: FakeSleepRepository(
              records: <SleepRecord>[lastNight, twoNightsAgo],
            ),
          ),
          'ar',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('AM'), findsNothing);
      expect(find.textContaining('PM'), findsNothing);
      expect(find.text('7 س 30 د'), findsOneWidget);
      expect(find.text('8 ساعات'), findsOneWidget);
      expect(find.text('سجلان محفوظان'), findsOneWidget);
      expect(find.text('نومك الأخير'), findsOneWidget);
    });

    testWidgets('an older latest record is not called last night', (
      WidgetTester tester,
    ) async {
      final DateTime today = sleepDateOnly(DateTime.now());
      final SleepRecord older = recordAt(
        id: 'a',
        wakeUpAt: DateTime(today.year, today.month, today.day - 5, 7),
      );

      await tester.pumpWidget(
        localizedApp(
          SleepHomeScreen(
            repository: FakeSleepRepository(records: <SleepRecord>[older]),
          ),
          'en',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Latest Sleep Record'), findsOneWidget);
      expect(find.text("Last Night's Sleep"), findsNothing);
    });
  });
}
