import 'package:flutter/material.dart';

import '../../models/bro_split_plan.dart';
import 'bro_split_day_screen.dart';
import 'workout_shared_widgets.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';

class BroSplitScheduleScreen extends StatelessWidget {
  const BroSplitScheduleScreen({super.key});

  void _openDay(BuildContext context, BroSplitTrainingDay day) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => BroSplitDayScreen(day: day)),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutText(context, 'Bro Split Schedule', 'جدول Bro Split'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          WorkoutImagePlaceholder(
            imageAsset: BroSplitPlan.heroImage,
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
          ...BroSplitPlan.days.map(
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
