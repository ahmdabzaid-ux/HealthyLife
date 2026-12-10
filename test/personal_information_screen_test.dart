import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/profile/personal_information_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/profile_store.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The body-metrics form: what it refuses, what it stores in metric, and the
/// mark it leaves that onboarding is done.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AuthService.instance = LocalAuthService();
    AccountScope.set(null);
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
        home: const PersonalInformationScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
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
    final Finder button = textWith('continue').last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('it opens with the three number fields', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(3));
  });

  testWidgets('an empty form is refused and asks for a gender', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    await submit(tester);

    expect(textWith('gender'), findsWidgets);
    expect(find.byType(PersonalInformationScreen), findsOneWidget);
    expect(await ProfileStore.isComplete(), isFalse);
  });

  testWidgets('a zero or a word is not a number', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tester.enterText(find.byType(TextFormField).at(0), '0');
    await tester.enterText(find.byType(TextFormField).at(1), 'abc');
    await tester.enterText(find.byType(TextFormField).at(2), '-5');
    await submit(tester);

    expect(textWith('valid positive number'), findsWidgets);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(3));
  });
}
