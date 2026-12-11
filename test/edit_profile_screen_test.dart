import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/profile/edit_profile_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The edit page: what it starts with, what it refuses, and what it saves.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const ProfileData saved = ProfileData(
    fullName: 'Ahmed Abouzeid',
    phoneNumber: '01013540817',
    emailAddress: 'ahmed@example.com',
    dateOfBirth: '06/05/2004',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AuthService.instance = LocalAuthService();
    AccountScope.set(null);
  });

  Future<void> pump(
    WidgetTester tester, {
    ProfileData initial = saved,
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
        home: EditProfileScreen(initialProfile: initial),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('it starts with the saved values in the fields', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(4));
    expect(find.text('Ahmed Abouzeid'), findsOneWidget);
    expect(find.text('01013540817'), findsOneWidget);
    expect(find.text('ahmed@example.com'), findsOneWidget);
    expect(find.text('06/05/2004'), findsOneWidget);
  });

  testWidgets('an empty name is refused', (WidgetTester tester) async {
    await pump(tester);

    await tester.enterText(find.byType(TextFormField).at(0), '');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Please enter your name.'), findsOneWidget);
    expect(find.byType(EditProfileScreen), findsOneWidget);
  });

  testWidgets('a bad email is refused', (WidgetTester tester) async {
    await pump(tester);

    await tester.enterText(find.byType(TextFormField).at(2), 'not-an-email');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('valid email'), findsOneWidget);
  });

  testWidgets('a good save stores the values and closes the page', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Ahmed A.');
    await tester.enterText(find.byType(TextFormField).at(1), '01111111111');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final ProfileData stored = await ProfileDataStore.load();
    expect(stored.fullName, 'Ahmed A.');
    expect(stored.phoneNumber, '01111111111');
    expect(find.byType(EditProfileScreen), findsNothing);
  });

  testWidgets('the birth date picker opens', (WidgetTester tester) async {
    await pump(tester);

    await tester.tap(find.byType(TextFormField).at(3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(4));
  });
}
