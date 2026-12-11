import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/anterior_posterior_plan.dart';
import 'package:healthylife/models/arnold_split_plan.dart';
import 'package:healthylife/models/bro_split_plan.dart';
import 'package:healthylife/models/push_pull_legs_plan.dart';
import 'package:healthylife/models/upper_lower_plan.dart';
import 'package:healthylife/models/workout_plan.dart';
import 'package:healthylife/models/workout_plan_view.dart';
import 'package:healthylife/services/workout_plan_catalog.dart';

/// The data behind the plan screens: every split, every day, every exercise.
///
/// The screens render whatever these files say, so a wrong number, a missing
/// Arabic name or an image that is not in the bundle reaches the user as a
/// broken screen. These tests read the data the app ships with.
final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');

void _expectBilingual(String label, String en, String ar) {
  expect(en.trim(), isNotEmpty, reason: '$label has no English text');
  expect(ar.trim(), isNotEmpty, reason: '$label has no Arabic text');
  expect(
    _arabic.hasMatch(ar),
    isTrue,
    reason: '$label Arabic text is not Arabic: $ar',
  );
  expect(ar, isNot(en), reason: '$label shows the same text in both languages');
}

void _expectAssetExists(String label, String asset) {
  expect(asset, startsWith('assets/'), reason: '$label points outside assets');
  expect(
    File(asset).existsSync(),
    isTrue,
    reason: '$label points at a file that is not in the bundle: $asset',
  );
}

void _expectWeekIsComplete(String label, List<WorkoutDayView> days) {
  expect(days.length, 7, reason: '$label is not a seven day week');
  expect(
    days.map((WorkoutDayView day) => day.dayNumber).toList(),
    <int>[1, 2, 3, 4, 5, 6, 7],
    reason: '$label day numbers are not 1 to 7 in order',
  );

  for (final WorkoutDayView day in days) {
    final String where = '$label day ${day.dayNumber} (${day.dayEn})';
    _expectBilingual('$where name', day.dayEn, day.dayAr);
    _expectBilingual('$where title', day.titleEn, day.titleAr);

    if (day.isRestDay) {
      expect(day.exercises, isEmpty, reason: '$where is a rest day with work');
      expect(day.totalSets, 0, reason: '$where is a rest day with sets');
      continue;
    }

    expect(day.exercises, isNotEmpty, reason: '$where has no exercises');
    final Set<String> names = <String>{};
    int sets = 0;
    for (final WorkoutExerciseView exercise in day.exercises) {
      final String each = '$where exercise ${exercise.nameEn}';
      expect(names.add(exercise.nameEn), isTrue, reason: '$each is repeated');
      expect(
        exercise.sets,
        inInclusiveRange(1, 10),
        reason: '$each has an implausible number of sets',
      );
      expect(
        exercise.restSeconds,
        inInclusiveRange(30, 600),
        reason: '$each has an implausible rest time',
      );
      expect(exercise.reps.trim(), isNotEmpty, reason: '$each has no reps');
      _expectBilingual('$each name', exercise.nameEn, exercise.nameAr);
      _expectBilingual('$each muscle', exercise.muscleEn, exercise.muscleAr);
      _expectBilingual(
        '$each equipment',
        exercise.equipmentEn,
        exercise.equipmentAr,
      );
      _expectAssetExists(each, exercise.imageAsset);
      sets += exercise.sets;
    }
    expect(day.totalSets, sets, reason: '$where total sets do not add up');
  }
}

void _expectPlanIsComplete(WorkoutPlan plan) {
  final String label = plan.splitId;
  expect(label.trim(), isNotEmpty);
  _expectBilingual('$label title', plan.titleEn, plan.titleAr);
  _expectBilingual('$label level', plan.levelEn, plan.levelAr);
  _expectBilingual('$label focus', plan.focusLabelEn, plan.focusLabelAr);
  _expectBilingual('$label tagline', plan.taglineEn, plan.taglineAr);
  _expectBilingual('$label description', plan.descriptionEn, plan.descriptionAr);
  _expectBilingual(
    '$label schedule note',
    plan.scheduleNoteEn,
    plan.scheduleNoteAr,
  );
  _expectAssetExists('$label cover', plan.heroImage);

  _expectWeekIsComplete(label, plan.days);
  expect(
    plan.days.map((WorkoutPlanDay day) => day.id).toSet().length,
    7,
    reason: '$label repeats a day id',
  );

  expect(plan.trainingDaysPerWeek, greaterThan(0), reason: '$label has no work');
  expect(
    plan.trainingDaysPerWeek + plan.restDaysPerWeek,
    7,
    reason: '$label days do not add up to a week',
  );
  expect(
    plan.totalExercises,
    plan.trainingDays.fold<int>(
      0,
      (int sum, WorkoutPlanDay day) => sum + day.exercises.length,
    ),
  );
  expect(
    plan.totalSets,
    plan.trainingDays.fold<int>(
      0,
      (int sum, WorkoutPlanDay day) => sum + day.totalSets,
    ),
  );
}

void main() {
  group('the four catalogue plans', () {
    test('each plan is complete and every asset it names is in the bundle', () {
      expect(WorkoutPlanCatalog.plans, hasLength(4));
      for (final WorkoutPlan plan in WorkoutPlanCatalog.plans) {
        _expectPlanIsComplete(plan);
      }
    });

    test('every split id is different', () {
      final List<String> ids = WorkoutPlanCatalog.plans
          .map((WorkoutPlan plan) => plan.splitId)
          .toList();

      expect(ids.toSet().length, ids.length);
      expect(ids, containsAll(<String>['arnold_split', 'push_pull_legs']));
    });

    test('each plan keeps the split id its file declares', () {
      expect(ArnoldSplitPlan.plan.splitId, ArnoldSplitPlan.splitId);
      expect(
        AnteriorPosteriorPlan.plan.splitId,
        AnteriorPosteriorPlan.splitId,
      );
      expect(PushPullLegsPlan.plan.splitId, PushPullLegsPlan.splitId);
      expect(UpperLowerPlan.plan.splitId, UpperLowerPlan.splitId);
    });

    test('the catalogue finds a plan by id and returns null for the rest', () {
      for (final WorkoutPlan plan in WorkoutPlanCatalog.plans) {
        expect(WorkoutPlanCatalog.planFor(plan.splitId), same(plan));
      }
      expect(WorkoutPlanCatalog.planFor('bro_split'), isNull);
      expect(WorkoutPlanCatalog.planFor(''), isNull);
      expect(WorkoutPlanCatalog.planFor('nope'), isNull);
    });
  });

  group('the Bro Split', () {
    test('is a complete week with a cover image', () {
      _expectWeekIsComplete('bro_split', BroSplitPlan.days);
      expect(
        BroSplitPlan.days.map((BroSplitTrainingDay day) => day.id).toSet().length,
        7,
        reason: 'bro_split repeats a day id',
      );
      _expectAssetExists('bro_split cover', BroSplitPlan.heroImage);
      _expectBilingual(
        'bro_split title',
        BroSplitPlan.splitTitleEn,
        BroSplitPlan.splitTitleAr,
      );
      _expectBilingual(
        'bro_split level',
        BroSplitPlan.levelEn,
        BroSplitPlan.levelAr,
      );
    });

    test('every training day names its focus in both languages', () {
      for (final BroSplitTrainingDay day in BroSplitPlan.days) {
        if (day.isRestDay) continue;
        _expectBilingual(
          'bro_split day ${day.dayNumber} focus',
          day.focusEn,
          day.focusAr,
        );
      }
    });

    test('the week totals come from the days', () {
      final int sets = BroSplitPlan.days.fold<int>(
        0,
        (int sum, BroSplitTrainingDay day) => sum + day.totalSets,
      );
      expect(
        sets,
        BroSplitPlan.days
            .expand((BroSplitTrainingDay day) => day.exercises)
            .fold<int>(0, (int sum, BroSplitExercise item) => sum + item.sets),
      );
    });

    test('every exercise id is different inside the week', () {
      final List<String> ids = BroSplitPlan.days
          .expand((BroSplitTrainingDay day) => day.exercises)
          .map((BroSplitExercise exercise) => exercise.id)
          .toList();

      expect(ids.toSet().length, ids.length);
    });
  });

  test('the four catalogue plans between them cover every muscle group', () {
    final Set<String> muscles = <String>{
      for (final WorkoutPlan plan in WorkoutPlanCatalog.plans)
        for (final WorkoutPlanDay day in plan.trainingDays)
          for (final WorkoutPlanExercise exercise in day.exercises)
            exercise.muscleEn,
    };

    expect(muscles, containsAll(<String>['Chest', 'Quadriceps', 'Biceps']));
    expect(muscles.length, greaterThan(10));
    for (final String muscle in muscles) {
      expect(muscle.trim(), isNotEmpty);
    }
  });
}
