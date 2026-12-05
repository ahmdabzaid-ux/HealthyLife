import 'package:flutter/material.dart';

import 'workout_splits_screen.dart';

/// Compatibility entry point for Strength Training.
/// The searchable WorkoutSplitsScreen is the single source of truth for plans.
class StrengthTrainingScreen extends StatelessWidget {
  const StrengthTrainingScreen({super.key});

  @override
  Widget build(BuildContext context) => const WorkoutSplitsScreen();
}
