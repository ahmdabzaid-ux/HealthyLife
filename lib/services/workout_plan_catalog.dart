import '../models/anterior_posterior_plan.dart';
import '../models/arnold_split_plan.dart';
import '../models/push_pull_legs_plan.dart';
import '../models/upper_lower_plan.dart';
import '../models/workout_plan.dart';

/// Every split that has a complete plan implemented.
///
/// The Bro Split keeps its own model and screens, so it is not listed here.
class WorkoutPlanCatalog {
  WorkoutPlanCatalog._();

  static const List<WorkoutPlan> plans = <WorkoutPlan>[
    ArnoldSplitPlan.plan,
    AnteriorPosteriorPlan.plan,
    PushPullLegsPlan.plan,
    UpperLowerPlan.plan,
  ];

  /// Returns the implemented plan for a catalogue split id, or null when the
  /// split has no plan yet.
  static WorkoutPlan? planFor(String splitId) {
    for (final WorkoutPlan plan in plans) {
      if (plan.splitId == splitId) return plan;
    }
    return null;
  }
}
