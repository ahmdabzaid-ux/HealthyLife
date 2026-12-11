import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/services/app_feedback.dart';

/// The palette helpers and the three feedback bars the app shows after a save
/// or a failure.
void main() {
  group('the palette', () {
    test('light and dark differ where the look differs', () {
      expect(AppPalette.light.isDark, isFalse);
      expect(AppPalette.dark.isDark, isTrue);
      expect(AppPalette.dark.background, isNot(AppPalette.light.background));
      expect(AppPalette.dark.surface, isNot(AppPalette.light.surface));
    });

    test('a tint is a pale version of its colour', () {
      final Color tinted = AppPalette.light.tint(const Color(0xFF1E88E5));

      expect(tinted.a, lessThan(1));
      expect(AppPalette.dark.tint(const Color(0xFF1E88E5)).a,
          greaterThan(tinted.a));
    });

    test('the solid tints are opaque', () {
      expect(AppPalette.light.tintBlueSolid.a, 1);
      expect(AppPalette.dark.tintPurpleSolid.a, 1);
    });

    test('copyWith changes only what it is given', () {
      final AppPalette changed = AppPalette.light.copyWith(
        background: const Color(0xFF000000),
      );

      expect(changed.background, const Color(0xFF000000));
      expect(changed.surface, AppPalette.light.surface);
      expect(changed.isDark, AppPalette.light.isDark);
    });

    test('lerp keeps one side rather than blending', () {
      expect(AppPalette.light.lerp(AppPalette.dark, 0.2), AppPalette.light);
      expect(AppPalette.light.lerp(AppPalette.dark, 0.8), AppPalette.dark);
      expect(AppPalette.light.lerp(null, 0.8), AppPalette.light);
    });

    testWidgets('a screen reads the palette of the theme above it', (
      WidgetTester tester,
    ) async {
      late AppPalette seen;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: <ThemeExtension<dynamic>>[AppPalette.dark],
          ),
          home: Builder(
            builder: (BuildContext context) {
              seen = context.palette;
              watchAppPalette(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(seen.isDark, isTrue);
    });

    testWidgets('with no palette in the theme the light one is used', (
      WidgetTester tester,
    ) async {
      late AppPalette seen;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              seen = context.palette;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(seen.isDark, isFalse);
    });
  });

  group('the feedback bars', () {
    Future<ScaffoldMessengerState> pumpHost(WidgetTester tester) async {
      final GlobalKey<ScaffoldMessengerState> key =
          GlobalKey<ScaffoldMessengerState>();
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: key,
          locale: const Locale('en'),
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          localizationsDelegates: const <LocalizationsDelegate<Object>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );
      return key.currentState!;
    }

    testWidgets('a save shows a bar with the message', (
      WidgetTester tester,
    ) async {
      final ScaffoldMessengerState messenger = await pumpHost(tester);

      AppFeedback.savedIn(
        messenger,
        palette: AppPalette.light,
        message: 'Saved',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Saved'), findsOneWidget);
    });

    testWidgets('a save can carry an action', (WidgetTester tester) async {
      final ScaffoldMessengerState messenger = await pumpHost(tester);
      bool tapped = false;

      AppFeedback.savedIn(
        messenger,
        palette: AppPalette.light,
        message: 'Saved',
        actionLabel: 'Undo',
        onAction: () => tapped = true,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      await tester.tap(find.text('Undo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(tapped, isTrue);
    });

    testWidgets('a null messenger shows nothing instead of throwing', (
      WidgetTester tester,
    ) async {
      await pumpHost(tester);

      AppFeedback.savedIn(null, palette: AppPalette.light, message: 'Saved');
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('a failure shows its message', (WidgetTester tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext c) {
                context = c;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      AppFeedback.failure(context, message: 'That did not work');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('That did not work'), findsOneWidget);
    });

    testWidgets('a save from a context shows a bar too', (
      WidgetTester tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext c) {
                context = c;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      AppFeedback.saved(context, message: 'Saved from the screen');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Saved from the screen'), findsOneWidget);
    });
  });
}
