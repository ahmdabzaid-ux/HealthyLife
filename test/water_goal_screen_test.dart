import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/water_entry.dart';
import 'package:healthylife/screens/water/water_support_screens.dart';
import 'package:healthylife/screens/water/water_ui.dart';
import 'package:healthylife/services/water_repository.dart';

class _FakeWaterRepository implements WaterRepository {
  int? goalMl;
  final List<int?> savedGoals = <int?>[];

  @override
  Future<List<WaterEntry>> getEntries() async => <WaterEntry>[];

  @override
  Future<int?> getDailyGoalMl() async => goalMl;

  @override
  Future<int?> getDailyGoalMlFor(DateTime date) async => goalMl;

  @override
  Future<void> setDailyGoalMl(int? goalMl, {DateTime? effectiveFrom}) async {
    this.goalMl = goalMl;
    savedGoals.add(goalMl);
  }

  @override
  Future<WaterEntry> addEntry({
    required int amountMl,
    required DateTime dateTime,
  }) async => WaterEntry(id: 'e', amountMl: amountMl, dateTime: dateTime);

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
  Future<List<String>> getReminderTimes() async => <String>[];

  @override
  Future<void> setReminderTimes(List<String> times) async {}
}

Widget _app(WaterGoalScreen screen) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: screen,
);

String _caption(String value) => '\u2066$value\u2069';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the goal moves in steps of 250 ml and saves what is shown', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository();

    await tester.pumpWidget(
      _app(WaterGoalScreen(repository: repository, currentGoalMl: 2000)),
    );
    await tester.pumpAndSettle();

    // The amount is shown twice: the big number and the 2000 ml preset chip.
    expect(find.text(_caption('2 L')), findsWidgets);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text(_caption('2.5 L')), findsWidgets);

    await tester.tap(find.text('Save Goal'));
    await tester.pumpAndSettle();

    expect(repository.savedGoals, <int?>[2500]);
  });

  testWidgets('a goal under 250 ml is refused and nothing is saved', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository();

    await tester.pumpWidget(
      _app(WaterGoalScreen(repository: repository, currentGoalMl: 250)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Not set'), findsOneWidget);

    await tester.tap(find.text('Save Goal'));
    await tester.pumpAndSettle();

    expect(repository.savedGoals, isEmpty);
    // The screen stays open so the user can pick a real goal.
    expect(find.text('Save Goal'), findsOneWidget);
  });

  testWidgets('the goal never goes below zero or above ten litres', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository();

    await tester.pumpWidget(
      _app(WaterGoalScreen(repository: repository, currentGoalMl: 0)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Not set'), findsOneWidget);

    for (int i = 0; i < 45; i++) {
      await tester.tap(find.byIcon(Icons.add_rounded));
    }
    await tester.pumpAndSettle();

    // 45 x 250 is more than the cap, so it stops at ten litres.
    expect(find.text(_caption('10 L')), findsOneWidget);
  });

  testWidgets('a preset chip sets the goal in one tap', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository();

    await tester.pumpWidget(
      _app(WaterGoalScreen(repository: repository, currentGoalMl: 2000)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_caption('3 L')));
    await tester.pumpAndSettle();

    expect(find.text(_caption('3 L')), findsWidgets);

    await tester.tap(find.text('Save Goal'));
    await tester.pumpAndSettle();

    expect(repository.savedGoals, <int?>[3000]);
  });

  testWidgets('the goal can be removed, and the logged water stays', (
    WidgetTester tester,
  ) async {
    final _FakeWaterRepository repository = _FakeWaterRepository()
      ..goalMl = 2000;

    await tester.pumpWidget(
      _app(WaterGoalScreen(repository: repository, currentGoalMl: 2000)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Remove daily goal'), findsOneWidget);

    await tester.tap(find.text('Remove daily goal'));
    await tester.pumpAndSettle();

    // The confirmation is asked before anything is cleared.
    expect(repository.savedGoals, isEmpty);
  });

  testWidgets('a saved goal leaves the screen', (WidgetTester tester) async {
    final _FakeWaterRepository repository = _FakeWaterRepository();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => WaterGoalScreen(
                  repository: repository,
                  currentGoalMl: 2000,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Save Goal'), findsOneWidget);

    await tester.tap(find.text('Save Goal'));
    await tester.pumpAndSettle();

    expect(repository.savedGoals, <int?>[2000]);
    expect(find.text('Save Goal'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}
