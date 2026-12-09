import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/app/app_locale.dart';
import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme_mode.dart';
import 'package:healthylife/main.dart';
import 'package:healthylife/screens/auth/sign_up_screen.dart';
import 'package:healthylife/screens/home/home_screen.dart';
import 'package:healthylife/screens/progress/progress_screen.dart';
import 'package:healthylife/screens/workouts/workouts_home_screen.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

/// Colours that sit on a brand-blue card or header have to stay white in the
/// dark theme too, where `surface` turns into a dark navy.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
    AppLocale.current.value = const Locale('ar');
    AppThemeMode.current.value = ThemeMode.dark;
    AppPalette.current = AppPalette.dark;
  });

  Future<void> pumpDark(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(HealthyLifeApp(home: home));
    await tester.pumpAndSettle();
  }

  testWidgets('the plan card button stays white in the dark theme', (
    WidgetTester tester,
  ) async {
    await pumpDark(tester, WorkoutsHomeScreen(onBack: () {}));

    final Finder button = find.ancestor(
      of: find.text('استكشف الخطط'),
      matching: find.byType(ElevatedButton),
    );
    expect(button, findsOneWidget);

    final ElevatedButton widget = tester.widget<ElevatedButton>(button);
    final Color? background = widget.style?.backgroundColor?.resolve(
      <WidgetState>{},
    );
    expect(background, AppPalette.dark.onPrimary);
    expect(background, const Color(0xFFFFFFFF));
  });

  testWidgets('the steps card title is white on its blue card in dark', (
    WidgetTester tester,
  ) async {
    await pumpDark(tester, const HomeScreen());

    final Text title = tester.widget<Text>(find.text('تقدم الخطوات'));
    expect(title.style?.color, AppPalette.dark.onPrimary);
  });

  testWidgets('progress cards keep an edge against the dark page', (
    WidgetTester tester,
  ) async {
    await pumpDark(tester, ProgressScreen());

    final Iterable<Container> cards = tester
        .widgetList<Container>(find.byType(Container))
        .where((Container c) {
          final Decoration? decoration = c.decoration;
          return decoration is BoxDecoration &&
              decoration.color == AppPalette.dark.surface;
        });
    expect(cards, isNotEmpty);
    final Iterable<Container> bordered = cards.where(
      (Container card) => (card.decoration! as BoxDecoration).border != null,
    );
    expect(bordered, isNotEmpty);
    for (final Container card in bordered) {
      final BoxDecoration decoration = card.decoration! as BoxDecoration;
      expect(decoration.border, isNotNull);
      expect((decoration.border! as Border).top.color, AppPalette.dark.border);
    }
  });

  testWidgets('a phone field keeps its number left to right', (
    WidgetTester tester,
  ) async {
    await pumpDark(tester, const SignUpScreen());

    final Iterable<TextField> fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .where((TextField f) => f.keyboardType == TextInputType.phone);
    expect(fields, isNotEmpty);
    for (final TextField field in fields) {
      expect(field.textDirection, TextDirection.ltr);
    }
  });
}
