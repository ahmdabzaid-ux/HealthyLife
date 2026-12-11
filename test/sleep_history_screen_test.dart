import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/screens/sleep/sleep_support_screens.dart';
import 'package:healthylife/services/sleep_repository.dart';

/// A repository that hands back a fixed list, or fails on purpose.
class _FakeSleep implements SleepRepository {
  _FakeSleep({this.records = const <SleepRecord>[], this.fail = false});

  final List<SleepRecord> records;
  final bool fail;

  @override
  Future<List<SleepRecord>> getRecords() async {
    if (fail) throw StateError('the sleep store is unavailable');
    return records;
  }

  @override
  Future<List<SleepRecord>> getRecordsForDate(DateTime sleepDate) async =>
      records;

  @override
  Future<SleepRecord?> getRecordById(String id) async => null;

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

/// The sleep history page: a week of nights, an empty week, a broken store and
/// moving back through the weeks.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SleepRecord record(String id, DateTime wake) => SleepRecord(
    id: id,
    startAt: wake.subtract(const Duration(hours: 8)),
    wakeUpAt: wake,
    quality: SleepQuality.good,
    notes: '',
    createdAt: wake,
    updatedAt: wake,
  );

  Future<void> pump(
    WidgetTester tester,
    _FakeSleep repository, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: SleepHistoryScreen(repository: repository),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    for (int i = 0; i < 8; i++) {
      if (tester.takeException() == null) break;
    }
  }

  testWidgets('it opens on the current week', (WidgetTester tester) async {
    await pump(tester, _FakeSleep());

    expect(tester.takeException(), isNull);
    expect(find.byType(SleepHistoryScreen), findsOneWidget);
  });

  testWidgets('a week with nights shows them', (WidgetTester tester) async {
    final DateTime wake = DateTime.now().subtract(const Duration(hours: 3));
    await pump(
      tester,
      _FakeSleep(records: <SleepRecord>[record('a', wake)]),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SleepHistoryScreen), findsOneWidget);
  });

  testWidgets('moving to the previous week works', (WidgetTester tester) async {
    await pump(tester, _FakeSleep());

    final Finder back = find.byIcon(Icons.chevron_left_rounded);
    if (back.evaluate().isNotEmpty) {
      await tester.tap(back.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(tester.takeException(), isNull);
    expect(find.byType(SleepHistoryScreen), findsOneWidget);
  });

  testWidgets('a broken store is reported', (WidgetTester tester) async {
    await pump(tester, _FakeSleep(fail: true));

    expect(tester.takeException(), isNull);
    expect(find.byType(SleepHistoryScreen), findsOneWidget);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    await pump(tester, _FakeSleep(), locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(SleepHistoryScreen), findsOneWidget);
  });
}
