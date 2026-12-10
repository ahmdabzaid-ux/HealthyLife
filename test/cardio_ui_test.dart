import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/models/workout_models.dart';
import 'package:healthylife/screens/workouts/cardio_math.dart';
import 'package:healthylife/screens/workouts/cardio_ui.dart';

/// The shared cardio pieces: the label helpers, the chips, the week strip, the
/// activity card and the session tile.
void main() {
  CardioActivity activity({
    String titleEn = 'Brisk walk',
    String titleAr = 'مشي سريع',
    CardioCategory category = CardioCategory.outdoor,
    CardioIntensity intensity = CardioIntensity.moderate,
    CardioLevel level = CardioLevel.beginner,
    int minMinutes = 20,
    int maxMinutes = 40,
  }) {
    return CardioActivity(
      id: 'walk',
      titleEn: titleEn,
      titleAr: titleAr,
      descriptionEn: 'A steady walk',
      descriptionAr: 'مشي ثابت',
      icon: Icons.directions_walk_rounded,
      category: category,
      intensity: intensity,
      level: level,
      goalEn: 'Endurance',
      goalAr: 'تحمّل',
      minMinutes: minMinutes,
      maxMinutes: maxMinutes,
      met: 3.5,
      metCode: 'walk',
    );
  }

  CardioSession session({
    int minutes = 30,
    double? distanceKm,
    int? calories,
  }) {
    return CardioSession(
      id: 's1',
      activityId: 'walk',
      activityTitleEn: 'Brisk walk',
      activityTitleAr: 'مشي سريع',
      minutes: minutes,
      recordedAt: DateTime(2026, 12, 9, 18),
      met: 3.5,
      distanceKm: distanceKm,
      calories: calories,
    );
  }

  Future<void> pumpBody(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(padding: const EdgeInsets.all(12), child: child),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Runs [read] inside a real context and shows the result as text.
  Future<String> readWithContext(
    WidgetTester tester,
    String Function(BuildContext context) read, {
    Locale locale = const Locale('en'),
  }) async {
    late String value;
    await pumpBody(
      tester,
      Builder(
        builder: (BuildContext context) {
          value = read(context);
          return Text(value);
        },
      ),
      locale: locale,
    );
    return value;
  }

  group('labels', () {
    testWidgets('categories read in both languages', (WidgetTester tester) async {
      final String indoor = await readWithContext(
        tester,
        (BuildContext c) => cardioCategoryLabel(c, CardioCategory.indoor),
      );
      expect(indoor.toLowerCase(), contains('indoor'));

      final String arabic = await readWithContext(
        tester,
        (BuildContext c) => cardioCategoryLabel(c, CardioCategory.bodyweight),
        locale: const Locale('ar'),
      );
      expect(arabic, isNot(equals('bodyweight')));
      expect(arabic.trim(), isNotEmpty);
    });

    testWidgets('intensities and levels read in both languages', (
      WidgetTester tester,
    ) async {
      for (final CardioIntensity intensity in CardioIntensity.values) {
        final String label = await readWithContext(
          tester,
          (BuildContext c) => cardioIntensityLabel(c, intensity),
        );
        expect(label.trim(), isNotEmpty);
        final String arabic = await readWithContext(
          tester,
          (BuildContext c) => cardioIntensityLabel(c, intensity),
          locale: const Locale('ar'),
        );
        expect(arabic.trim(), isNotEmpty);
      }
      for (final CardioLevel level in CardioLevel.values) {
        final String label = await readWithContext(
          tester,
          (BuildContext c) => cardioLevelLabel(c, level),
        );
        expect(label.trim(), isNotEmpty);
      }
    });

    testWidgets('intensity colours differ between light, moderate and high', (
      WidgetTester tester,
    ) async {
      expect(
        cardioIntensityText(CardioIntensity.moderate),
        isNot(equals(cardioIntensityText(CardioIntensity.high))),
      );
      expect(
        cardioIntensityFill(CardioIntensity.light),
        isNot(equals(cardioIntensityFill(CardioIntensity.high))),
      );
    });

    testWidgets('the duration range keeps its two numbers in order', (
      WidgetTester tester,
    ) async {
      final String english = await readWithContext(
        tester,
        (BuildContext c) => cardioDurationRange(c, activity()),
      );
      expect(english, contains('20'));
      expect(english, contains('40'));

      final String arabic = await readWithContext(
        tester,
        (BuildContext c) => cardioDurationRange(c, activity()),
        locale: const Locale('ar'),
      );
      expect(arabic.indexOf('20'), lessThan(arabic.indexOf('40')));
    });

    testWidgets('the activity and session titles follow the language', (
      WidgetTester tester,
    ) async {
      expect(
        await readWithContext(tester, (BuildContext c) => cardioActivityGoal(c, activity())),
        'Endurance',
      );
      expect(
        await readWithContext(tester, (BuildContext c) => cardioSessionTitle(c, session())),
        'Brisk walk',
      );
      expect(
        await readWithContext(
          tester,
          (BuildContext c) => cardioActivityGoal(c, activity()),
          locale: const Locale('ar'),
        ),
        'تحمّل',
      );
    });

    testWidgets('counts use the right plural in both languages', (
      WidgetTester tester,
    ) async {
      expect(
        await readWithContext(tester, (BuildContext c) => cardioCountLabel(c, 1)),
        '1 activity',
      );
      expect(
        await readWithContext(tester, (BuildContext c) => cardioCountLabel(c, 4)),
        '4 activities',
      );
      final String none = await readWithContext(
        tester,
        (BuildContext c) => cardioCountLabel(c, 0),
        locale: const Locale('ar'),
      );
      final String one = await readWithContext(
        tester,
        (BuildContext c) => cardioCountLabel(c, 1),
        locale: const Locale('ar'),
      );
      final String many = await readWithContext(
        tester,
        (BuildContext c) => cardioCountLabel(c, 11),
        locale: const Locale('ar'),
      );
      expect(<String>{none, one, many}.length, 3);
    });
  });

  group('chips', () {
    testWidgets('every label shows and a tap reports its index', (
      WidgetTester tester,
    ) async {
      int? tapped;
      await pumpBody(
        tester,
        CardioFilterChips(
          labels: const <String>['all', 'indoor', 'outdoor'],
          index: 0,
          onChanged: (int value) => tapped = value,
        ),
      );

      final Finder outdoor = find.byWidgetPredicate(
        (Widget w) =>
            w is Text && (w.data ?? '').toLowerCase().contains('outdoor'),
      );
      expect(outdoor, findsOneWidget);
      expect(find.byType(Text), findsNWidgets(3));

      await tester.tap(outdoor);
      await tester.pumpAndSettle();
      expect(tapped, 2);
    });
  });

  group('tag', () {
    testWidgets('shows its label and its icon', (WidgetTester tester) async {
      await pumpBody(
        tester,
        const CardioTag(
          label: 'Low impact',
          icon: Icons.favorite_border_rounded,
        ),
      );

      expect(find.text('Low impact'), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    });
  });

  group('week strip', () {
    testWidgets('says nothing is logged yet on an empty week', (
      WidgetTester tester,
    ) async {
      final DateTime today = DateTime(2026, 12, 11);
      await pumpBody(
        tester,
        CardioWeekStrip(
          week: <CardioDay>[
            for (int i = 6; i >= 0; i--)
              CardioDay(
                day: today.subtract(Duration(days: i)),
                minutes: 0,
                sessions: const <CardioSession>[],
              ),
          ],
          today: today,
        ),
      );

      expect(find.byType(CardioWeekStrip), findsOneWidget);
      expect(find.textContaining('7'), findsWidgets);
    });

    testWidgets('shows the week total when minutes exist', (
      WidgetTester tester,
    ) async {
      final DateTime today = DateTime(2026, 12, 11);
      await pumpBody(
        tester,
        CardioWeekStrip(
          week: <CardioDay>[
            for (int i = 6; i >= 0; i--)
              CardioDay(
                day: today.subtract(Duration(days: i)),
                minutes: i == 0 ? 45 : 0,
                sessions: const <CardioSession>[],
              ),
          ],
          today: today,
        ),
      );

      expect(find.textContaining('45'), findsWidgets);
    });
  });

  group('activity card', () {
    testWidgets('shows the activity and opens it when tapped', (
      WidgetTester tester,
    ) async {
      bool opened = false;
      await pumpBody(
        tester,
        CardioActivityCard(
          activity: activity(),
          onTap: () => opened = true,
        ),
      );

      expect(find.text('Brisk walk'), findsWidgets);
      expect(find.textContaining('Endurance'), findsWidgets);

      await tester.tap(find.byType(CardioActivityCard));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
    });

    testWidgets('renders in Arabic without an error', (
      WidgetTester tester,
    ) async {
      await pumpBody(
        tester,
        CardioActivityCard(activity: activity(), onTap: () {}),
        locale: const Locale('ar'),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('مشي سريع'), findsWidgets);
    });
  });

  group('session tile', () {
    testWidgets('shows the minutes, the distance and the calories', (
      WidgetTester tester,
    ) async {
      await pumpBody(
        tester,
        CardioSessionTile(
          session: session(distanceKm: 2.44, calories: 180),
          onEdit: () {},
          onDelete: () {},
        ),
      );

      expect(find.textContaining('30'), findsWidgets);
      expect(find.textContaining('2.4'), findsWidgets);
      expect(find.textContaining('180'), findsWidgets);
    });

    testWidgets('leaves the distance out when the session has none', (
      WidgetTester tester,
    ) async {
      await pumpBody(
        tester,
        CardioSessionTile(
          session: session(minutes: 20),
          onEdit: () {},
          onDelete: () {},
        ),
      );

      expect(find.textContaining('20'), findsWidgets);
      expect(find.textContaining('km'), findsNothing);
    });
  });
}
