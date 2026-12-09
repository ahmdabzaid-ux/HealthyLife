import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/screens/sleep/sleep_support_screens.dart';
import 'package:healthylife/services/sleep_repository.dart';

class _FakeSleepRepository implements SleepRepository {
  _FakeSleepRepository(this.records);

  final List<SleepRecord> records;
  final List<String> deleted = <String>[];
  bool failOnDelete = false;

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
  }) async => records.first;

  @override
  Future<void> updateRecord(SleepRecord record) async {}

  @override
  Future<void> deleteRecord(String id) async {
    if (failOnDelete) throw StateError('could not delete');
    deleted.add(id);
    records.removeWhere((SleepRecord record) => record.id == id);
  }

  @override
  Future<int> getSleepGoalMinutes() async => 8 * 60;

  @override
  Future<bool> hasCustomSleepGoal() async => false;

  @override
  Future<void> saveSleepGoalMinutes(int minutes) async {}
}

SleepRecord _record({String notes = ''}) => SleepRecord(
  id: 'sleep_1',
  startAt: DateTime(2026, 12, 5, 23),
  wakeUpAt: DateTime(2026, 12, 6, 7),
  quality: SleepQuality.excellent,
  notes: notes,
  createdAt: DateTime(2026, 12, 6, 7),
  updatedAt: DateTime(2026, 12, 6, 7),
);

Widget _app(SleepRecordDetailsScreen screen) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: screen,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a record shows its bedtime, wake-up, length and quality', (
    WidgetTester tester,
  ) async {
    final _FakeSleepRepository repository = _FakeSleepRepository(
      <SleepRecord>[_record()],
    );

    await tester.pumpWidget(
      _app(
        SleepRecordDetailsScreen(
          repository: repository,
          record: _record(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bedtime'), findsOneWidget);
    expect(find.text('Wake Up Time'), findsOneWidget);
    expect(find.text('Sleep Duration'), findsOneWidget);
    expect(find.text('8h'), findsWidgets);
    expect(find.text('Sleep Quality'), findsOneWidget);
    expect(find.text('Notes'), findsNothing);
  });

  testWidgets('notes appear only when the record has them', (
    WidgetTester tester,
  ) async {
    final _FakeSleepRepository repository = _FakeSleepRepository(
      <SleepRecord>[_record(notes: 'نوم هادئ')],
    );

    await tester.pumpWidget(
      _app(
        SleepRecordDetailsScreen(
          repository: repository,
          record: _record(notes: 'نوم هادئ'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('نوم هادئ'), findsOneWidget);
  });

  testWidgets('deleting asks first, then removes the record', (
    WidgetTester tester,
  ) async {
    final SleepRecord record = _record();
    final _FakeSleepRepository repository = _FakeSleepRepository(
      <SleepRecord>[record],
    );

    await tester.pumpWidget(
      _app(SleepRecordDetailsScreen(repository: repository, record: record)),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    // Nothing is deleted until the confirmation is accepted.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(repository.deleted, isEmpty);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.deleted, <String>['sleep_1']);
  });

  testWidgets('a failed delete says so instead of pretending', (
    WidgetTester tester,
  ) async {
    final SleepRecord record = _record();
    final _FakeSleepRepository repository = _FakeSleepRepository(
      <SleepRecord>[record],
    )..failOnDelete = true;

    await tester.pumpWidget(
      _app(SleepRecordDetailsScreen(repository: repository, record: record)),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(repository.deleted, isEmpty);
  });
}
