import 'package:flutter/material.dart';

import '../../models/bro_split_plan.dart';
import 'bro_split_day_screen.dart';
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
              child: _ScheduleDayCard(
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

class _ScheduleDayCard extends StatelessWidget {
  const _ScheduleDayCard({required this.day, required this.onTap});
  final BroSplitTrainingDay day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = day.exercises.isEmpty ? null : day.exercises.first.imageAsset;
    final dayLabel = workoutIsArabic(context)
        ? 'اليوم ${day.dayNumber} • ${day.dayAr}'
        : 'Day ${day.dayNumber} • ${day.dayEn}';
    return Material(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: WorkoutColors.border),
          ),
          child: Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox(
                  width: 72,
                  height: 66,
                  child: image == null
                      ? Container(
                          color: WorkoutColors.paleBlue,
                          child: Icon(
                            Icons.bedtime_rounded,
                            color: WorkoutColors.primary,
                            size: 28,
                          ),
                        )
                      : Image.asset(
                          image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.fitness_center_rounded,
                            color: WorkoutColors.primary,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      dayLabel,
                      style: TextStyle(
                        color: WorkoutColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      workoutText(context, day.titleEn, day.titleAr),
                      style: TextStyle(
                        color: WorkoutColors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      day.isRestDay
                          ? workoutText(context, 'Recovery day', 'يوم استشفاء')
                          : '${day.exercises.length} ${workoutText(context, 'exercises', 'تمارين')} • ${day.totalSets} ${workoutText(context, 'sets', 'مجموعات')}',
                      style: TextStyle(
                        color: WorkoutColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                day.isRestDay
                    ? Icons.chevron_right_rounded
                    : Icons.arrow_forward_ios_rounded,
                color: WorkoutColors.primary,
                size: 17,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
