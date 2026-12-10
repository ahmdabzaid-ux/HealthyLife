import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/progress/analytics_charts.dart';
import 'package:healthylife/screens/progress/progress_analytics.dart';

/// The bar chart on the Analytics page: one bar per bucket, a track where a
/// bucket has no records, and the two captions.
List<AnalyticsBucket> _buckets(int count, {bool withData = true}) =>
    <AnalyticsBucket>[
      for (int i = 0; i < count; i++)
        AnalyticsBucket(
          start: DateTime(2026, 12, 1 + i),
          end: DateTime(2026, 12, 2 + i),
          value: withData ? (i + 1) * 0.5 : 0,
          hasData: withData,
        ),
    ];

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: SizedBox(width: 320, child: child))),
);

void main() {
  testWidgets('a chart with no buckets takes no space', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const AnalyticsBarChart(
          buckets: <AnalyticsBucket>[],
          color: Colors.blue,
          isArabic: false,
        ),
      ),
    );

    expect(find.byType(Text), findsNothing);
    expect(tester.getSize(find.byType(AnalyticsBarChart)).height, 0);
  });

  testWidgets('a week of buckets is labelled day by day', (
    WidgetTester tester,
  ) async {
    final List<AnalyticsBucket> buckets = _buckets(7);

    await tester.pumpWidget(
      _host(
        AnalyticsBarChart(
          buckets: buckets,
          color: Colors.blue,
          isArabic: false,
        ),
      ),
    );

    for (final AnalyticsBucket bucket in buckets) {
      expect(find.text('${bucket.start.day}'), findsWidgets);
    }
  });

  testWidgets('a long range only labels the first, middle and last day', (
    WidgetTester tester,
  ) async {
    final List<AnalyticsBucket> buckets = _buckets(10);

    await tester.pumpWidget(
      _host(
        AnalyticsBarChart(
          buckets: buckets,
          color: Colors.blue,
          isArabic: false,
        ),
      ),
    );

    expect(find.text('${buckets.first.start.day}'), findsOneWidget);
    expect(find.text('${buckets[buckets.length ~/ 2].start.day}'), findsOneWidget);
    expect(find.text('${buckets.last.start.day}'), findsOneWidget);
    expect(find.text('${buckets[1].start.day}'), findsNothing);
  });

  testWidgets('the two captions are shown when they are given', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _host(
        AnalyticsBarChart(
          buckets: _buckets(5),
          color: Colors.blue,
          isArabic: false,
          goalValue: 2.5,
          goalLabel: 'الهدف 2.5 لتر',
          maxLabel: 'أعلى يوم 2,300',
        ),
      ),
    );

    expect(find.text('الهدف 2.5 لتر'), findsOneWidget);
    expect(find.text('أعلى يوم 2,300'), findsOneWidget);
  });

  testWidgets('a bucket with no records still draws its empty track', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _host(
        AnalyticsBarChart(
          buckets: _buckets(4, withData: false),
          color: Colors.blue,
          isArabic: false,
          emptyTrackColor: Colors.grey,
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('the Arabic layout draws without falling over', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _host(
        AnalyticsBarChart(
          buckets: _buckets(7),
          color: Colors.green,
          isArabic: true,
          goalValue: 3,
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('1'), findsWidgets);
  });

  testWidgets('the height it is given is the height it uses', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _host(
        AnalyticsBarChart(
          buckets: _buckets(3),
          color: Colors.blue,
          isArabic: false,
          height: 140,
        ),
      ),
    );

    final Size size = tester.getSize(find.byType(AnalyticsBarChart));
    expect(size.height, greaterThanOrEqualTo(140));
  });
}
