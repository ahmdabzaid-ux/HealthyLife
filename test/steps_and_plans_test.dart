import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/models/workout_plan.dart';
import 'package:healthylife/services/meal_photo_analyzer.dart';
import 'package:healthylife/services/steps/steps_service.dart';
import 'package:healthylife/services/steps/steps_service_stub.dart';
import 'package:healthylife/services/steps/steps_snapshot.dart';
import 'package:healthylife/services/workout_plan_catalog.dart';

/// The small pieces the home and workout screens read: the steps snapshot, the
/// plan catalogue, the stub steps service and the pending photo analyser.
void main() {
  group('a steps snapshot', () {
    test('the ring fills towards the goal and stops at one', () {
      expect(
        const StepsSnapshot(state: StepsCardState.data, steps: 5000).progress,
        0.5,
      );
      expect(
        const StepsSnapshot(
          state: StepsCardState.data,
          steps: 20000,
        ).progress,
        1,
      );
    });

    test('a goal of zero never fills the ring', () {
      expect(
        const StepsSnapshot(
          state: StepsCardState.data,
          steps: 100,
          goal: 0,
        ).progress,
        0,
      );
    });

    test('a negative count reads as empty', () {
      expect(
        const StepsSnapshot(
          state: StepsCardState.data,
          steps: -50,
        ).progress,
        0,
      );
    });

    test('the loading snapshot is empty and uses the default goal', () {
      const StepsSnapshot loading = StepsSnapshot.loading();

      expect(loading.state, StepsCardState.loading);
      expect(loading.steps, 0);
      expect(loading.goal, StepsSnapshot.defaultGoal);
      expect(loading.updatedAt, isNull);
    });

    test('copyWith changes only what it is given', () {
      const StepsSnapshot value = StepsSnapshot(
        state: StepsCardState.data,
        steps: 3000,
      );

      final StepsSnapshot updated = value.copyWith(steps: 8000);

      expect(updated.steps, 8000);
      expect(updated.state, StepsCardState.data);
      expect(updated.goal, value.goal);
    });
  });

  group('the plan catalogue', () {
    test('every listed plan is found by its id', () {
      for (final WorkoutPlan plan in WorkoutPlanCatalog.plans) {
        expect(WorkoutPlanCatalog.planFor(plan.splitId), same(plan));
      }
    });

    test('an unknown split has no plan', () {
      expect(WorkoutPlanCatalog.planFor('not_a_split'), isNull);
    });

    test('every plan has days, and every day has a title in both languages', () {
      for (final WorkoutPlan plan in WorkoutPlanCatalog.plans) {
        expect(plan.days, isNotEmpty, reason: plan.splitId);
        for (final WorkoutPlanDay day in plan.days) {
          expect(day.titleEn.trim(), isNotEmpty);
          expect(day.titleAr.trim(), isNotEmpty);
          expect(day.dayNumber, greaterThan(0));
        }
      }
    });

    test('a rest day has no exercises, a training day has some', () {
      for (final WorkoutPlan plan in WorkoutPlanCatalog.plans) {
        for (final WorkoutPlanDay day in plan.days) {
          if (day.isRestDay) {
            expect(day.exercises, isEmpty, reason: '${plan.splitId} rest day');
            expect(day.totalSets, 0);
          } else {
            expect(
              day.exercises,
              isNotEmpty,
              reason: '${plan.splitId} day ${day.dayNumber}',
            );
          }
        }
      }
    });
  });

  group('the steps service on a host without the plugin', () {
    test('it reports unsupported and reads no steps', () async {
      final StepsService service = const UnsupportedStepsService();

      expect(await service.availability(), StepsAvailability.unsupported);
      expect(await service.checkPermission(), StepsPermission.unknown);
      expect(await service.requestPermission(), StepsPermission.unknown);
      expect(await service.readTodaySteps(), isNull);
      await service.openSettings();
    });

    test('the factory builds the stub', () {
      expect(createStepsService(), isA<UnsupportedStepsService>());
    });
  });

  group('the meal photo analyser', () {
    test('the pending analyser answers nothing yet', () async {
      const MealPhotoAnalyzer analyzer = PendingMealPhotoAnalyzer();

      final NutritionValues? values = await analyzer.analyze('/tmp/meal.jpg');

      expect(values, isNull);
    });
  });
}
