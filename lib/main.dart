import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app/app_locale.dart';
import 'app/app_palette.dart';
import 'app/app_theme.dart';
import 'app/app_theme_mode.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/personal_information_screen.dart';
import 'services/auth_service.dart';
import 'services/profile_store.dart';
import 'services/reminders/reminder_coordinator.dart';
import 'services/reminders/reminder_scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Restore the saved session (only when "remember me" was checked) before the
  // first frame, so a signed-in user does not land on the login screen again.
  // The account comes first because its language and its data scope are needed
  // before anything reads preferences.
  final account = await AuthService.instance.restoreSession();
  await AppLocale.load();
  await AppThemeMode.load();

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

class HealthyLifeApp extends StatelessWidget {
  const HealthyLifeApp({super.key, this.home = const LoginScreen()});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLocale.current,
      builder: (context, locale, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AppThemeMode.current,
          builder: (context, themeMode, _) {
            return MaterialApp(
              title: 'HealthyLife',
              debugShowCheckedModeBanner: false,
              locale: locale,
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              // The palette switches with the theme, not over 200ms of blended
              // colours, so the change lands in one frame.
              themeAnimationDuration: Duration.zero,
              builder: (context, child) {
                AppPalette.current = Theme.of(context).brightness == Brightness.dark
                    ? AppPalette.dark
                    : AppPalette.light;
                return child ?? const SizedBox.shrink();
              },
              home: home,
            );
          },
        );
      },
    );
  }
}
