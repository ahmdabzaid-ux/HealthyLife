import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/screens/water/water_ui.dart';

/// The ring caption as the widget draws it, wrapped in the isolate marks that
/// keep the digits in order inside Arabic text.
String _caption(String value) => '\u2066$value\u2069';

void main() {
  testWidgets('a new total counts up instead of jumping', (
    WidgetTester tester,
  ) async {
    int consumedMl = 500;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              rebuild = setState;
              return WaterProgressRing(consumedMl: consumedMl, goalMl: 2000);
            },
          ),
        ),
      ),
    );

    // The first frame is the real total, not a sweep up from zero.
    expect(find.text(_caption('0.5 / 2 L')), findsOneWidget);

    rebuild(() => consumedMl = 750);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Part way through, the ring shows a total between the two.
    expect(find.text(_caption('0.5 / 2 L')), findsNothing);
    expect(find.text(_caption('0.8 / 2 L')), findsNothing);

    await tester.pumpAndSettle();

    expect(find.text(_caption('0.8 / 2 L')), findsOneWidget);
    expect(find.text(_caption('38%')), findsOneWidget);
  });

  testWidgets(
    'the arc stops at a full circle while the percentage keeps going',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WaterProgressRing(consumedMl: 3000, goalMl: 2000),
          ),
        ),
      );

      final CircularProgressIndicator ring = tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          );
      expect(ring.value, 1);
      expect(find.text(_caption('150%')), findsOneWidget);
    },
  );
}
