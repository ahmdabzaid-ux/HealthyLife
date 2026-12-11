import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/services/app_feedback.dart';

/// A screen with a button that reports the way the app's screens do.
Widget _screen({
  required void Function(BuildContext context) onPressed,
  Locale locale = const Locale('en'),
}) => MaterialApp(
  locale: locale,
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: Scaffold(
    body: Builder(
      builder: (BuildContext context) => TextButton(
        onPressed: () => onPressed(context),
        child: const Text('go'),
      ),
    ),
  ),
);

/// Taps the screen's button and lets the bar finish sliding in.
Future<void> _press(WidgetTester tester) async {
  await tester.tap(find.text('go'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 800));
}

void main() {
  group('AppFeedback.saved', () {
    testWidgets('confirms the save with a check mark and the message', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _screen(
          onPressed: (BuildContext context) =>
              AppFeedback.saved(context, message: 'تم الحفظ'),
        ),
      );

      await _press(tester);

      expect(find.text('تم الحفظ'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      final SnackBar bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.behavior, SnackBarBehavior.floating);
      expect(bar.duration, const Duration(seconds: 3));
    });

    testWidgets('offers the action it was given and runs it once', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await tester.pumpWidget(
        _screen(
          onPressed: (BuildContext context) => AppFeedback.saved(
            context,
            message: 'تم الحذف',
            actionLabel: 'تراجع',
            onAction: () => taps += 1,
          ),
        ),
      );

      await _press(tester);

      expect(find.text('تراجع'), findsOneWidget);
      await tester.tap(find.text('تراجع'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('shows no action when only a label is given', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _screen(
          onPressed: (BuildContext context) => AppFeedback.saved(
            context,
            message: 'تم الحفظ',
            actionLabel: 'تراجع',
          ),
        ),
      );

      await _press(tester);

      final SnackBar bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.action, isNull);
    });

    testWidgets('a screen with no messenger does nothing at all', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(
            builder: (BuildContext context) {
              AppFeedback.saved(context, message: 'تم الحفظ');
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('AppFeedback.savedIn', () {
    testWidgets('lands on the messenger the caller holds', (
      WidgetTester tester,
    ) async {
      final GlobalKey<ScaffoldMessengerState> key =
          GlobalKey<ScaffoldMessengerState>();

      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: key,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: TextButton(
                onPressed: () => AppFeedback.savedIn(
                  key.currentState,
                  palette: context.palette,
                  message: 'تم الحفظ',
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );

      await _press(tester);

      expect(find.text('تم الحفظ'), findsOneWidget);
    });

    testWidgets('a null messenger is ignored', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: TextButton(
                onPressed: () => AppFeedback.savedIn(
                  null,
                  palette: context.palette,
                  message: 'تم الحفظ',
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );

      await _press(tester);

      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('AppFeedback.failure', () {
    testWidgets('offers a retry in English and runs it', (
      WidgetTester tester,
    ) async {
      int retries = 0;
      await tester.pumpWidget(
        _screen(
          onPressed: (BuildContext context) => AppFeedback.failure(
            context,
            message: 'Could not save',
            onRetry: () => retries += 1,
          ),
        ),
      );

      await _press(tester);

      expect(find.text('Could not save'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(retries, 1);
    });

    testWidgets('uses the Arabic retry label in Arabic', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _screen(
          locale: const Locale('ar'),
          onPressed: (BuildContext context) => AppFeedback.failure(
            context,
            message: 'تعذر الحفظ',
            onRetry: () {},
          ),
        ),
      );

      await _press(tester);

      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });

    testWidgets('shows no action when there is nothing to retry', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _screen(
          onPressed: (BuildContext context) =>
              AppFeedback.failure(context, message: 'Could not save'),
        ),
      );

      await _press(tester);

      final SnackBar bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.action, isNull);
    });
  });

  group('AppLog.warn', () {
    test('writes the place and the error to the debug log', () {
      final List<String?> lines = <String?>[];
      final original = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) => lines.add(message);
      addTearDown(() => debugPrint = original);

      AppLog.warn('lib/services/x.dart', StateError('boom'));
      AppLog.warn('lib/services/x.dart');

      expect(lines, hasLength(2));
      expect(lines.first, contains('lib/services/x.dart'));
      expect(lines.first, contains('boom'));
      expect(lines.last, isNot(contains('boom')));
    });
  });
}
