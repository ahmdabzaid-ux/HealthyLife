import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/profile/help_screen.dart';
import 'package:healthylife/screens/profile/legal_screen.dart';
import 'package:healthylife/screens/profile/profile_details_screen.dart';
import 'package:healthylife/screens/profile/profile_screen.dart';
import 'package:healthylife/screens/profile/settings_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The profile hub: the identity block, the six rows, and where each row goes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AuthService.instance = LocalAuthService();
    AccountScope.set(null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall call) async => Directory.systemTemp.path,
        );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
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
        home: const ProfileScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  Future<void> open(WidgetTester tester, String row) async {
    await tester.tap(find.text(row));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('the hub shows its rows and the five tabs', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(ProfileScreen), findsOneWidget);
    for (final String row in <String>[
      'Profile',
      'Saved meals',
      'Privacy Policy',
      'Settings',
      'Help',
    ]) {
      expect(find.text(row), findsOneWidget, reason: 'the $row row is missing');
    }
  });

  testWidgets('the saved name is shown instead of the placeholder', (
    WidgetTester tester,
  ) async {
    await ProfileDataStore.save(
      const ProfileData(
        fullName: 'أحمد أبوزيد',
        phoneNumber: '01013540817',
        emailAddress: 'ahmed@example.com',
        dateOfBirth: '2004-05-06',
      ),
    );

    await pump(tester);

    expect(find.text('أحمد أبوزيد'), findsWidgets);
  });

  testWidgets('the profile row opens the details page', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await open(tester, 'Profile');

    expect(find.byType(ProfileDetailsScreen), findsOneWidget);
  });

  testWidgets('the settings row opens settings', (WidgetTester tester) async {
    await pump(tester);

    await open(tester, 'Settings');

    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('the help row opens help', (WidgetTester tester) async {
    await pump(tester);

    await open(tester, 'Help');

    expect(find.byType(HelpScreen), findsOneWidget);
  });

  testWidgets('the privacy row opens the legal page', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await open(tester, 'Privacy Policy');

    expect(find.byType(LegalScreen), findsOneWidget);
  });

  testWidgets('logging out asks first and can be cancelled', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tester.tap(
      find.byWidgetPredicate(
        (Widget w) => w is Text && (w.data ?? '').toLowerCase().contains('log'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('it renders in Arabic with the rows in the other order', (
    WidgetTester tester,
  ) async {
    await pump(tester, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.text('الملف الشخصي'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.text('الملف الشخصي').first)),
      TextDirection.rtl,
    );
  });
}
