import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app/app_locale.dart';
import 'app/app_palette.dart';
import 'app/app_theme.dart';
import 'app/app_theme_mode.dart';
import 'app/latin_digits_localizations.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/personal_information_screen.dart';
import 'services/api/api_auth_service.dart';
import 'services/auth_service.dart';
import 'services/profile_store.dart';
import 'services/reminders/reminder_coordinator.dart';
import 'services/settings/unit_preferences.dart';
import 'services/reminders/reminder_scheduler.dart';
import 'services/storage/data_integrity.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Accounts live on the backend from here on: sign-in, sign-up and the tokens
  // all go through the API. The screens keep talking to AuthService.instance.
  AuthService.instance = ApiAuthService();

  // Restore the saved session (only when "remember me" was checked) before the
  // first frame, so a signed-in user does not land on the login screen again.
  // The account comes first because its language and its data scope are needed
  // before anything reads preferences.
  final account = await AuthService.instance.restoreSession();
  await AppLocale.load();
  await AppThemeMode.load();
  await UnitPreferences.load();

  Widget start = const LoginScreen();
  if (account != null) {
    start = await ProfileStore.isComplete()
        ? const HomeScreen()
        : const PersonalInformationScreen();
  }

  runApp(HealthyLifeApp(home: start));

  // Reminders are not needed for the first frame. Loading the timezone database
  // and rescheduling every reminder used to hold the launch for hundreds of
  // milliseconds, so it now runs once the first frame is on screen.
  unawaited(_startReminders(signedIn: account != null));
}

Future<void> _startReminders({required bool signedIn}) async {
  await ReminderScheduler.instance.init();
  // Only a signed-in account owns reminders. Syncing without one would read the
  // guest defaults and cancel the reminders the account still wants.
  if (!signedIn) return;
  await ReminderCoordinator.sync();
}

class HealthyLifeApp extends StatefulWidget {
  const HealthyLifeApp({super.key, this.home = const LoginScreen()});

  final Widget home;

  @override
  State<HealthyLifeApp> createState() => _HealthyLifeAppState();
}

class _HealthyLifeAppState extends State<HealthyLifeApp>
    with WidgetsBindingObserver {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    DataIntegrity.instance.addListener(_showDataIssue);
    // Data read before the first frame can already have failed; the message
    // waits here until there is a screen to show it on.
    WidgetsBinding.instance.addPostFrameCallback((_) => _showDataIssue());
  }

  @override
  void dispose() {
    DataIntegrity.instance.removeListener(_showDataIssue);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Tells the user once when saved data could not be recovered, instead of
  /// letting it disappear without a word.
  void _showDataIssue() {
    if (!mounted || !DataIntegrity.instance.hasPending) return;
    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    final bool isArabic = AppLocale.current.value.languageCode == 'ar';
    final message = isArabic
        ? 'تعذّر استرجاع بعض البيانات المحفوظة على هذا الجهاز، وقد تظهر بيانات ناقصة.'
        : 'Some saved data on this device could not be recovered, so parts of it may be missing.';
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
      ),
    );
    DataIntegrity.instance.dismiss();
  }

  /// "Follow the system" has to repaint when the system itself changes.
  @override
  void didChangePlatformBrightness() => setState(() {});

  Brightness get _brightness {
    switch (AppThemeMode.current.value) {
      case ThemeMode.light:
        return Brightness.light;
      case ThemeMode.dark:
        return Brightness.dark;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLocale.current,
      builder: (context, locale, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AppThemeMode.current,
          builder: (context, themeMode, _) {
            // The palette is set before MaterialApp builds, so every screen
            // that rebuilds below it reads the new colours in the same frame.
            AppPalette.current = _brightness == Brightness.dark
                ? AppPalette.dark
                : AppPalette.light;

            return MaterialApp(
              title: 'HealthyLife',
              scaffoldMessengerKey: _messengerKey,
              debugShowCheckedModeBanner: false,
              locale: locale,
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: const [
                // Arabic dates with Latin digits, so the date picker matches
                // the numbers the rest of the app prints.
                LatinDigitsMaterialLocalizationsDelegate(),
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              // Colours switch in one frame instead of blending over 200ms.
              themeAnimationDuration: Duration.zero,
              home: widget.home,
            );
          },
        );
      },
    );
  }
}
