import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/models/weight_entry.dart';
import 'package:healthylife/models/weight_goal.dart';
import 'package:healthylife/screens/progress/weight_tracking_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_weight_repository.dart';

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: child,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
  });

  tearDown(() => AccountScope.set(null));

  group('LocalWeightRepository', () {
    test('saves, edits and deletes measurements', () async {
      final repository = LocalWeightRepository();
      final first = await repository.addEntry(
        weightKg: 86.4,
        recordedAt: DateTime(2026, 11, 24, 8),
      );
      await repository.addEntry(
        weightKg: 86.0,
        recordedAt: DateTime(2026, 11, 28, 8),
      );

      var entries = await repository.getEntries();
      expect(entries.length, 2);
      // Newest first, whatever order they were saved in.
      expect(entries.first.weightKg, 86.0);

      await repository.updateEntry(
        first.copyWith(weightKg: 87.0, recordedAt: DateTime(2026, 11, 20, 8)),
      );
      entries = await repository.getEntries();
      expect(entries.last.weightKg, 87.0);
      expect(entries.last.recordedAt, DateTime(2026, 11, 20, 8));

      await repository.deleteEntry(entries.last.id);
      entries = await repository.getEntries();
      expect(entries.length, 1);
      expect(entries.single.weightKg, 86.0);
    });

    test('keeps the records after a restart', () async {
      await LocalWeightRepository().addEntry(
        weightKg: 86.4,
        recordedAt: DateTime(2026, 11, 24, 8),
      );
      // A fresh instance reads the same storage.
      final entries = await LocalWeightRepository().getEntries();
      expect(entries.single.weightKg, 86.4);
    });

    test('rejects a weight outside the plausible range', () async {
      final repository = LocalWeightRepository();
      expect(
        () => repository.addEntry(
          weightKg: 0,
          recordedAt: DateTime(2026, 11, 24, 8),
        ),
        throwsArgumentError,
      );
      expect(
        () => repository.setTargetWeightKg(1000),
        throwsArgumentError,
      );
    });

    test('stores the target weight and can clear it', () async {
      final repository = LocalWeightRepository();
      expect(await repository.getTargetWeightKg(), isNull);
      await repository.setTargetWeightKg(80);
      expect(await repository.getTargetWeightKg(), 80);
      await repository.setTargetWeightKg(null);
      expect(await repository.getTargetWeightKg(), isNull);
    });

    test('one account never sees another account records', () async {
      AccountScope.set('user-a');
      await LocalWeightRepository().addEntry(
        weightKg: 86.4,
        recordedAt: DateTime(2026, 11, 24, 8),
      );

      AccountScope.set('user-b');
      expect(await LocalWeightRepository().getEntries(), isEmpty);

      AccountScope.set('user-a');
      expect((await LocalWeightRepository().getEntries()).length, 1);

      await AccountScope.deleteAccountData('user-a');
      expect(await LocalWeightRepository().getEntries(), isEmpty);
    });
  });

  group('WeightGoalProgress', () {
    test('counts down when the goal is to lose weight', () {
      const goal = WeightGoalProgress(
        startKg: 92,
        currentKg: 86.4,
        targetKg: 80,
      );
      expect(goal.direction, WeightGoalDirection.lose);
      expect(goal.percent, 47);
      expect(goal.remainingKg, closeTo(6.4, 0.001));
      expect(goal.reachedTarget, isFalse);
    });

    test('stops at 100% when the weight passes the target', () {
      const goal = WeightGoalProgress(
        startKg: 92,
        currentKg: 79,
        targetKg: 80,
      );
      expect(goal.ratio, 1);
      expect(goal.remainingKg, 0);
      expect(goal.reachedTarget, isTrue);
    });

    test('counts up when the goal is to gain weight', () {
      const goal = WeightGoalProgress(
        startKg: 60,
        currentKg: 63,
        targetKg: 66,
      );
      expect(goal.direction, WeightGoalDirection.gain);
      expect(goal.ratio, closeTo(0.5, 0.001));
      expect(goal.remainingKg, closeTo(3, 0.001));
    });

    test('measures distance from the target when maintaining', () {
      const goal = WeightGoalProgress(
        startKg: 70,
        currentKg: 71,
        targetKg: 70,
      );
      expect(goal.direction, WeightGoalDirection.maintain);
      expect(goal.ratio, closeTo(0.5, 0.001));
      expect(goal.remainingKg, 0);
      expect(goal.reachedTarget, isTrue);

      const far = WeightGoalProgress(
        startKg: 70,
        currentKg: 75,
        targetKg: 70,
      );
      expect(far.ratio, 0);
      expect(far.remainingKg, closeTo(3, 0.001));
      expect(far.reachedTarget, isFalse);
    });
  });

  group('WeightTrackingScreen', () {
    testWidgets('a new account is asked for its first measurement', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(WeightTrackingScreen(repository: LocalWeightRepository())),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Start tracking your weight'), findsOneWidget);
      expect(find.textContaining('Add your first weight'), findsOneWidget);
    });

    testWidgets('a saved measurement appears in the card and the history', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(WeightTrackingScreen(repository: LocalWeightRepository())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Add your first weight'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '86.4');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('86.4'), findsWidgets);
      expect(find.textContaining('Latest measurement'), findsOneWidget);
      // One measurement cannot draw a line yet.
      expect(
        find.textContaining('A line needs at least two'),
        findsOneWidget,
      );
    });

    testWidgets('an invalid weight is refused with a message', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repository = LocalWeightRepository();
      await tester.pumpWidget(_app(WeightTrackingScreen(repository: repository)));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Add your first weight'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '5');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Enter a weight between'), findsOneWidget);
      expect(await repository.getEntries(), isEmpty);
    });

    testWidgets('two measurements draw the trend line', (
      WidgetTester tester,
    ) async {
      final now = DateTime.now();
      final repository = LocalWeightRepository();
      await repository.addEntry(
        weightKg: 87.2,
        recordedAt: DateTime(now.year, now.month, now.day - 10, 8),
      );
      await repository.addEntry(
        weightKg: 86.4,
        recordedAt: DateTime(now.year, now.month, now.day - 1, 8),
      );

      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(WeightTrackingScreen(repository: repository)));
      await tester.pumpAndSettle();

      expect(find.byType(WeightTrendChart), findsOneWidget);
      // The card above carries the numbers once: start, target and difference.
      expect(find.text('Start'), findsOneWidget);
      // The summary row and the history row both show the change.
      expect(find.textContaining('−0.8'), findsWidgets);
    });

    testWidgets('a measurement can be edited and deleted', (
      WidgetTester tester,
    ) async {
      final now = DateTime.now();
      final repository = LocalWeightRepository();
      await repository.addEntry(
        weightKg: 86.4,
        recordedAt: DateTime(now.year, now.month, now.day - 1, 8),
      );

      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(WeightTrackingScreen(repository: repository)));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '85.9');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect((await repository.getEntries()).single.weightKg, 85.9);

      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(await repository.getEntries(), isEmpty);
      expect(find.textContaining('Start tracking your weight'), findsOneWidget);
    });

    for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
      testWidgets(
        'the weight screen fits a phone (${locale.languageCode})',
        (WidgetTester tester) async {
          final now = DateTime.now();
          final repository = LocalWeightRepository();
          for (int i = 6; i >= 0; i--) {
            await repository.addEntry(
              weightKg: 87.0 - i * 0.1,
              recordedAt: DateTime(now.year, now.month, now.day - i * 4, 8),
            );
          }
          await repository.setTargetWeightKg(80);

          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            _app(
              WeightTrackingScreen(repository: repository),
              locale: locale,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('weight formatting', () {
    test('signs are explicit and one decimal', () {
      expect(weightFormatKg(86.4), '86.4');
      expect(weightFormatSignedKg(-0.8), '−0.8');
      expect(weightFormatSignedKg(0.8), '+0.8');
      expect(weightFormatSignedKg(0), '0.0');
    });

    test('dates follow the interface language', () {
      expect(
        weightFormatDate(DateTime(2026, 12, 4), isArabic: true),
        '4 ديسمبر 2026',
      );
      expect(
        weightFormatDate(DateTime(2026, 12, 4), isArabic: false),
        'Dec 4, 2026',
      );
    });
  });
}
