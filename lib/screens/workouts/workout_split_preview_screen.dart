import 'package:flutter/material.dart';

import '../../models/workout_models.dart';
import 'bro_split_overview_screen.dart';
import 'workout_ui.dart';

/// Routes the implemented Bro Split to its complete plan flow while keeping
/// all other split previews unchanged for their later implementation phase.
class WorkoutSplitPreviewScreen extends StatelessWidget {
  const WorkoutSplitPreviewScreen({super.key, required this.split});

  final WorkoutSplit split;

  @override
  Widget build(BuildContext context) {
    if (split.id == 'bro_split') {
      return const BroSplitOverviewScreen();
    }
    return _GenericWorkoutSplitPreviewScreen(split: split);
  }
}

class _GenericWorkoutSplitPreviewScreen extends StatelessWidget {
  const _GenericWorkoutSplitPreviewScreen({required this.split});

  final WorkoutSplit split;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: WorkoutPageAppBar(title: workoutSplitTitle(context, split)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          WorkoutImagePlaceholder(
            imageAsset: split.imageAsset,
            icon: split.icon,
            height: 190,
            borderRadius: 22,
          ),
          const SizedBox(height: 18),
          Text(
            workoutSplitTitle(context, split),
            style: const TextStyle(
              color: WorkoutColors.text,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            workoutSplitDescription(context, split),
            style: const TextStyle(
              color: WorkoutColors.muted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          WorkoutGlassCard(
            child: Text(
              workoutText(
                context,
                'This training split will be implemented separately. The Bro Split is the first complete plan available now.',
                'سيتم تنفيذ هذه التقسيمة بشكل مستقل لاحقًا. نظام Bro Split هو أول خطة تدريب كاملة متاحة حاليًا.',
              ),
              style: const TextStyle(
                color: WorkoutColors.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
