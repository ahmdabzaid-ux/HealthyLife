import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/app/app_theme_mode.dart';
import 'package:healthylife/widgets/theme_mode_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AppThemeMode.current.value = ThemeMode.light;
    AppPalette.current = AppPalette.light;
  });

  test('light is the default and the choice survives a restart', () async {
    await AppThemeMode.load();
    expect(AppThemeMode.current.value, ThemeMode.light);

    await AppThemeMode.set(ThemeMode.dark);
    AppThemeMode.current.value = ThemeMode.light;
    await AppThemeMode.load();
    expect(AppThemeMode.current.value, ThemeMode.dark);

    await AppThemeMode.set(ThemeMode.system);
    AppThemeMode.current.value = ThemeMode.light;
    await AppThemeMode.load();
    expect(AppThemeMode.current.value, ThemeMode.system);
  });

  test('the light theme keeps the colours the app shipped with', () {
    final theme = AppTheme.light;
    final palette = theme.extension<AppPalette>();

    expect(palette, isNotNull);
    expect(palette!.background, const Color(0xFFF7F9FC));
    expect(palette.text, const Color(0xFF172033));
    expect(palette.muted, const Color(0xFF5F6B82));
    expect(palette.border, const Color(0xFFE4EBF7));
    expect(palette.accent, const Color(0xFF245BFF));
    expect(theme.scaffoldBackgroundColor, Colors.white);
  });

  test('the dark theme paints the dark palette', () {
    final theme = AppTheme.dark;
    final palette = theme.extension<AppPalette>()!;

    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0B111C));
    expect(palette.background, const Color(0xFF0B111C));
    expect(palette.surface, const Color(0xFF26324A));
    expect(palette.elevated, const Color(0xFF2C3A56));
    expect(palette.text, const Color(0xFFE8EDF7));
    expect(palette.muted, const Color(0xFF93A0B8));
    expect(palette.border, const Color(0xFF33415E));
    expect(palette.accent, const Color(0xFF7A9BFF));
    expect(palette.primary, const Color(0xFF2F62FF));
    expect(palette.orange, const Color(0xFFFFA25C));
    expect(palette.purple, const Color(0xFFA98BFF));
    expect(palette.waterBlue, const Color(0xFF4FA8FF));
    expect(palette.green, const Color(0xFF3DD68C));
    expect(palette.red, const Color(0xFFFF8A8A));
  });

  test('an icon tint is the colour at 15% in dark, 10% in light', () {
    const color = Color(0xFFFFA25C);
    expect(AppPalette.dark.tint(color).a, closeTo(0.15, 0.01));
    expect(AppPalette.light.tint(color).a, closeTo(0.10, 0.01));
  });

  testWidgets('the appearance picker saves the dark choice', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showThemeModePicker(context),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('System'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(AppThemeMode.current.value, ThemeMode.dark);
  });
}
