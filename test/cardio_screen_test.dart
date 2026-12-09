import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/screens/workouts/cardio_activity_screen.dart';
import 'package:healthylife/screens/workouts/cardio_training_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_cardio_session_repository.dart';
import 'package:healthylife/services/local_weight_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/workout_catalog.dart';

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

final DateTime _today = DateTime(2026, 12, 6);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set('acc-test');
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  tearDown(() => AccountScope.set(null));

  testWidgets('the catalogue lists the activities and filters them', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(CardioTrainingScreen(today: _today)));
    await tester.pumpAndSettle();

    expect(find.text('24 activities'), findsOneWidget);
    expect(find.text('Treadmill walk'), findsOneWidget);

    // The chip, not the tag on a card: the chips come first in the tree.
    await tester.tap(find.text('Bodyweight').first);
    await tester.pumpAndSettle();
    expect(find.text('9 activities'), findsOneWidget);
    expect(find.text('Treadmill walk'), findsNothing);

    await tester.tap(find.text('High intensity').first);
    await tester.pumpAndSettle();
    expect(find.text('5 activities'), findsOneWidget);

    await tester.tap(find.text('Low impact').first);
    await tester.pumpAndSettle();
    expect(
      find.text('No activity matches this search and these filters.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('24 activities'), findsOneWidget);
  });

  testWidgets('search finds an activity by its name', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(CardioTrainingScreen(today: _today)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'burpee');
    await tester.pumpAndSettle();
    expect(find.text('1 activity'), findsOneWidget);
    expect(find.text('Burpees'), findsOneWidget);
  });

  testWidgets('an activity opens its screen and a session is saved', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = LocalCardioSessionRepository();
    await tester.pumpWidget(
      _app(
        CardioTrainingScreen(
          today: _today,
          cardioRepository: repository,
          weightRepository: LocalWeightRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Treadmill walk').first);
    await tester.pumpAndSettle();
    expect(find.byType(CardioActivityScreen), findsOneWidget);
    // No weight on record, so the estimate is a dash, not a zero.
    expect(find.text('\u2014'), findsOneWidget);
    expect(
      find.text('Log your weight to work out the calories.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Save session'));
    await tester.pumpAndSettle();

    final saved = await repository.getSessions();
    expect(saved.length, 1);
    expect(saved.single.activityId, 'treadmill_walk');
    expect(saved.single.minutes, 30);
    expect(saved.single.calories, isNull);
    expect(find.byType(CardioActivityScreen), findsNothing);
    // The activity card and, under the week strip, the saved session.
    expect(find.text('Treadmill walk'), findsNWidgets(2));
  });

  testWidgets('the calories appear once a weight is on record', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final weights = LocalWeightRepository();
    await weights.addEntry(weightKg: 80, recordedAt: DateTime(2026, 12, 1));

    final repository = LocalCardioSessionRepository();
    await tester.pumpWidget(
      _app(
        CardioActivityScreen(
          activity: WorkoutCatalog.cardioActivities.firstWhere(
            (a) => a.id == 'running',
          ),
          today: _today,
          cardioRepository: repository,
          weightRepository: weights,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 0.0175 x 9.3 x 80 x 30 = 390.6
    expect(find.text('391 kcal'), findsOneWidget);
    expect(find.text('Estimated from 80.0 kg'), findsOneWidget);
  });

  testWidgets('a day already at the cap refuses more minutes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = LocalCardioSessionRepository();
    await repository.saveSession(
      CardioSession(
        id: 'full-day',
        activityId: 'running',
        activityTitleEn: 'Outdoor run',
        activityTitleAr: 'جري خارجي',
        minutes: 300,
        recordedAt: _today,
        met: 9.3,
      ),
    );

    await tester.pumpWidget(
      _app(
        CardioActivityScreen(
          activity: WorkoutCatalog.cardioActivities.firstWhere(
            (a) => a.id == 'walking',
          ),
          today: _today,
          cardioRepository: repository,
          weightRepository: LocalWeightRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save session'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('That would pass the 300 minute daily limit'),
      findsOneWidget,
    );
    expect((await repository.getSessions()).length, 1);
  });

  testWidgets('the page reads right to left in Arabic', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(CardioTrainingScreen(today: _today), locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    expect(find.text('تمارين الكارديو'), findsOneWidget);
    expect(find.text('24 نشاط'), findsOneWidget);
    expect(find.text('آخر 7 أيام'), findsOneWidget);
    expect(find.text('التصنيف'), findsOneWidget);
    expect(find.text('الشدة'), findsOneWidget);
  });
}
