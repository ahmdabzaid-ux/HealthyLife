# HealthyLife

A Flutter app for tracking daily health: water, sleep, nutrition, workouts and
cardio, with a progress section that turns the logs into charts and a monthly
PDF report. The interface is bilingual: Modern Standard Arabic (right to left)
and English.

## What the app does

- **Water**: a daily goal, one-tap logging, and a ring that animates to the new
  total.
- **Sleep**: bedtime and wake-up records with quality and notes, a sleep goal,
  and the nights you have logged.
- **Nutrition**: food search over a local catalogue, custom foods and
  favourites, meals, calorie and macro goals, and a camera photo on a food
  entry.
- **Workouts**: five training plans (Bro Split, Arnold, Push/Pull/Legs,
  Anterior/Posterior, Upper/Lower) with the exercises and photos for each day,
  session logging, cardio activities, and history.
- **Progress**: weight tracking with a goal line, exercise/nutrition/water/sleep
  analytics, goals, a monthly report with PDF export, and BMI from the profile
  height.
- **Profile and settings**: account and sign-in, targets, Arabic/English,
  light/dark/system theme, notification settings, and local reminders.

## Running it

Needs Flutter 3.47 or newer (Dart 3.13.5 or newer). Targets Android and iOS.

```
flutter pub get
flutter run
```

## Checks

```
flutter analyze
flutter test
```

## Layout

```
lib/
  app/       theme, palette, strings, locale, theme mode
  models/    records, the training plans and the workout catalogue
  screens/   one folder per section: auth, home, water, sleep, nutrition,
             workouts, progress, profile
  services/  repositories, storage and reminders
  widgets/   shared widgets
assets/
  fonts/cairo/  the Arabic interface font (SIL Open Font License)
  workouts/     plan images and exercise photos
test/           unit and widget tests; fakes live under test/support
```

## Storage

Everything is stored on the device today: SharedPreferences for the lists and
settings, and `flutter_secure_storage` for the profile and account records. The
`Local*` repositories sit behind interfaces, so a server implementation can
replace them without touching the screens.
