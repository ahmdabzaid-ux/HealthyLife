import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/models/workout_models.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/workouts/cardio_math.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_cardio_session_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/workout_catalog.dart';

CardioSession _session({
  String id = 'c1',
  int minutes = 30,
  DateTime? recordedAt,
  int? calories,
}) => CardioSession(
  id: id,
  activityId: 'running',
  activityTitleEn: 'Outdoor run',
  activityTitleAr: 'جري خارجي',
  minutes: minutes,
  recordedAt: recordedAt ?? DateTime(2026, 12, 6, 18),
  met: 9.3,
  calories: calories,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
    PrefsCache.clear();
  });

  tearDown(() => AccountScope.set(null));

  group('the cardio catalogue', () {
    final activities = WorkoutCatalog.cardioActivities;

    test('ships 24 activities across the three categories', () {
      expect(activities.length, 24);
      expect(
        activities.where((a) => a.category == CardioCategory.indoor).length,
        8,
      );
      expect(
        activities.where((a) => a.category == CardioCategory.outdoor).length,
        7,
      );
      expect(
        activities.where((a) => a.category == CardioCategory.bodyweight).length,
        9,
      );
    });

    test('every activity carries what the card shows', () {
      final ids = <String>{};
      for (final activity in activities) {
        expect(
          ids.add(activity.id),
          isTrue,
          reason: 'duplicate ${activity.id}',
        );
        expect(activity.titleEn.trim(), isNotEmpty);
        expect(activity.titleAr.trim(), isNotEmpty);
        expect(activity.descriptionEn.trim(), isNotEmpty);
        expect(activity.descriptionAr.trim(), isNotEmpty);
        expect(activity.goalEn.trim(), isNotEmpty);
        expect(activity.goalAr.trim(), isNotEmpty);
        expect(activity.met, greaterThan(0));
        expect(activity.metCode.trim(), isNotEmpty);
        expect(activity.minMinutes, lessThan(activity.maxMinutes));
        expect(activity.minMinutes, greaterThanOrEqualTo(5));
        expect(activity.maxMinutes, lessThanOrEqualTo(300));
      }
    });

    test('the intensity label follows the MET value', () {
      for (final activity in activities) {
        final expected = activity.met < 4
            ? CardioIntensity.light
            : activity.met < 8
            ? CardioIntensity.moderate
            : CardioIntensity.high;
        expect(
          activity.intensity,
          expected,
          reason: '${activity.id} at MET ${activity.met}',
        );
      }
    });

    test(
      'no activity carries a photo yet, so the card falls back to its icon',
      () {
        for (final activity in activities) {
          expect(activity.imageAsset, isNull, reason: activity.id);
        }
      },
    );
  });

  group('filtering', () {
    final activities = WorkoutCatalog.cardioActivities;

    test('search matches the English and the Arabic name', () {
      expect(
        filterCardioActivities(
          activities: activities,
          query: 'burpee',
        ).map((a) => a.id),
        contains('burpees'),
      );
      expect(
        filterCardioActivities(
          activities: activities,
          query: 'بيربي',
        ).map((a) => a.id),
        contains('burpees'),
      );
      expect(
        filterCardioActivities(
          activities: activities,
          query: '  running  ',
        ).map((a) => a.id),
        contains('treadmill_run'),
      );
      expect(
        filterCardioActivities(activities: activities, query: 'zzz'),
        isEmpty,
      );
    });

    test('the category and the intensity filters work together', () {
      final bodyweightHigh = filterCardioActivities(
        activities: activities,
        category: CardioCategory.bodyweight,
        intensity: CardioIntensity.high,
      );
      expect(bodyweightHigh, isNotEmpty);
      for (final activity in bodyweightHigh) {
        expect(activity.category, CardioCategory.bodyweight);
        expect(activity.intensity, CardioIntensity.high);
      }

      final indoorLight = filterCardioActivities(
        activities: activities,
        category: CardioCategory.indoor,
        intensity: CardioIntensity.light,
      );
      expect(indoorLight.map((a) => a.id), <String>['treadmill_walk']);

      final combined = filterCardioActivities(
        activities: activities,
        query: 'walk',
        category: CardioCategory.outdoor,
      );
      expect(
        combined.map((a) => a.id),
        containsAll(<String>['walking', 'hiking']),
      );
      expect(
        combined.every((a) => a.category == CardioCategory.outdoor),
        isTrue,
      );
    });

    test('no filter shows the whole catalogue', () {
      expect(filterCardioActivities(activities: activities).length, 24);
    });
  });

  group('calories', () {
    test('follows 0.0175 x MET x kg x minutes', () {
      // 0.0175 x 9.3 x 80 x 30 = 390.6
      expect(cardioCalories(met: 9.3, weightKg: 80, minutes: 30), 391);
      expect(cardioCalories(met: 3.5, weightKg: 86.4, minutes: 20), 106);
    });

    test('is null without a weight, never zero', () {
      expect(cardioCalories(met: 9.3, weightKg: null, minutes: 30), isNull);
      expect(cardioCalories(met: 9.3, weightKg: 0, minutes: 30), isNull);
      expect(cardioCalories(met: 9.3, weightKg: 80, minutes: 0), isNull);
    });
  });

  group('the daily cap', () {
    test('counts the minutes already logged on the day', () {
      final day = DateTime(2026, 12, 6);
      final sessions = <CardioSession>[
        _session(id: 'a', minutes: 120, recordedAt: DateTime(2026, 12, 6, 8)),
        _session(id: 'b', minutes: 60, recordedAt: DateTime(2026, 12, 6, 18)),
        _session(id: 'c', minutes: 45, recordedAt: DateTime(2026, 12, 5, 18)),
      ];
      expect(cardioMinutesOnDay(sessions, day), 180);
      expect(cardioRemainingMinutes(sessions, day), 120);
      expect(cardioWouldExceedCap(sessions, day, 120), isFalse);
      expect(cardioWouldExceedCap(sessions, day, 121), isTrue);
    });

    test('an edited session does not count itself twice', () {
      final day = DateTime(2026, 12, 6);
      final existing = _session(id: 'a', minutes: 200, recordedAt: day);
      final sessions = <CardioSession>[existing];
      expect(
        cardioWouldExceedCap(sessions, day, 280, replacing: existing),
        isFalse,
      );
      expect(cardioWouldExceedCap(sessions, day, 310), isTrue);
    });
  });

  group('the week strip', () {
    test('shows seven days ending today, and empty days are null', () {
      final today = DateTime(2026, 12, 6, 20);
      final sessions = <CardioSession>[
        _session(id: 'a', minutes: 40, recordedAt: DateTime(2026, 12, 6, 8)),
        _session(id: 'b', minutes: 30, recordedAt: DateTime(2026, 12, 3, 8)),
        _session(id: 'c', minutes: 50, recordedAt: DateTime(2026, 11, 29, 8)),
      ];
      final week = cardioWeek(sessions, today);
      expect(week.length, 7);
      expect(week.last.day, DateTime(2026, 12, 6));
      expect(week.first.day, DateTime(2026, 11, 30));
      expect(week.last.minutes, 40);
      expect(week[3].minutes, 30);
      expect(week[1].minutes, isNull);
      // The session from November 29 is outside the window.
      expect(cardioWeekMinutes(week), 70);
    });
  });

  group('cardio as a workout session', () {
    test('carries the day, the minutes and the activity name', () {
      final session = _session(minutes: 45, recordedAt: DateTime(2026, 12, 4));
      final workout = cardioAsWorkoutSession(session);
      expect(workout.id, 'cardio:c1');
      expect(workout.splitId, 'cardio');
      expect(workout.dayTitleEn, 'Outdoor run');
      expect(workout.dayTitleAr, 'جري خارجي');
      expect(workout.startedAt, DateTime(2026, 12, 4));
      expect(workout.finishedAt!.difference(workout.startedAt).inMinutes, 45);
      expect(workout.status, WorkoutSessionStatus.completed);
      expect(workout.exercises, isEmpty);
    });

    test('merges with strength sessions newest first', () {
      final strength = <WorkoutSession>[
        WorkoutSession(
          id: 's1',
          splitId: 'upper_lower',
          splitTitleEn: 'Upper Lower',
          splitTitleAr: 'أعلى وأسفل',
          dayTitleEn: 'Upper',
          dayTitleAr: 'أعلى',
          startedAt: DateTime(2026, 12, 5, 18),
          exercises: const <WorkoutSessionExercise>[],
        ),
      ];
      final merged = mergeCardioIntoWorkouts(
        workouts: strength,
        cardio: <CardioSession>[
          _session(id: 'c1', recordedAt: DateTime(2026, 12, 6, 8)),
        ],
      );
      expect(merged.length, 2);
      expect(merged.first.id, 'cardio:c1');
      expect(merged.last.id, 's1');
    });
  });

  group('LocalCardioSessionRepository', () {
    test('saves, edits and deletes a session', () async {
      final repository = LocalCardioSessionRepository();
      await repository.saveSession(_session(minutes: 30));
      var sessions = await repository.getSessions();
      expect(sessions.length, 1);
      expect(sessions.single.minutes, 30);

      await repository.saveSession(_session(minutes: 45));
      sessions = await repository.getSessions();
      expect(sessions.length, 1);
      expect(sessions.single.minutes, 45);

      await repository.deleteSession('c1');
      expect(await repository.getSessions(), isEmpty);
    });

    test('keeps each account to its own history', () async {
      AccountScope.set('acc-one');
      final first = LocalCardioSessionRepository();
      await first.saveSession(_session(id: 'one'));

      AccountScope.set('acc-two');
      final second = LocalCardioSessionRepository();
      expect(await second.getSessions(), isEmpty);
      await second.saveSession(_session(id: 'two'));

      AccountScope.set('acc-one');
      final back = await LocalCardioSessionRepository().getSessions();
      expect(back.map((s) => s.id), <String>['one']);
    });

    test('stores a null calorie value as null', () async {
      final repository = LocalCardioSessionRepository();
      await repository.saveSession(_session(calories: null));
      final stored = (await repository.getSessions()).single;
      expect(stored.calories, isNull);
    });
  });
}
