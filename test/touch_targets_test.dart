import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/nutrition/nutrition_home_screen.dart';
import 'package:healthylife/screens/profile/notification_settings_screen.dart';
import 'package:healthylife/screens/progress/progress_screen.dart';
import 'package:healthylife/widgets/app_icon_button.dart';
import 'package:healthylife/widgets/app_page_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

/// Nothing a finger has to hit may be smaller than 48x48.
const double _min = 48;

List<String> _smallButtons(WidgetTester tester) {
  final List<String> offenders = <String>[];
  for (final Element element in tester.allElements) {
    final Widget widget = element.widget;
    final bool isButton =
        widget is IconButton ||
        widget is TextButton ||
        widget is OutlinedButton ||
        widget is ElevatedButton ||
        widget is FilledButton;
    if (!isButton) continue;
    final RenderObject? render = element.renderObject;
    if (render is! RenderBox || !render.hasSize) continue;
    final Size size = render.size;
    if (size.width + 0.01 < _min || size.height + 0.01 < _min) {
      offenders.add(
        '${widget.runtimeType} ${size.width.round()}x${size.height.round()}',
      );
    }
  }
  return offenders;
}

Widget _app(Widget home) =>
    MaterialApp(theme: AppTheme.of(AppPalette.light), home: home);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 600));
}

Finder _buttonOf(IconData icon) => find
    .ancestor(of: find.byIcon(icon), matching: find.byType(IconButton))
    .first;

void main() {
  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('the app bar buttons are 48x48 and eight pixels apart', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          appBar: AppPageHeader(
            title: 'التغذية',
            actions: <Widget>[
              AppIconButton(
                icon: Icons.insights_rounded,
                tooltip: 'الملخص',
                onPressed: () {},
              ),
              AppIconButton(
                icon: Icons.flag_outlined,
                tooltip: 'الأهداف',
                onPressed: () {},
              ),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );

    for (final IconData icon in <IconData>[
      Icons.arrow_back_rounded,
      Icons.insights_rounded,
      Icons.flag_outlined,
    ]) {
      final Size size = tester.getSize(_buttonOf(icon));
      expect(size.width, greaterThanOrEqualTo(_min));
      expect(size.height, greaterThanOrEqualTo(_min));
    }

    final Rect a = tester.getRect(_buttonOf(Icons.insights_rounded));
    final Rect b = tester.getRect(_buttonOf(Icons.flag_outlined));
    expect(
      (a.left - b.right).abs(),
      greaterThanOrEqualTo(AppIconButton.gap - 0.01),
    );
  });

  testWidgets('the nutrition screen has no button under 48', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(NutritionHomeScreen()));
    await _settle(tester);
    expect(_smallButtons(tester), isEmpty);
  });

  testWidgets('the progress screen has no button under 48', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(ProgressScreen()));
    await _settle(tester);
    expect(_smallButtons(tester), isEmpty);
  });

  testWidgets('a notification row is a 48 high target, not just its switch', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const NotificationSettingsScreen()));
    await _settle(tester);

    final Finder switches = find.byType(Switch);
    expect(switches, findsWidgets);

    for (final Element element in switches.evaluate()) {
      final Finder row = find
          .ancestor(
            of: find.byWidget(element.widget),
            matching: find.byType(InkWell),
          )
          .first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(_min));
    }
  });
}
