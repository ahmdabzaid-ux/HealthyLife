import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/screens/progress/weight_tracking_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_weight_repository.dart';
import 'package:healthylife/services/settings/unit_preferences.dart';
import 'package:healthylife/services/storage/secure_store.dart';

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
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
  });

  tearDown(() {
    AccountScope.set(null);
    UnitPreferences.current = UnitPreferences.defaults;
  });

  testWidgets('metric still shows kilograms', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final repository = LocalWeightRepository();
      await repository.addEntry(
        weightKg: 86.4,
        recordedAt: DateTime(2026, 12, 8, 8),
      );
      await tester.pumpWidget(_app(WeightTrackingScreen(repository: repository)));
      await tester.pumpAndSettle();
      expect(find.text('86.4'), findsWidgets);
      expect(find.text('kg'), findsWidgets);
      expect(find.text('lb'), findsNothing);
    });
  });

  testWidgets('imperial shows pounds on the same screen', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await UnitPreferences.setMetric(false);
      final repository = LocalWeightRepository();
      await repository.addEntry(
        weightKg: 86.4,
        recordedAt: DateTime(2026, 12, 8, 8),
      );
      await tester.pumpWidget(_app(WeightTrackingScreen(repository: repository)));
      await tester.pumpAndSettle();
      // 86.4 kg is 190.5 lb.
      expect(find.text('190.5'), findsWidgets);
      expect(find.text('lb'), findsWidgets);
      expect(find.text('86.4'), findsNothing);
    });
  });
}
