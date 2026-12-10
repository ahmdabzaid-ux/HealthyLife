import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/profile/password_manager_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The change-password page. The rules are checked here, before the service is
/// asked, so none of these tests need a real account.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AuthService.instance = LocalAuthService();
    AccountScope.set(null);
  });

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en')}) async {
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
        home: const PasswordManagerScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  Finder textWith(String fragment) => find.byWidgetPredicate(
    (Widget w) =>
        w is Text &&
        (w.data ?? '').toLowerCase().contains(fragment.toLowerCase()),
  );

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> fill(
    WidgetTester tester, {
    required String current,
    required String next,
    String? confirm,
  }) async {
    await tester.enterText(find.byType(TextFormField).at(0), current);
    await tester.enterText(find.byType(TextFormField).at(1), next);
    await tester.enterText(find.byType(TextFormField).at(2), confirm ?? next);
  }

  testWidgets('it opens with three password fields', (WidgetTester tester) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(find.text('Change Password'), findsOneWidget);
  });

  testWidgets('an empty form asks for the current and the new password', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await submit(tester);

    expect(textWith('current password'), findsWidgets);
    expect(textWith('new password'), findsWidgets);
  });

  testWidgets('a password shorter than eight characters is refused', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await fill(tester, current: 'Oldpass1!', next: 'Abcde1!');
    await submit(tester);

    expect(textWith('8 characters'), findsWidgets);
  });

  testWidgets('a password without a capital letter is refused', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await fill(tester, current: 'Oldpass1!', next: 'abcdefg1!');
    await submit(tester);

    expect(textWith('uppercase'), findsWidgets);
  });

  testWidgets('a password without a symbol is refused', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await fill(tester, current: 'Oldpass1!', next: 'Abcdefg1');
    await submit(tester);

    expect(textWith('special'), findsWidgets);
  });

  testWidgets('a password with a space is refused', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await fill(tester, current: 'Oldpass1!', next: 'New pass1!');
    await submit(tester);

    expect(textWith('space'), findsWidgets);
  });

  testWidgets('a new password equal to the current one is refused', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await fill(tester, current: 'Oldpass1!', next: 'Oldpass1!');
    await submit(tester);

    expect(textWith('differ'), findsWidgets);
  });

  testWidgets('a confirmation that does not match is refused', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await fill(
      tester,
      current: 'Oldpass1!',
      next: 'Newpass1!',
      confirm: 'Newpass2!',
    );
    await submit(tester);

    expect(textWith('match'), findsWidgets);
  });

  testWidgets('a valid pair passes the checks and reaches the service', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await fill(tester, current: 'Oldpass1!', next: 'Newpass1!');
    await submit(tester);

    expect(textWith('match'), findsNothing);
    expect(textWith('8 characters'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(3));
  });
}
