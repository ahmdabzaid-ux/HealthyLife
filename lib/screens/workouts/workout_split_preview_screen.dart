import 'package:flutter/material.dart';

import '../../models/bro_split_plan.dart';
import '../../models/workout_models.dart';
import '../../services/workout_plan_catalog.dart';
import 'bro_split_overview_screen.dart';
import 'workout_plan_overview_screen.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';

/// Routes every split that has a complete plan to its plan flow: the Bro Split
/// to its own screens, the other implemented splits to the shared plan screens.
/// Splits without a plan keep the placeholder preview.
class WorkoutSplitPreviewScreen extends StatelessWidget {
  const WorkoutSplitPreviewScreen({super.key, required this.split});

  final WorkoutSplit split;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    if (split.id == BroSplitPlan.splitId) {
      return const BroSplitOverviewScreen();
    }
    final plan = WorkoutPlanCatalog.planFor(split.id);
    if (plan != null) {
      return WorkoutPlanOverviewScreen(plan: plan);
    }
    return _GenericWorkoutSplitPreviewScreen(split: split);
  }
}

class _GenericWorkoutSplitPreviewScreen extends StatelessWidget {
  const _GenericWorkoutSplitPreviewScreen({required this.split});

  final WorkoutSplit split;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutSplitTitle(context, split),
      ),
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
            style: TextStyle(
              color: WorkoutColors.text,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            workoutSplitDescription(context, split),
            style: TextStyle(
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
                'This training split does not have a complete plan yet.',
                'لم يتم تنفيذ هذه التقسيمة بالكامل بعد.',
              ),
              style: TextStyle(
                color: WorkoutColors.muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
