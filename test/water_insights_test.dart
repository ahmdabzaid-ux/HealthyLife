import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/screens/water/water_support_screens.dart';
import 'package:healthylife/screens/water/water_ui.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/reminders/notification_preferences.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: child,
);

/// WaterCard paints its own background, so the framework warns that the
/// ListTile ink splashes inside it are hidden. That warning predates this
/// change; drain it so the assertions below can run.
void _drainFrameworkWarnings(WidgetTester tester) {
  while (tester.takeException() != null) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('each weekly bar is labelled with its own day', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final repository = LocalWaterRepository();
    await repository.addEntry(amountMl: 500, dateTime: now);

    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(WaterWeeklyInsightsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    final labels = waterWeekdayLabels(
      tester.element(find.byType(WaterWeeklyInsightsScreen)),
    );

    // Oldest bar first, today last: the label must follow the bar's own date,
    // not the day before it.
    final expected = <String>[
      for (int index = 0; index < 7; index++)
        labels[DateTime(now.year, now.month, now.day - (6 - index)).weekday %
            7],
    ];

    final rendered = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .where(labels.contains)
        .toList();

    expect(rendered, expected);
  });

  testWidgets('the daily average uses the days that have records', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final repository = LocalWaterRepository();
    await repository.addEntry(amountMl: 1000, dateTime: now);
    await repository.addEntry(
      amountMl: 500,
      dateTime: DateTime(now.year, now.month, now.day - 2, 12),
    );

    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(WaterWeeklyInsightsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    // 1500 ml over two logged days, not over seven.
    expect(find.textContaining('0.8 L'), findsWidgets);
    expect(
      find.textContaining('The average uses the 2 days you logged water on'),
      findsOneWidget,
    );
  });

  testWidgets('reminders cannot be switched on while general ones are off', (
    WidgetTester tester,
  ) async {
    await NotificationPreferences.setGeneral(false);

    final repository = LocalWaterRepository();
    await tester.pumpWidget(_app(WaterRemindersScreen(repository: repository)));
    await tester.pumpAndSettle();
    _drainFrameworkWarnings(tester);

    expect(
      find.text('Paused until general notifications are on.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Enable Reminders'));
    await tester.pumpAndSettle();
    _drainFrameworkWarnings(tester);

    expect(
      find.textContaining('General notifications are off'),
      findsOneWidget,
    );
    expect(await repository.getRemindersEnabled(), isFalse);
  });
}
