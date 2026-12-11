import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/screens/auth/registration_otp_screen.dart';
import 'package:healthylife/screens/auth/sign_up_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The code screen between a sign-up and the onboarding form: it carries the
/// address, counts down before it offers a new code, shows the server's own
/// message for a code it refuses, and hands a confirmed account back to the
/// sign-up.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    AuthService.instance = _FakeAuth();
  });

  tearDown(() {
    AuthService.instance = LocalAuthService();
    SecureStore.instance = const PlatformSecureStore();
    AccountScope.set(null);
  });

  _FakeAuth auth() => AuthService.instance as _FakeAuth;

  /// The screen fills a phone-sized window, so nothing it draws is offstage.
  void sizeAsPhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    Future<void> Function()? onVerified,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: RegistrationOtpScreen(
          email: 'ahmed@example.com',
          onVerified: onVerified ?? () async {},
        ),
      ),
    );
    await tester.pump();
  }

  /// Leaves the screen so its countdown timer stops before the test ends.
  Future<void> leaveScreen(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  /// The code field and the button of the code screen, even when the sign-up
  /// it came from is still in the tree underneath.
  Finder onCodeScreen(Finder matching) => find.descendant(
    of: find.byType(RegistrationOtpScreen),
    matching: matching,
  );

  Future<void> enterCode(WidgetTester tester, String code) async {
    await tester.enterText(onCodeScreen(find.byType(TextField)), code);
    await tester.pump();
  }

  Future<void> tapVerify(WidgetTester tester) async {
    await tester.tap(onCodeScreen(find.byType(ElevatedButton)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('the screen names the address and the code it wants', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    await pumpScreen(tester);

    expect(find.byType(RegistrationOtpScreen), findsOneWidget);
    expect(find.textContaining('ahmed@example.com'), findsOneWidget);
    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);

    await leaveScreen(tester);
  });

  testWidgets('the resend control counts down, then sends a new code', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    await pumpScreen(tester);

    // The sign-up just sent a code, so the control starts closed.
    expect(find.text('Resend code in 1:00'), findsOneWidget);
    expect(find.text('Resend code'), findsNothing);

    await tester.tap(find.text('Resend code in 1:00'));
    await tester.pump();
    expect(auth().resendCalls, 0, reason: 'a disabled control sends nothing');

    // A minute later it offers a new code.
    await tester.pump(const Duration(seconds: 60));
    expect(find.text('Resend code'), findsOneWidget);

    await tester.tap(find.text('Resend code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(auth().resendCalls, 1);
    expect(auth().lastEmail, 'ahmed@example.com');
    // The server's sentence, and the countdown is closed again.
    expect(find.text('تم إرسال كود جديد'), findsOneWidget);
    expect(find.text('Resend code in 1:00'), findsOneWidget);

    await tester.pump(const Duration(seconds: 60));
    await leaveScreen(tester);
  });

  testWidgets('a code the server refuses is shown in its own words', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    auth().verifyResult = const AuthResult(
      ok: false,
      message: 'كود التحقق غير صحيح أو انتهت صلاحيته',
    );
    bool handedOver = false;
    await pumpScreen(tester, onVerified: () async => handedOver = true);

    await enterCode(tester, '000000');
    await tapVerify(tester);

    expect(auth().verifyCalls, 1);
    expect(auth().lastOtp, '000000');
    expect(find.text('كود التحقق غير صحيح أو انتهت صلاحيته'), findsOneWidget);
    expect(handedOver, isFalse);
    expect(find.byType(RegistrationOtpScreen), findsOneWidget);

    await leaveScreen(tester);
  });

  testWidgets('a short code is refused before the server is asked', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    await pumpScreen(tester);

    await enterCode(tester, '123');
    await tapVerify(tester);

    expect(auth().verifyCalls, 0);
    expect(find.text('Enter the 6-digit code'), findsOneWidget);

    await leaveScreen(tester);
  });

  testWidgets('Arabic-Indic digits are accepted and sent as Latin', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    await pumpScreen(tester);

    await enterCode(tester, '١٢٣٤٥٦');
    await tapVerify(tester);

    expect(auth().verifyCalls, 1);
    expect(auth().lastOtp, '123456');

    await leaveScreen(tester);
  });

  testWidgets('a pasted code keeps its six digits and nothing else', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    await pumpScreen(tester);

    // What a paste from an email or a password manager can look like.
    await enterCode(tester, '12-34 56');
    await tapVerify(tester);

    expect(auth().verifyCalls, 1);
    expect(auth().lastOtp, '123456');

    await leaveScreen(tester);
  });

  testWidgets('the field stops at six digits', (WidgetTester tester) async {
    sizeAsPhone(tester);
    await pumpScreen(tester);

    await enterCode(tester, '1234567');

    expect(
      tester
          .widget<TextField>(onCodeScreen(find.byType(TextField)))
          .controller
          ?.text,
      '123456',
    );

    await leaveScreen(tester);
  });

  testWidgets('a confirmed code hands the account back to the sign-up', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    bool handedOver = false;
    await pumpScreen(tester, onVerified: () async => handedOver = true);

    await enterCode(tester, '123456');
    await tapVerify(tester);

    expect(auth().verifyCalls, 1);
    expect(auth().lastOtp, '123456');
    expect(handedOver, isTrue);

    await leaveScreen(tester);
  });

  testWidgets('it reads right to left in Arabic', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    await pumpScreen(tester, locale: const Locale('ar'));

    expect(find.text('تأكيد بريدك الإلكتروني'), findsOneWidget);
    expect(find.textContaining('ahmed@example.com'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await leaveScreen(tester);
  });

  testWidgets('in dark mode it sits on the dark surface with light text', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    // main.dart sets the palette for the theme it is about to show; the plain
    // colour constants the layout reads follow it from there.
    AppPalette.current = AppPalette.dark;
    addTearDown(() => AppPalette.current = AppPalette.light);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        themeAnimationDuration: Duration.zero,
        home: RegistrationOtpScreen(
          email: 'ahmed@example.com',
          onVerified: () async {},
        ),
      ),
    );
    await tester.pump();

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      AppPalette.dark.surface,
    );
    expect(
      tester.widget<Text>(find.text('Verify your email')).style?.color,
      AppPalette.dark.text,
    );
    expect(
      tester.widget<Text>(find.text('Resend code in 1:00')).style?.color,
      isNot(AppPalette.dark.surface),
    );

    await leaveScreen(tester);
  });

  testWidgets('sign-up carries on into the code screen and shows a refusal', (
    WidgetTester tester,
  ) async {
    sizeAsPhone(tester);
    auth().signUpResult = const AuthResult(
      ok: false,
      error: AuthError.registrationPendingVerification,
      message: 'تم إرسال كود التحقق إلى بريدك الإلكتروني',
    );
    auth().verifyResult = const AuthResult(
      ok: false,
      message: 'كود التحقق غير صحيح أو انتهت صلاحيته',
    );

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        supportedLocales: <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: SignUpScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await fillSignUpForm(tester);
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The sign-up did not end: the code screen took over.
    expect(auth().signUpCalls, 1);
    expect(find.byType(RegistrationOtpScreen), findsOneWidget);
    expect(
      onCodeScreen(find.textContaining('ahmed@example.com')),
      findsOneWidget,
    );

    // The wrong code stays on this screen with the server's message.
    await enterCode(tester, '111111');
    await tapVerify(tester);

    expect(find.text('كود التحقق غير صحيح أو انتهت صلاحيته'), findsOneWidget);
    expect(find.byType(RegistrationOtpScreen), findsOneWidget);

    await leaveScreen(tester);
  });
}

/// Fills the sign-up form with values the app accepts, the way a person would:
/// the date comes from the picker the field opens.
Future<void> fillSignUpForm(WidgetTester tester) async {
  final Finder fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), 'Ahmed');
  await tester.enterText(fields.at(1), 'Abouzeid');
  await tester.enterText(fields.at(3), '01013540817');
  await tester.enterText(fields.at(4), 'ahmed@example.com');
  await tester.enterText(fields.at(5), 'Secret123!');
  await tester.enterText(fields.at(6), 'Secret123!');
  await tester.pump();

  await tester.tap(fields.at(2));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

class _FakeAuth extends AuthService {
  AuthResult signUpResult = const AuthResult(ok: false);
  AuthResult verifyResult = const AuthResult(ok: true);
  AuthResult resendResult = const AuthResult(
    ok: true,
    message: 'تم إرسال كود جديد',
  );

  int signUpCalls = 0;
  int verifyCalls = 0;
  int resendCalls = 0;
  String? lastEmail;
  String? lastOtp;

  @override
  bool get isServerConnected => true;

  @override
  Account? get currentAccount => null;

  @override
  Duration get pauseRemaining => Duration.zero;

  @override
  String? lastSessionIssue;

  @override
  void clearSessionIssue() => lastSessionIssue = null;

  @override
  Future<Account?> restoreSession() async => null;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String dateOfBirth,
    required String password,
  }) async {
    signUpCalls += 1;
    lastEmail = email;
    return signUpResult;
  }

  @override
  Future<AuthResult> verifyRegistrationOtp({
    required String email,
    required String otp,
  }) async {
    verifyCalls += 1;
    lastEmail = email;
    lastOtp = otp;
    return verifyResult;
  }

  @override
  Future<AuthResult> resendRegistrationOtp({required String email}) async {
    resendCalls += 1;
    lastEmail = email;
    return resendResult;
  }

  @override
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => false;

  @override
  Future<void> signOut() async {}

  @override
  Future<bool> deleteCurrentAccount({required String password}) async => false;
}
