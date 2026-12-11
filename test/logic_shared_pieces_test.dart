import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/latin_digits_localizations.dart';
import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/common/app_format.dart';
import 'package:healthylife/services/storage/data_integrity.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/retention.dart';
import 'package:healthylife/services/storage/secure_store.dart';

/// The small shared pieces the rest of the app leans on: digits, palette,
/// stored JSON, retention and the in-memory secure store.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('appLatinDigits', () {
    test('turns Arabic-Indic digits into the Latin ones the app prints', () {
      expect(appLatinDigits('٧ ديسمبر ٢٠٠٦'), '7 ديسمبر 2006');
      expect(appLatinDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    });

    test('leaves text that is already Latin alone', () {
      expect(appLatinDigits('7 December 2006'), '7 December 2006');
      expect(appLatinDigits(''), '');
    });
  });

  group('LatinDigitsMaterialLocalizations', () {
    late LatinDigitsMaterialLocalizations localizations;

    setUp(() {
      localizations = const LatinDigitsMaterialLocalizations(
        DefaultMaterialLocalizations(),
      );
    });

    test('dates and numbers come out in Latin digits', () {
      final DateTime date = DateTime(2006, 12, 7);

      expect(
        localizations.formatYear(date),
        appLatinDigits(
          const DefaultMaterialLocalizations().formatYear(date),
        ),
      );
      expect(
        localizations.formatDecimal(1234),
        const DefaultMaterialLocalizations().formatDecimal(1234),
      );
      expect(
        localizations.formatMediumDate(date),
        appLatinDigits(
          const DefaultMaterialLocalizations().formatMediumDate(date),
        ),
      );
      expect(
        localizations.formatTimeOfDay(const TimeOfDay(hour: 9, minute: 5)),
        appLatinDigits(
          const DefaultMaterialLocalizations().formatTimeOfDay(
            const TimeOfDay(hour: 9, minute: 5),
          ),
        ),
      );
    });

    test('the words the picker shows are passed through unchanged', () {
      const DefaultMaterialLocalizations inner = DefaultMaterialLocalizations();

      expect(localizations.cancelButtonLabel, inner.cancelButtonLabel);
      expect(localizations.okButtonLabel, inner.okButtonLabel);
      expect(localizations.backButtonTooltip, inner.backButtonTooltip);
    });
  });

  group('AppPalette', () {
    test('light and dark are both complete and tell themselves apart', () {
      expect(AppPalette.light.isDark, isFalse);
      expect(AppPalette.dark.isDark, isTrue);
      expect(AppPalette.light.background, isNot(AppPalette.dark.background));
      expect(AppPalette.light.text, isNot(AppPalette.dark.text));
    });

    test('a copy keeps everything it was not asked to change', () {
      final AppPalette copy = AppPalette.light.copyWith(primary: Colors.black);

      expect(copy.primary, Colors.black);
      expect(copy.background, AppPalette.light.background);
      expect(copy.isDark, AppPalette.light.isDark);
    });

    test('lerp lands on the endpoints and moves between them', () {
      expect(
        AppPalette.light.lerp(AppPalette.dark, 0).background,
        AppPalette.light.background,
      );
      expect(
        AppPalette.light.lerp(AppPalette.dark, 1).background,
        AppPalette.dark.background,
      );
      // The theme switches instantly, so a blend picks the nearest palette.
      expect(AppPalette.light.lerp(AppPalette.dark, 0.25).isDark, isFalse);
      expect(AppPalette.light.lerp(AppPalette.dark, 0.75).isDark, isTrue);
      expect(AppPalette.light.lerp(null, 1).isDark, isFalse);
    });

    testWidgets('a screen with no palette in the theme gets the light one', (
      WidgetTester tester,
    ) async {
      late AppPalette found;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              found = context.palette;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(found.isDark, AppPalette.light.isDark);
      expect(found.background, AppPalette.light.background);
    });
  });

  group('stored JSON', () {
    test('a workout session survives a round trip', () {
      final WorkoutSession session = WorkoutSession(
        id: 'w1',
        splitId: 'bro_split',
        splitTitleEn: 'Bro Split',
        splitTitleAr: 'برو سبليت',
        dayTitleEn: 'Chest Day',
        dayTitleAr: 'تمارين الصدر',
        startedAt: DateTime(2026, 12, 10, 18, 30),
        finishedAt: DateTime(2026, 12, 10, 19, 15),
        status: WorkoutSessionStatus.partiallyCompleted,
        calories: 240,
        exercises: const <WorkoutSessionExercise>[
          WorkoutSessionExercise(
            id: 'bench',
            nameEn: 'Bench Press',
            nameAr: 'ضغط الصدر',
            muscleEn: 'Chest',
            muscleAr: 'الصدر',
            equipmentEn: 'Barbell',
            equipmentAr: 'بار',
            sets: 3,
            reps: '8–12',
            restSeconds: 90,
            isCompleted: true,
          ),
        ],
      );

      final WorkoutSession copy = WorkoutSession.fromJson(session.toJson());

      expect(copy.id, session.id);
      expect(copy.status, WorkoutSessionStatus.partiallyCompleted);
      expect(copy.startedAt, session.startedAt);
      expect(copy.finishedAt, session.finishedAt);
      expect(copy.calories, 240);
      expect(copy.exercises.single.nameAr, 'ضغط الصدر');
      expect(copy.completedExercises, 1);
      expect(copy.completionRatio, 1);
    });

    test('a workout session with nothing in it still reads', () {
      final WorkoutSession copy = WorkoutSession.fromJson(<String, dynamic>{});

      expect(copy.id, '');
      expect(copy.status, WorkoutSessionStatus.completed);
      expect(copy.exercises, isEmpty);
      expect(copy.completionRatio, 0);
      expect(copy.finishedAt, isNull);
      expect(copy.startedAt, DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('a cardio session survives a round trip, nulls included', () {
      final CardioSession session = CardioSession(
        id: 'c1',
        activityId: 'running_outdoor',
        activityTitleEn: 'Running',
        activityTitleAr: 'الجري',
        minutes: 30,
        recordedAt: DateTime(2026, 12, 10, 7),
        met: 9.8,
      );

      final CardioSession copy = CardioSession.fromJson(session.toJson());

      expect(copy.id, 'c1');
      expect(copy.met, 9.8);
      expect(copy.recordedAt, session.recordedAt);
      expect(copy.calories, isNull);
      expect(copy.distanceKm, isNull);
    });

    test('a cardio session with nothing in it still reads', () {
      final CardioSession copy = CardioSession.fromJson(<String, dynamic>{});

      expect(copy.id, '');
      expect(copy.minutes, 0);
      expect(copy.met, 0);
      expect(copy.calories, isNull);
    });

    test('copyWith keeps what it is not asked to change, and can clear a distance', () {
      final CardioSession session = CardioSession(
        id: 'c1',
        activityId: 'cycling',
        activityTitleEn: 'Cycling',
        activityTitleAr: 'الدراجة',
        minutes: 20,
        recordedAt: DateTime(2026, 12, 10),
        met: 7.5,
        distanceKm: 8.4,
        calories: 150,
        weightKg: 70,
      );

      final CardioSession longer = session.copyWith(minutes: 45);
      expect(longer.minutes, 45);
      expect(longer.id, 'c1');
      expect(longer.distanceKm, 8.4);
      expect(longer.calories, 150);

      final CardioSession cleared = session.copyWith(clearDistance: true);
      expect(cleared.distanceKm, isNull);
      expect(cleared.weightKg, 70);
    });
  });

  group('Retention', () {
    test('a log inside the window is kept and one outside is dropped', () {
      final DateTime now = DateTime(2026, 12, 10);

      expect(Retention.keepsDailyLog(now, now: now), isTrue);
      expect(
        Retention.keepsDailyLog(now.subtract(const Duration(days: 700)), now: now),
        isTrue,
      );
      expect(
        Retention.keepsDailyLog(now.subtract(const Duration(days: 800)), now: now),
        isFalse,
      );
    });
  });

  group('DataIntegrity', () {
    test('a recovered problem is history but not something to show', () {
      final DataIntegrity integrity = DataIntegrity();

      integrity.report(
        const DataIssue(area: 'المياه', recovered: true, cause: 'backup restored'),
      );

      expect(integrity.history, hasLength(1));
      expect(integrity.hasPending, isFalse);
      expect(integrity.next, isNull);
    });

    test('lost data is queued and shown one at a time', () {
      final DataIntegrity integrity = DataIntegrity();
      int notifications = 0;
      integrity.addListener(() => notifications += 1);

      integrity.report(const DataIssue(area: 'النوم', recovered: false));
      integrity.report(const DataIssue(area: 'المياه', recovered: false));

      expect(integrity.hasPending, isTrue);
      expect(integrity.next!.area, 'النوم');
      expect(notifications, 2);

      integrity.dismiss();
      expect(integrity.next!.area, 'المياه');
      integrity.dismiss();
      expect(integrity.hasPending, isFalse);
      // Dismissing when nothing is left does nothing at all.
      integrity.dismiss();
      expect(integrity.history, hasLength(2));
    });

    test('clear forgets the history too', () {
      final DataIntegrity integrity = DataIntegrity()
        ..report(const DataIssue(area: 'المياه', recovered: false))
        ..clear();

      expect(integrity.hasPending, isFalse);
      expect(integrity.history, isEmpty);
    });
  });

  group('PrefsCache', () {
    setUp(PrefsCache.clear);
    tearDown(PrefsCache.clear);

    test('a stored value comes back with its own type only', () {
      PrefsCache.put('a@1', <String>['x']);

      expect(PrefsCache.get<List<String>>('a@1'), <String>['x']);
      expect(PrefsCache.get<String>('a@1'), isNull);
      expect(PrefsCache.get<List<String>>('missing'), isNull);
    });

    test('one key can be dropped, and so can a whole account', () {
      PrefsCache.put('a@1', 'one');
      PrefsCache.put('a@2', 'two');
      PrefsCache.put('b@1', 'three');

      PrefsCache.invalidate('a@1');
      expect(PrefsCache.get<String>('a@1'), isNull);
      expect(PrefsCache.get<String>('a@2'), 'two');

      PrefsCache.invalidatePrefix('a@');
      expect(PrefsCache.get<String>('a@2'), isNull);
      expect(PrefsCache.get<String>('b@1'), 'three');
    });
  });

  group('InMemorySecureStore', () {
    test('keeps, replaces and deletes a value', () async {
      final InMemorySecureStore store = InMemorySecureStore(
        <String, String>{'session': 'one'},
      );

      expect(await store.read('session'), 'one');
      expect(await store.read('nothing'), isNull);

      await store.write('session', 'two');
      expect(await store.read('session'), 'two');

      await store.delete('session');
      expect(await store.read('session'), isNull);
    });
  });
}
