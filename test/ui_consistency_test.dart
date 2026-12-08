import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/widgets/app_page_header.dart';

/// The app draws one top bar, [AppPageHeader]. Screens used to each draw their
/// own, which is how the title ended up centred on one screen and on the start
/// edge on the next.
void main() {
  final List<File> sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((File file) => file.path.endsWith('.dart'))
      .toList();

  // The sleep screens are the one exception: the user asked for them to stay
  // exactly as they were, with their own hero banner and their own bars.
  bool isSleepScreen(String path) => path.startsWith('lib/screens/sleep/');

  test('no screen builds its own AppBar', () {
    final List<String> offenders = <String>[];
    for (final File file in sources) {
      final String path = file.path.replaceAll('\\', '/');
      if (path.endsWith('lib/widgets/app_page_header.dart')) continue;
      if (isSleepScreen(path)) continue;
      if (file.readAsStringSync().contains('AppBar(')) offenders.add(path);
    }
    expect(offenders, isEmpty);
  });

  test('every screen that has a Scaffold draws the shared bar', () {
    final List<String> offenders = <String>[];
    for (final File file in sources) {
      final String path = file.path.replaceAll('\\', '/');
      if (!path.startsWith('lib/screens/')) continue;
      if (isSleepScreen(path)) continue;
      final String source = file.readAsStringSync();
      if (!source.contains('Scaffold(')) continue;
      if (!source.contains('AppPageHeader(')) offenders.add(path);
    }
    expect(offenders, isEmpty);
  });

  test('the sleep screens keep the banner and the bars they had', () {
    final String home = File('lib/screens/sleep/sleep_home_screen.dart')
        .readAsStringSync();
    expect(home.contains('SleepHeroHeader('), isTrue);
    expect(home.contains('AppPageHeader('), isFalse);

    final String ui = File('lib/screens/sleep/sleep_ui.dart')
        .readAsStringSync();
    expect(ui.contains('class SleepHeroHeader'), isTrue);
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
}
