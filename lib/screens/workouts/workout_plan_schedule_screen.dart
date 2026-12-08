import 'package:flutter/material.dart';

import '../../models/workout_plan.dart';
import 'workout_plan_day_screen.dart';
import 'workout_shared_widgets.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';

/// Weekly schedule for any implemented split. Same layout as the Bro Split
/// schedule screen; the plan supplies the days and the cover image.
class WorkoutPlanScheduleScreen extends StatelessWidget {
  const WorkoutPlanScheduleScreen({super.key, required this.plan});

  final WorkoutPlan plan;

  void _openDay(BuildContext context, WorkoutPlanDay day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutPlanDayScreen(plan: plan, day: day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutText(
          context,
          '${plan.titleEn} Schedule',
          'جدول ${plan.titleAr}',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          WorkoutImagePlaceholder(
            imageAsset: plan.heroImage,
            height: 150,
            borderRadius: 20,
          ),
          const SizedBox(height: 14),
          Text(
            workoutText(context, 'Your training week', 'أسبوعك التدريبي'),
            style: TextStyle(
              color: WorkoutColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            workoutText(
              context,
              'Choose a training day to review its exercises. Rest days are included in the schedule.',
              'اختر يوم تدريب لمراجعة تمارينه. أيام الراحة موجودة ضمن الجدول.',
            ),
            style: TextStyle(
              color: WorkoutColors.muted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 15),
          ...plan.days.map(
            (day) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: WorkoutScheduleDayCard(
                day: day,
                onTap: () => _openDay(context, day),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
