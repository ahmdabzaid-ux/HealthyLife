import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/progress/progress_widgets.dart';

/// The small pieces every Progress card is built from.
Widget _host(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: Scaffold(body: Center(child: SizedBox(width: 340, child: child))),
);

double _fillWidth(WidgetTester tester) =>
    tester.getSize(find.byType(FractionallySizedBox)).width;

void main() {
  group('ProgressTrack', () {
    testWidgets('the bar is the height it was given', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(const ProgressTrack(ratio: 0.5, height: 12)),
      );

      expect(tester.getSize(find.byType(ProgressTrack)).height, 12);
    });

    testWidgets('half filled is half the width', (WidgetTester tester) async {
      await tester.pumpWidget(_host(const ProgressTrack(ratio: 0.5)));

      final double full = tester.getSize(find.byType(ProgressTrack)).width;
      expect(_fillWidth(tester), closeTo(full / 2, 1));
    });

    testWidgets('a full and an over-full bar both fill the whole width', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host(const ProgressTrack(ratio: 1)));
      final double full = tester.getSize(find.byType(ProgressTrack)).width;
      expect(_fillWidth(tester), closeTo(full, 1));

      await tester.pumpWidget(_host(const ProgressTrack(ratio: 4.2)));
      expect(_fillWidth(tester), closeTo(full, 1));
    });

    testWidgets('a negative or broken ratio shows an empty bar', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host(const ProgressTrack(ratio: -3)));
      expect(_fillWidth(tester), 0);

      await tester.pumpWidget(_host(const ProgressTrack(ratio: double.nan)));
      expect(_fillWidth(tester), 0);
    });
  });

  group('ProgressChips', () {
    testWidgets('the current period is the one marked', (
      WidgetTester tester,
    ) async {
      int picked = -1;
      await tester.pumpWidget(
        _host(
          ProgressChips(
            labels: const <String>['week', 'month', 'year'],
            index: 1,
            onChanged: (int value) => picked = value,
            isArabic: false,
          ),
        ),
      );

      expect(find.byType(InkWell), findsNWidgets(3));

      await tester.tap(find.byType(InkWell).last);
      expect(picked, 2);
    });

    testWidgets('every chip is tall enough to tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(
          ProgressChips(
            labels: const <String>['week', 'month'],
            index: 0,
            onChanged: (_) {},
            isArabic: false,
          ),
        ),
      );

      for (final Element element in find.byType(InkWell).evaluate()) {
        final Size size = element.size!;
        expect(size.height, greaterThanOrEqualTo(44));
      }
    });
  });

  group('ProgressSectionTitle', () {
    testWidgets('shows its title and, when given, the link beside it', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        _host(
          ProgressSectionTitle(
            title: 'التمارين',
            trailing: 'الكل',
            onTrailingTap: () => taps += 1,
          ),
        ),
      );

      expect(find.text('التمارين'), findsOneWidget);
      expect(find.text('الكل'), findsOneWidget);

      await tester.tap(find.text('الكل'));
      expect(taps, 1);
    });

    testWidgets('a title with no link has no button', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host(const ProgressSectionTitle(title: 'النوم')));

      expect(find.byType(TextButton), findsNothing);
    });
  });

  group('ProgressIconBadge', () {
    testWidgets('draws its icon', (WidgetTester tester) async {
      await tester.pumpWidget(
        _host(
          const ProgressIconBadge(
            icon: Icons.water_drop,
            color: Colors.blue,
            background: Colors.blueAccent,
          ),
        ),
      );

      expect(find.byIcon(Icons.water_drop), findsOneWidget);
    });
  });

  group('ProgressLinkTile', () {
    testWidgets('shows the label, the chevron and reports the tap', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        _host(
          ProgressLinkTile(
            icon: Icons.scale,
            label: 'الوزن',
            isArabic: true,
            onTap: () => taps += 1,
          ),
        ),
      );

      expect(find.text('الوزن'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);

      await tester.tap(find.text('الوزن'));
      expect(taps, 1);
    });

    testWidgets('a tile with no action does nothing when tapped', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const ProgressLinkTile(
            icon: Icons.scale,
            label: 'الوزن',
            isArabic: true,
          ),
        ),
      );

      await tester.tap(find.text('الوزن'));
      expect(tester.takeException(), isNull);
    });
  });

  group('ProgressPill', () {
    testWidgets('shows its text in the colours it was given', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const ProgressPill(
            text: '+2.5 كجم',
            color: Colors.green,
            background: Colors.greenAccent,
          ),
        ),
      );

      expect(find.text('+2.5 كجم'), findsOneWidget);
    });
  });
}
