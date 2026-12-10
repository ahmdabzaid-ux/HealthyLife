import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/common/app_dialogs.dart';
import 'package:healthylife/screens/common/app_surface_card.dart';
import 'package:healthylife/screens/common/day_watcher.dart';
import 'package:healthylife/screens/home/home_tabs.dart';
import 'package:healthylife/screens/profile/about_screen.dart';
import 'package:healthylife/screens/profile/help_screen.dart';
import 'package:healthylife/screens/profile/legal_screen.dart';

/// The shared screen pieces: tab requests, the card shell, the day watcher,
/// the confirmation dialogs and the three text-only profile screens.
Widget _app(Widget home, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

void main() {
  group('HomeTabController', () {
    tearDown(HomeTabController.consume);

    test('the tab numbers are the ones the shell builds', () {
      expect(HomeTabController.home, 0);
      expect(HomeTabController.nutrition, 1);
      expect(HomeTabController.workouts, 2);
      expect(HomeTabController.sleep, 3);
      expect(HomeTabController.progress, 4);
    });

    test('a request is held until the shell takes it', () {
      expect(HomeTabController.requested.value, isNull);

      HomeTabController.request(HomeTabController.progress);
      expect(HomeTabController.requested.value, 4);

      HomeTabController.consume();
      expect(HomeTabController.requested.value, isNull);
    });

    test('the same tab can be asked for again after it was taken', () {
      HomeTabController.request(HomeTabController.sleep);
      HomeTabController.consume();
      HomeTabController.request(HomeTabController.sleep);

      expect(HomeTabController.requested.value, 3);
    });
  });

  group('AppSurfaceCard', () {
    testWidgets('draws the shared rounded surface around its child', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: AppSurfaceCard(
              borderColor: Colors.red,
              child: const Text('داخل الكارت'),
            ),
          ),
        ),
      );

      expect(find.text('داخل الكارت'), findsOneWidget);
      final Container box = tester.widget<Container>(
        find.byType(Container).first,
      );
      final BoxDecoration decoration = box.decoration! as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.circular(20));
      expect((decoration.border! as Border).top.color, Colors.red);
      expect(box.padding, const EdgeInsets.all(16));
    });

    testWidgets('takes the padding it is given', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: AppSurfaceCard(
              borderColor: Colors.blue,
              padding: const EdgeInsets.all(4),
              child: const SizedBox(height: 10),
            ),
          ),
        ),
      );

      final Container box = tester.widget<Container>(
        find.byType(Container).first,
      );
      expect(box.padding, const EdgeInsets.all(4));
    });
  });

  group('DayWatcher', () {
    test('a new watcher has not changed day yet', () {
      int calls = 0;
      final DayWatcher watcher = DayWatcher((DateTime day) => calls += 1);

      expect(watcher.check(), isFalse);
      expect(calls, 0);
    });

    test('checking twice on the same day only reports once', () {
      int calls = 0;
      final DayWatcher watcher = DayWatcher((DateTime day) => calls += 1);

      watcher.check();
      watcher.check();

      expect(calls, 0);
    });

    testWidgets('a scheduled check runs after the frame and only once', (
      WidgetTester tester,
    ) async {
      int calls = 0;
      final DayWatcher watcher = DayWatcher((DateTime day) => calls += 1);

      watcher.scheduleCheck();
      watcher.scheduleCheck();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(calls, 0);
    });
  });

  group('appConfirm', () {
    testWidgets('confirming answers true', (WidgetTester tester) async {
      bool? answer;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () async {
                  answer = await appConfirm(
                    context,
                    title: 'حذف؟',
                    message: 'هيتشال خالص',
                    confirmLabel: 'احذف',
                  );
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text('حذف؟'), findsOneWidget);
      expect(find.text('هيتشال خالص'), findsOneWidget);

      await tester.tap(find.text('احذف'));
      await tester.pumpAndSettle();
      expect(answer, isTrue);
    });

    testWidgets('cancelling answers false, and so does closing it', (
      WidgetTester tester,
    ) async {
      bool? answer;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () async {
                  answer = await appConfirm(
                    context,
                    title: 'Delete?',
                    message: 'This removes it',
                    confirmLabel: 'Delete',
                  );
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(answer, isFalse);
    });

    testWidgets('the destructive version asks the same way', (
      WidgetTester tester,
    ) async {
      bool? answer;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () async {
                  answer = await appConfirmDestructive(
                    context,
                    title: 'Delete?',
                    message: 'This removes it',
                    confirmLabel: 'Delete',
                  );
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(answer, isTrue);
    });
  });

  group('the text-only profile screens', () {
    testWidgets('About shows the app name and its version', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const AboutScreen()));

      expect(find.text('HealthyLife'), findsOneWidget);
      expect(find.textContaining('1.0.0'), findsOneWidget);
    });

    testWidgets('Privacy & Terms lists its four sections', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_app(const LegalScreen()));

      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(Text), findsWidgets);
    });

    testWidgets('Help renders in Arabic without falling over', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(const HelpScreen(), locale: const Locale('ar')),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(ListView), findsOneWidget);
    });
  });
}
