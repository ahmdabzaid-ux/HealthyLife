import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/water_entry.dart';
import 'package:healthylife/screens/water/water_home_screen.dart';
import 'package:healthylife/services/water_repository.dart';

class _FakeWaterRepository implements WaterRepository {
  _FakeWaterRepository({
    List<WaterEntry> entries = const <WaterEntry>[],
    this.goalMl,
    this.failOnLoad = false,
  }) : _entries = List<WaterEntry>.of(entries);

  final List<WaterEntry> _entries;
  int? goalMl;
  bool failOnLoad;

  /// Every amount the screen asked to log, in order.
  final List<int> added = <int>[];

  @override
  Future<List<WaterEntry>> getEntries() async {
    if (failOnLoad) throw StateError('storage is unavailable');
    return List<WaterEntry>.of(_entries);
  }

  @override
  Future<int?> getDailyGoalMl() async => goalMl;

  @override
  Future<int?> getDailyGoalMlFor(DateTime date) async => goalMl;

  @override
  Future<void> setDailyGoalMl(int? goalMl, {DateTime? effectiveFrom}) async {
    this.goalMl = goalMl;
  }

  @override
  Future<WaterEntry> addEntry({
    required int amountMl,
    required DateTime dateTime,
  }) async {
    added.add(amountMl);
    final WaterEntry entry = WaterEntry(
      id: 'entry_${_entries.length}',
      amountMl: amountMl,
      dateTime: dateTime,
    );
    _entries.add(entry);
    return entry;
  }

  @override
  Future<void> updateEntry(WaterEntry entry) async {}

  @override
  Future<void> deleteEntry(String id) async {}

  @override
  Future<List<int>> getQuickAddAmountsMl() async => <int>[250, 500, 1000];

  @override
  Future<void> setQuickAddAmountsMl(List<int> amountsMl) async {}

  @override
  Future<bool> getRemindersEnabled() async => false;

  @override
  Future<void> setRemindersEnabled(bool enabled) async {}

  @override
  Future<List<String>> getReminderTimes() async =>
      <String>['09:00', '13:00', '18:00'];

  @override
  Future<void> setReminderTimes(List<String> times) async {}
}

WaterEntry _entry(int amountMl, DateTime at) =>
    WaterEntry(id: 'w$amountMl', amountMl: amountMl, dateTime: at);

Widget _app(WaterRepository repository) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: WaterHomeScreen(repository: repository),
);

/// The ring caption, as the screen draws it.
String _caption(String value) => '\u2066$value\u2069';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime today = DateTime.now();
  final DateTime yesterday = DateTime(
    today.year,
    today.month,
    today.day - 1,
  );

  testWidgets('the day total and the goal are shown', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository(
      entries: <WaterEntry>[
        _entry(250, today),
        _entry(500, today),
      ],
      goalMl: 2000,
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text(_caption('0.8 / 2 L')), findsOneWidget);
    expect(find.text(_caption('38%')), findsOneWidget);
  });

  testWidgets('a quick add logs the amount and moves the ring', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository(
      entries: <WaterEntry>[_entry(250, today)],
      goalMl: 2000,
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text(_caption('0.3 / 2 L')), findsOneWidget);

    await tester.tap(find.text(_caption('250 ml')));
    await tester.pumpAndSettle();

    expect(repository.added, <int>[250]);
    expect(find.text(_caption('0.5 / 2 L')), findsOneWidget);
    expect(find.text(_caption('25%')), findsOneWidget);
  });

  testWidgets('a drink logged on another day is not counted today', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository(
      entries: <WaterEntry>[
        _entry(250, today),
        _entry(1500, yesterday),
      ],
      goalMl: 2000,
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text(_caption('0.3 / 2 L')), findsOneWidget);
  });

  testWidgets('with no goal the ring shows a dash and no percentage', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository(
      entries: <WaterEntry>[_entry(250, today)],
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text(_caption('0.3 / — L')), findsOneWidget);
    // The dash is drawn without the isolate marks; the numbers carry them.
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('a failed read shows the retry state, and retrying loads', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository(
      entries: <WaterEntry>[_entry(500, today)],
      goalMl: 2000,
      failOnLoad: true,
    );

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    // The ring is not drawn at all while the read failed.
    expect(find.text(_caption('0.5 / 2 L')), findsNothing);

    repository.failOnLoad = false;
    final Finder retry = find.text('Try again');
    expect(retry, findsOneWidget);

    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(find.text(_caption('0.5 / 2 L')), findsOneWidget);
  });
}
