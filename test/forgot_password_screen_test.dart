import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/auth/forgot_password_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The reset-password page: it checks the address and says that nothing is sent
/// yet, because the reset endpoint is not connected.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
  });

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en')}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const ForgotPasswordScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, String email) async {
    await tester.enterText(find.byType(TextField), email);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
  }

  testWidgets('the page asks for an email address', (WidgetTester tester) async {
    await pump(tester);

    expect(find.byType(Form), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('an empty address is refused and nothing is sent', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await submit(tester, '');

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('an address without a domain is refused', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await submit(tester, 'ahmed@');
    expect(find.byType(SnackBar), findsNothing);

    await submit(tester, 'ahmed.example.com');
    expect(find.byType(SnackBar), findsNothing);

    await submit(tester, 'ah med@example.com');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a valid address gets the not-connected message', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await submit(tester, 'ahmed@example.com');

    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('it works the same in Arabic', (WidgetTester tester) async {
    await pump(tester, locale: const Locale('ar'));

    await submit(tester, 'ahmed@example.com');

    expect(find.byType(SnackBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the way back closes the page', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ForgotPasswordScreen(),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);

    await tester.tap(find.text('Back to Log In').first);
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordScreen), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}
