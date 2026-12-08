import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../models/workout_plan_view.dart';
import 'workout_ui.dart';

/// Widgets shared by the Bro Split screens and the generic workout-plan
/// screens. Both families render the same cards from different plan models,
/// so the widgets take the read-only [WorkoutDayView] / [WorkoutExerciseView]
/// interfaces instead of a concrete model.

class WorkoutPlanStat extends StatelessWidget {
  const WorkoutPlanStat({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => WorkoutGlassCard(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 12),
    child: Column(
      children: <Widget>[
        Icon(icon, color: WorkoutColors.primary, size: 20),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: WorkoutColors.text,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: WorkoutColors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class WorkoutMiniChip extends StatelessWidget {
  const WorkoutMiniChip({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: WorkoutColors.paleBlue,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: WorkoutColors.primaryDark,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class WorkoutDayChip extends StatelessWidget {
  const WorkoutDayChip({super.key, required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => WorkoutMiniChip(text: label);
}

class WorkoutExercisePreviewCard extends StatelessWidget {
  const WorkoutExercisePreviewCard({
    super.key,
    required this.exercise,
    required this.index,
  });
  final WorkoutExerciseView exercise;
  final int index;

  @override
  Widget build(BuildContext context) => WorkoutGlassCard(
    padding: const EdgeInsets.all(11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Image.asset(
            exercise.imageAsset,
            width: 112,
            height: 102,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 112,
              height: 102,
              color: WorkoutColors.paleBlue,
              child: Icon(
                Icons.fitness_center_rounded,
                color: WorkoutColors.primary,
                size: 30,
              ),
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '$index. ${workoutText(context, exercise.nameEn, exercise.nameAr)}',
                style: TextStyle(
                  color: WorkoutColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${workoutText(context, exercise.muscleEn, exercise.muscleAr)} • ${workoutText(context, exercise.equipmentEn, exercise.equipmentAr)}',
                style: TextStyle(
                  color: WorkoutColors.muted,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                children: <Widget>[
                  WorkoutMiniChip(
                    text:
                        '${exercise.sets} ${workoutText(context, 'Sets', 'مجموعات')}',
                  ),
                  WorkoutMiniChip(
                    text:
                        '${workoutNumericRange(exercise.reps)} ${workoutText(context, 'Reps', 'تكرار')}',
                  ),
                  WorkoutMiniChip(
                    text: workoutText(
                      context,
                      'Rest ${exercise.restSeconds}s',
                      'راحة ${exercise.restSeconds} ثانية',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class WorkoutDayPreviewRow extends StatelessWidget {
  const WorkoutDayPreviewRow({super.key, required this.day});
  final WorkoutDayView day;

  @override
  Widget build(BuildContext context) {
    final dayLabel = workoutIsArabic(context)
        ? 'اليوم ${day.dayNumber} • ${day.dayAr}'
        : 'Day ${day.dayNumber} • ${day.dayEn}';

    return WorkoutGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: <Widget>[
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: day.isRestDay ? appPalette.track : WorkoutColors.paleBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              day.isRestDay
                  ? Icons.bedtime_rounded
                  : Icons.fitness_center_rounded,
              color: day.isRestDay
                  ? WorkoutColors.muted
                  : WorkoutColors.primary,
            ),
          ),
          const SizedBox(width: 11),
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
                const SizedBox(height: 2),
                Text(
                  workoutText(context, day.titleEn, day.titleAr),
                  style: TextStyle(
                    color: WorkoutColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Text(
            day.isRestDay
                ? workoutText(context, 'Recovery', 'استشفاء')
                : '${day.exercises.length} ${workoutText(context, 'exercises', 'تمارين')}',
            style: TextStyle(
              color: WorkoutColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class WorkoutScheduleDayCard extends StatelessWidget {
  const WorkoutScheduleDayCard({
    super.key,
    required this.day,
    required this.onTap,
  });
  final WorkoutDayView day;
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
                          errorBuilder: (_, _, _) => Icon(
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
