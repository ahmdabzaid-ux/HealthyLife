import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/screens/sleep/sleep_support_screens.dart';
import 'package:healthylife/services/sleep_repository.dart';

class _FakeSleepRepository implements SleepRepository {
  _FakeSleepRepository({List<SleepRecord> records = const <SleepRecord>[]})
    : records = List<SleepRecord>.of(records);

  final List<SleepRecord> records;
  final List<SleepRecord> added = <SleepRecord>[];
  final List<SleepRecord> updated = <SleepRecord>[];

  @override
  Future<List<SleepRecord>> getRecords() async => List<SleepRecord>.of(records);

  @override
  Future<List<SleepRecord>> getRecordsForDate(DateTime sleepDate) async =>
      <SleepRecord>[];

  @override
  Future<SleepRecord?> getRecordById(String id) async {
    for (final SleepRecord record in records) {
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
  }) async {
    final SleepRecord record = SleepRecord(
      id: 'added_${added.length}',
      startAt: startAt,
      wakeUpAt: wakeUpAt,
      quality: quality,
      notes: notes,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    added.add(record);
    records.add(record);
    return record;
  }

  @override
  Future<void> updateRecord(SleepRecord record) async {
    updated.add(record);
  }

  @override
  Future<void> deleteRecord(String id) async {}

  @override
  Future<int> getSleepGoalMinutes() async => 8 * 60;

  @override
  Future<bool> hasCustomSleepGoal() async => false;

  @override
  Future<void> saveSleepGoalMinutes(int minutes) async {}
}

SleepRecord _record() => SleepRecord(
  id: 'sleep_1',
  startAt: DateTime(2026, 12, 5, 23),
  wakeUpAt: DateTime(2026, 12, 6, 7),
  quality: SleepQuality.good,
  notes: 'نوم هادئ',
  createdAt: DateTime(2026, 12, 6, 7),
  updatedAt: DateTime(2026, 12, 6, 7),
);

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: child,
);

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('saving without both times is refused with a message', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final _FakeSleepRepository repository = _FakeSleepRepository();

    await tester.pumpWidget(
      _app(SleepLogScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Sleep'));
    await tester.pumpAndSettle();

    expect(
      find.text('Please select both bedtime and wake-up time.'),
      findsOneWidget,
    );
    expect(repository.added, isEmpty);
  });

  testWidgets('editing a record keeps its times and saves the change', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final SleepRecord record = _record();
    final _FakeSleepRepository repository = _FakeSleepRepository(
      records: <SleepRecord>[record],
    );

    await tester.pumpWidget(
      _app(SleepLogScreen(repository: repository, record: record)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.text('نوم هادئ'), findsOneWidget);

    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(repository.added, isEmpty);
    expect(repository.updated.length, 1);
    expect(repository.updated.single.id, 'sleep_1');
    expect(repository.updated.single.startAt, record.startAt);
    expect(repository.updated.single.wakeUpAt, record.wakeUpAt);
    expect(repository.updated.single.durationMinutes, 8 * 60);
  });
}
