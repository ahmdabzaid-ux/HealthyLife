import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_locale.dart';
import 'package:healthylife/screens/profile/settings_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/settings/unit_preferences.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The settings page: every row, the two choices that are stored on the device,
/// and the two confirmations that end a session or an account.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AuthService.instance = LocalAuthService();
    AccountScope.set(null);
    AppLocale.current.value = const Locale('en');
  });

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en')}) async {
    tester.view.physicalSize = const Size(900, 2600);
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
        home: const SettingsScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('every row is on the page', (WidgetTester tester) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    for (final String row in <String>[
      'Language',
      'Appearance',
      'Notifications',
      'Units',
      'Password Manager',
      'About',
      'Privacy & Terms',
    ]) {
      expect(find.text(row), findsOneWidget, reason: 'the $row row is missing');
    }
  });

  testWidgets('the language dialog offers both languages and closes', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Language'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('English'), findsWidgets);

    await tester.tap(find.text('العربية'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(AlertDialog), findsNothing);
    expect(AppLocale.current.value.languageCode, 'ar');
  });

  testWidgets('the units dialog stores the choice', (WidgetTester tester) async {
    await pump(tester);

    await tester.tap(find.text('Units'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('lb and in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final UnitPreferences units = await UnitPreferences.load();
    expect(units.metric, isFalse);
  });

  testWidgets('the appearance row opens the theme picker', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Appearance'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('signing out asks first and can be cancelled', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tester.tap(
      find.byWidgetPredicate(
        (Widget w) => w is Text && (w.data ?? '').toLowerCase() == 'log out',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('deleting the account asks for the password first', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tester.tap(
      find.byWidgetPredicate(
        (Widget w) =>
            w is Text && (w.data ?? '').toLowerCase().contains('delete account'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.text('الإعدادات'), findsWidgets);
  });
}
