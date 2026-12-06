import 'dart:math' as math;

/// Which way the user wants the number on the scale to move.
enum WeightGoalDirection { lose, gain, maintain }

/// Progress from a starting weight toward a target weight.
///
/// The three directions are handled separately on purpose: a user who wants to
/// stay around the same weight is not "failing" when the number does not drop,
/// so maintenance is measured as distance from the target instead of progress
/// along a line.
class WeightGoalProgress {
  const WeightGoalProgress({
    required this.startKg,
    required this.currentKg,
    required this.targetKg,
  });

  final double startKg;
  final double currentKg;
  final double targetKg;

  /// How far the weight may drift from the target and still count as steady.
  static const double maintainBandKg = 2;

  static const double _epsilon = 0.05;

  WeightGoalDirection get direction {
    if ((targetKg - startKg).abs() < _epsilon) {
      return WeightGoalDirection.maintain;
    }
    return targetKg < startKg
        ? WeightGoalDirection.lose
        : WeightGoalDirection.gain;
  }

  /// 0 at the starting weight, 1 at the target. Never outside 0..1.
  double get ratio {
    switch (direction) {
      case WeightGoalDirection.lose:
        final total = startKg - targetKg;
        if (total <= 0) return 0;
        return ((startKg - currentKg) / total).clamp(0.0, 1.0);
      case WeightGoalDirection.gain:
        final total = targetKg - startKg;
        if (total <= 0) return 0;
        return ((currentKg - startKg) / total).clamp(0.0, 1.0);
      case WeightGoalDirection.maintain:
        return (1 - (currentKg - targetKg).abs() / maintainBandKg).clamp(
          0.0,
          1.0,
        );
    }
  }

  int get percent => (ratio * 100).round();

  /// Kilograms still to go. Zero once the target is reached or passed.
  double get remainingKg {
    switch (direction) {
      case WeightGoalDirection.lose:
        return math.max(0, currentKg - targetKg);
      case WeightGoalDirection.gain:
        return math.max(0, targetKg - currentKg);
      case WeightGoalDirection.maintain:
        return math.max(0, (currentKg - targetKg).abs() - maintainBandKg);
    }
  }

  bool get reachedTarget {
    switch (direction) {
      case WeightGoalDirection.lose:
        return currentKg <= targetKg;
      case WeightGoalDirection.gain:
        return currentKg >= targetKg;
      case WeightGoalDirection.maintain:
        return (currentKg - targetKg).abs() <= maintainBandKg;
    }
  }
}
