import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/auth/login_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The sign-in screen: it shows the form, and it can be closed.
///
/// The second part is the one that used to fail: dispose() called
/// super.dispose() before the password controller, and once more at the end,
/// so every disposal - a successful sign-in replaces this screen, and so does
/// leaving it - tripped the framework's lifecycle assertion in debug builds.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        supportedLocales: <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: LoginScreen(),
      ),
    );
    await tester.pump();
  }

  testWidgets('it shows the sign-in form', (WidgetTester tester) async {
    await pump(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Welcome back!'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('closing it disposes its controllers cleanly', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    // What a successful sign-in does to this screen, and what the back arrow
    // does to any screen: it leaves the tree.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
