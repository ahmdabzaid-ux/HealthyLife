import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/widgets/app_page_header.dart';

/// The app draws one top bar, [AppPageHeader], and one small empty state,
/// [AppEmptyState]. Screens used to each draw their own, which is how the
/// title ended up centred on one screen and on the start edge on the next.
void main() {
  final List<File> sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((File file) => file.path.endsWith('.dart'))
      .toList();

  test('no screen builds its own AppBar', () {
    final List<String> offenders = <String>[];
    for (final File file in sources) {
      final String path = file.path.replaceAll('\\', '/');
      if (path.endsWith('lib/widgets/app_page_header.dart')) continue;
      if (file.readAsStringSync().contains('AppBar(')) offenders.add(path);
    }
    expect(offenders, isEmpty);
  });

  test('every screen that has a Scaffold draws the shared bar', () {
    final List<String> offenders = <String>[];
    for (final File file in sources) {
      final String path = file.path.replaceAll('\\', '/');
      if (!path.startsWith('lib/screens/')) continue;
      final String source = file.readAsStringSync();
      if (!source.contains('Scaffold(')) continue;
      if (!source.contains('AppPageHeader(')) offenders.add(path);
    }
    expect(offenders, isEmpty);
  });

  testWidgets('the bar puts the title on the start edge with one back arrow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppPageHeader(
            title: 'التغذية',
            subtitle: 'سجل طعامك اليوم',
            actions: <Widget>[
              IconButton(
                tooltip: 'الملخص',
                onPressed: () {},
                icon: const Icon(Icons.insights_rounded),
              ),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );

    expect(find.text('التغذية'), findsOneWidget);
    expect(find.text('سجل طعامك اليوم'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.byTooltip('الملخص'), findsOneWidget);

    final AppBar bar = tester.widget<AppBar>(find.byType(AppBar));
    expect(bar.centerTitle, isFalse);

    final double titleLeft = tester.getTopLeft(find.text('التغذية')).dx;
    final double barWidth = tester.getSize(find.byType(AppBar)).width;
    expect(titleLeft, lessThan(barWidth / 3));
  });

  testWidgets('the empty state stays small and offers one action', (
    WidgetTester tester,
  ) async {
    bool tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: AppEmptyState(
                icon: Icons.water_drop_outlined,
                message: 'لم يتم تسجيل مياه بعد',
                actionLabel: 'إضافة مياه',
                onAction: () => tapped = true,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('لم يتم تسجيل مياه بعد'), findsOneWidget);
    expect(tester.getSize(find.byType(AppEmptyState)).height, lessThan(80));

    await tester.tap(find.text('إضافة مياه'));
    expect(tapped, isTrue);
  });
}
