import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme_mode.dart';
import 'package:healthylife/main.dart';
import 'package:healthylife/screens/home/home_screen.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
    AppThemeMode.current.value = ThemeMode.light;
    AppPalette.current = AppPalette.light;
  });

  testWidgets('switching to dark repaints the screen that is already open', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HealthyLifeApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    Color pageColor() =>
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor!;

    expect(pageColor(), AppPalette.light.background);

    await AppThemeMode.set(ThemeMode.dark);
    await tester.pumpAndSettle();

    // No navigation, no re-open: the same screen has to be dark now.
    expect(pageColor(), AppPalette.dark.background);
    expect(AppPalette.current, AppPalette.dark);

    await AppThemeMode.set(ThemeMode.light);
    await tester.pumpAndSettle();

    expect(pageColor(), AppPalette.light.background);
  });

  testWidgets('a screen pushed on top also repaints when the theme changes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HealthyLifeApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.person_rounded).first);
    await tester.pumpAndSettle();

    await AppThemeMode.set(ThemeMode.dark);
    await tester.pumpAndSettle();

    final scaffolds = tester.widgetList<Scaffold>(find.byType(Scaffold));
    final colors = scaffolds.map((s) => s.backgroundColor).toList();
    expect(
      colors.any((c) => c == AppPalette.dark.background),
      isTrue,
      reason: 'the profile screen should have repainted in the dark palette',
    );
  });
}
