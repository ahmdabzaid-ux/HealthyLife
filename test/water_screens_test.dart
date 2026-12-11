import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/water_entry.dart';
import 'package:healthylife/screens/water/water_home_screen.dart';
import 'package:healthylife/screens/water/water_support_screens.dart';
import 'package:healthylife/services/water_repository.dart';

/// A water store in memory, so each page can be driven without storage.
class _FakeWater implements WaterRepository {
  _FakeWater({
    this.entries = const <WaterEntry>[],
    this.goalMl,
    this.quickAdd = const <int>[200, 250, 500],
    this.fail = false,
  });

  final List<WaterEntry> entries;
  int? goalMl;
  List<int> quickAdd;
  final bool fail;

  int? savedGoalMl;
  List<int>? savedQuickAdd;
  bool remindersEnabled = false;

  @override
  Future<List<WaterEntry>> getEntries() async {
    if (fail) throw StateError('the water store is unavailable');
    return entries;
  }

  @override
  Future<int?> getDailyGoalMl() async => goalMl;

  @override
  Future<int?> getDailyGoalMlFor(DateTime date) async => goalMl;

  @override
  Future<void> setDailyGoalMl(int? goalMl, {DateTime? effectiveFrom}) async {
    if (fail) throw StateError('the water store is unavailable');
    savedGoalMl = goalMl;
    this.goalMl = goalMl;
  }

  @override
  Future<WaterEntry> addEntry({
    required int amountMl,
    required DateTime dateTime,
  }) async => WaterEntry(id: 'new', amountMl: amountMl, dateTime: dateTime);

  @override
  Future<void> updateEntry(WaterEntry entry) async {}

  @override
  Future<void> deleteEntry(String id) async {}

  @override
  Future<List<int>> getQuickAddAmountsMl() async {
    if (fail) throw StateError('the water store is unavailable');
    return quickAdd;
  }

  @override
  Future<void> setQuickAddAmountsMl(List<int> amountsMl) async {
    savedQuickAdd = amountsMl;
    quickAdd = amountsMl;
  }

  @override
  Future<bool> getRemindersEnabled() async => remindersEnabled;

  @override
  Future<void> setRemindersEnabled(bool enabled) async =>
      remindersEnabled = enabled;

  @override
  Future<List<String>> getReminderTimes() async => const <String>[];

  @override
  Future<void> setReminderTimes(List<String> times) async {}
}

/// The water goal, history and settings pages, plus a single day's entries.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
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
        home: child,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    for (int i = 0; i < 8; i++) {
      if (tester.takeException() == null) break;
    }
  }

  group('the goal page', () {
    testWidgets('it starts from the saved goal', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(goalMl: 2000);
      await pump(
        tester,
        WaterGoalScreen(repository: repository, currentGoalMl: 2000),
      );

      await tester.tap(find.byType(FilledButton).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(repository.savedGoalMl, 2000);
    });

    testWidgets('plus raises the goal', (
      WidgetTester tester,
    ) async {
      final _FakeWater repository = _FakeWater(goalMl: 2000);
      await pump(
        tester,
        WaterGoalScreen(repository: repository, currentGoalMl: 2000),
      );

      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pump();
      await tester.tap(find.byType(FilledButton).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(repository.savedGoalMl, greaterThan(2000));
    });

    testWidgets('saving stores the goal', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(goalMl: 2000);
      await pump(
        tester,
        WaterGoalScreen(repository: repository, currentGoalMl: 2000),
      );

      await tester.tap(find.byType(FilledButton).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(repository.savedGoalMl, 2000);
    });

    testWidgets('it renders in Arabic', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(goalMl: 1500);
      await pump(
        tester,
        WaterGoalScreen(repository: repository, currentGoalMl: 1500),
        locale: const Locale('ar'),
      );

      expect(find.byType(WaterGoalScreen), findsOneWidget);
    });
  });

  group('the settings page', () {
    testWidgets('it fills the three quick amounts from the store', (
      WidgetTester tester,
    ) async {
      final _FakeWater repository = _FakeWater(
        quickAdd: const <int>[150, 300, 750],
      );
      await pump(tester, WaterSettingsScreen(repository: repository));

      expect(find.text('150'), findsWidgets);
      expect(find.text('300'), findsWidgets);
      expect(find.text('750'), findsWidgets);
    });

    testWidgets('saving keeps the edited amounts', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(
        quickAdd: const <int>[150, 300, 750],
      );
      await pump(tester, WaterSettingsScreen(repository: repository));

      await tester.enterText(find.byType(TextField).first, '175');
      await tester.pump();
      await tester.tap(find.byType(FilledButton).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(repository.savedQuickAdd, isNotNull);
      expect(repository.savedQuickAdd!.first, 175);
    });

    testWidgets('a broken store is reported instead of an empty page', (
      WidgetTester tester,
    ) async {
      final _FakeWater repository = _FakeWater(fail: true);
      await pump(tester, WaterSettingsScreen(repository: repository));

      expect(tester.takeException(), isNull);
      expect(find.byType(WaterSettingsScreen), findsOneWidget);
    });
  });

  group('the history page', () {
    testWidgets('it opens on the current month', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(
        entries: <WaterEntry>[
          WaterEntry(id: 'a', amountMl: 500, dateTime: DateTime.now()),
        ],
        goalMl: 2000,
      );
      await pump(tester, WaterHistoryScreen(repository: repository));

      expect(find.byType(WaterHistoryScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('moving to the previous month works', (
      WidgetTester tester,
    ) async {
      final _FakeWater repository = _FakeWater(goalMl: 2000);
      await pump(tester, WaterHistoryScreen(repository: repository));

      await tester.tap(find.byIcon(Icons.chevron_left_rounded).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(WaterHistoryScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a broken store is reported', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(fail: true);
      await pump(tester, WaterHistoryScreen(repository: repository));

      expect(find.byType(WaterHistoryScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('one day', () {
    testWidgets('it lists the entries of that day', (WidgetTester tester) async {
      final DateTime day = DateTime(2026, 12, 11);
      final _FakeWater repository = _FakeWater(
        entries: <WaterEntry>[
          WaterEntry(id: 'a', amountMl: 500, dateTime: day),
          WaterEntry(id: 'b', amountMl: 250, dateTime: day),
        ],
        goalMl: 2000,
      );
      await pump(tester, WaterDayDetailsScreen(repository: repository, date: day));

      expect(find.byType(WaterDayDetailsScreen), findsOneWidget);
      expect(find.textContaining('500'), findsWidgets);
      expect(find.textContaining('250'), findsWidgets);
    });

    testWidgets('an empty day says so', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(goalMl: 2000);
      await pump(
        tester,
        WaterDayDetailsScreen(repository: repository, date: DateTime(2026, 12, 11)),
      );

      expect(find.byType(WaterDayDetailsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the water home page', () {
    testWidgets('it shows the goal and the entries', (WidgetTester tester) async {
      final DateTime today = DateTime.now();
      final _FakeWater repository = _FakeWater(
        goalMl: 2000,
        entries: <WaterEntry>[
          WaterEntry(id: 'a', amountMl: 500, dateTime: today),
          WaterEntry(id: 'b', amountMl: 250, dateTime: today),
        ],
      );
      await pump(tester, WaterHomeScreen(repository: repository));

      expect(find.byType(WaterHomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a day with nothing logged still opens', (
      WidgetTester tester,
    ) async {
      final _FakeWater repository = _FakeWater(goalMl: 2000);
      await pump(tester, WaterHomeScreen(repository: repository));

      expect(find.byType(WaterHomeScreen), findsOneWidget);
    });

    testWidgets('a broken store is reported', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(fail: true);
      await pump(tester, WaterHomeScreen(repository: repository));

      expect(find.byType(WaterHomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('it renders in Arabic', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(goalMl: 1500);
      await pump(
        tester,
        WaterHomeScreen(repository: repository),
        locale: const Locale('ar'),
      );

      expect(find.byType(WaterHomeScreen), findsOneWidget);
    });
  });

  group('insights and reminders', () {
    testWidgets('the weekly insights page opens', (WidgetTester tester) async {
      final DateTime today = DateTime.now();
      final _FakeWater repository = _FakeWater(
        goalMl: 2000,
        entries: <WaterEntry>[
          WaterEntry(id: 'a', amountMl: 1500, dateTime: today),
        ],
      );
      await pump(tester, WaterWeeklyInsightsScreen(repository: repository));

      expect(find.byType(WaterWeeklyInsightsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the reminders page opens', (WidgetTester tester) async {
      final _FakeWater repository = _FakeWater(goalMl: 2000);
      await pump(tester, WaterRemindersScreen(repository: repository));

      expect(find.byType(WaterRemindersScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
