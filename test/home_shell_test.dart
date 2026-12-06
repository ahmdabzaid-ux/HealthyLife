import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/screens/home/home_screen.dart';
import 'package:healthylife/screens/profile/notification_settings_screen.dart';
import 'package:healthylife/screens/sleep/sleep_home_screen.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets(
    'a profile shortcut opens the real tab instead of a placeholder',
    (WidgetTester tester) async {
      await tester.pumpWidget(_app(const HomeScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.person_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('My Profile'), findsOneWidget);

      await tester.tap(find.text('Sleep'));
      await tester.pumpAndSettle();

      expect(find.text('My Profile'), findsNothing);
      expect(find.byType(SleepHomeScreen), findsOneWidget);
    },
  );

  testWidgets('the dashboard bell opens the notification settings', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationSettingsScreen), findsOneWidget);
  });
}
