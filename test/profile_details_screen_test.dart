import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/profile/edit_profile_screen.dart';
import 'package:healthylife/screens/profile/profile_details_screen.dart';
import 'package:healthylife/screens/profile/settings_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The read-only profile page: it shows what was saved, and it opens the two
/// pages that change it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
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
    tester.view.physicalSize = const Size(1000, 3000);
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
        home: const ProfileDetailsScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an empty profile still opens, with its fields empty', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(ProfileDetailsScreen), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('what was saved is what is shown', (WidgetTester tester) async {
    await ProfileDataStore.save(
      const ProfileData(
        fullName: 'أحمد أبوزيد',
        phoneNumber: '01013540817',
        emailAddress: 'ahmed@example.com',
        dateOfBirth: '2004-05-06',
        heightCm: 178,
        currentWeightKg: 72,
        targetWeightKg: 68,
      ),
    );

    await pump(tester);

    bool showsValue(String needle) {
      final inText = tester
          .widgetList<Text>(find.byType(Text))
          .any((Text w) => (w.data ?? w.textSpan?.toPlainText() ?? '').contains(needle));
      final inSelectable = tester
          .widgetList<SelectableText>(find.byType(SelectableText))
          .any((SelectableText w) => (w.data ?? '').contains(needle));
      return inText || inSelectable;
    }

    expect(showsValue('أحمد أبوزيد'), isTrue);
    expect(showsValue('notAddedYet'), isFalse);
  });

  testWidgets('the page opens in Arabic as well', (
    WidgetTester tester,
  ) async {
    await pump(tester, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(ProfileDetailsScreen), findsOneWidget);
  });

  testWidgets('edit opens the edit page', (WidgetTester tester) async {
    await pump(tester);

    await tester.tap(find.byType(ElevatedButton).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(EditProfileScreen), findsOneWidget);
  });

  testWidgets('settings opens the settings page', (WidgetTester tester) async {
    await pump(tester);

    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(SettingsScreen), findsOneWidget);
  });
}
