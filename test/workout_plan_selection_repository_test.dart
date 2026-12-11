import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/workout_plan_selection_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
  });

  tearDown(() => AccountScope.set(null));

  test('no split is selected before the user picks one', () async {
    expect(await WorkoutPlanSelectionRepository().getSelectedSplitId(), isNull);
  });

  test('a picked split comes back, and the latest pick wins', () async {
    final WorkoutPlanSelectionRepository repository =
        WorkoutPlanSelectionRepository();

    await repository.selectSplit('push_pull_legs');
    expect(await repository.getSelectedSplitId(), 'push_pull_legs');

    await repository.selectSplit('upper_lower');
    expect(await repository.getSelectedSplitId(), 'upper_lower');
  });

  test('a second repository instance reads the same saved choice', () async {
    await WorkoutPlanSelectionRepository().selectSplit('arnold_split');

    expect(
      await WorkoutPlanSelectionRepository().getSelectedSplitId(),
      'arnold_split',
    );
  });

  test('the choice belongs to the signed-in account', () async {
    AccountScope.set('acc_a');
    await WorkoutPlanSelectionRepository().selectSplit('upper_lower');

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('healthylife.workouts.selected_split.v1@acc_a'),
      'upper_lower',
    );
    expect(
      prefs.containsKey('healthylife.workouts.selected_split.v1'),
      isFalse,
    );

    AccountScope.set('acc_b');
    expect(await WorkoutPlanSelectionRepository().getSelectedSplitId(), isNull);
  });
}
