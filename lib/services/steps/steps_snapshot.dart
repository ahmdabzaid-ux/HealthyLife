/// What the steps card is showing right now.
enum StepsCardState { loading, unsupported, denied, noData, data }

/// One reading of the steps card.
class StepsSnapshot {
  const StepsSnapshot({
    required this.state,
    this.steps = 0,
    this.goal = defaultGoal,
    this.updatedAt,
  });

  const StepsSnapshot.loading()
    : state = StepsCardState.loading,
      steps = 0,
      goal = defaultGoal,
      updatedAt = null;

  static const int defaultGoal = 10000;

  final StepsCardState state;
  final int steps;
  final int goal;
  final DateTime? updatedAt;

  /// 0..1 for the ring. A goal of zero never fills the ring.
  double get progress {
    if (goal <= 0) return 0;
    final double value = steps / goal;
    return value < 0 ? 0 : (value > 1 ? 1 : value);
  }

  StepsSnapshot copyWith({StepsCardState? state, int? steps, int? goal, DateTime? updatedAt}) =>
      StepsSnapshot(
        state: state ?? this.state,
        steps: steps ?? this.steps,
        goal: goal ?? this.goal,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
