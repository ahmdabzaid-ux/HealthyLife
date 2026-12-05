import 'package:flutter/material.dart';

import '../../models/workout_session.dart';
import 'workout_ui.dart';

class WorkoutSessionDetailsScreen extends StatelessWidget {
  const WorkoutSessionDetailsScreen({super.key, required this.session});

  final WorkoutSession session;

  String _date(DateTime date, bool isArabic) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return isArabic ? '$day/$month/$year' : '$month/$day/$year';
  }

  String _statusLabel(BuildContext context) {
    switch (session.status) {
      case WorkoutSessionStatus.completed:
        return workoutText(context, 'Completed', 'مكتمل');
      case WorkoutSessionStatus.partiallyCompleted:
        return workoutText(context, 'Partially completed', 'مكتمل جزئيًا');
      case WorkoutSessionStatus.inProgress:
        return workoutText(context, 'In progress', 'قيد التنفيذ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = workoutIsArabic(context);
    final splitTitle = workoutText(
      context,
      session.splitTitleEn,
      session.splitTitleAr,
    );
    final dayTitle = workoutText(
      context,
      session.dayTitleEn,
      session.dayTitleAr,
    );

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: WorkoutPageAppBar(
        title: workoutText(context, 'Workout Details', 'تفاصيل التمرين'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          WorkoutGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  splitTitle,
                  style: const TextStyle(
                    color: WorkoutColors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  dayTitle,
                  style: const TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _InfoChip(
                      icon: Icons.calendar_today_rounded,
                      label: _date(session.startedAt, isArabic),
                    ),
                    _InfoChip(
                      icon: Icons.check_circle_outline_rounded,
                      label: _statusLabel(context),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        workoutText(
                          context,
                          'Exercises completed',
                          'التمارين المكتملة',
                        ),
                        style: const TextStyle(
                          color: WorkoutColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${session.completedExercises}/${session.totalExercises}',
                      style: const TextStyle(
                        color: WorkoutColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: session.completionRatio,
                    minHeight: 8,
                    backgroundColor: WorkoutColors.paleBlue,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      WorkoutColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          WorkoutSectionTitle(
            title: workoutText(context, 'Exercise list', 'قائمة التمارين'),
          ),
          const SizedBox(height: 10),
          if (session.exercises.isEmpty)
            WorkoutGlassCard(
              child: Text(
                workoutText(
                  context,
                  'No exercise details were saved for this session.',
                  'لم يتم حفظ تفاصيل تمارين لهذه الجلسة.',
                ),
                style: const TextStyle(color: WorkoutColors.muted),
              ),
            )
          else
            ...session.exercises.map(
              (exercise) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: WorkoutGlassCard(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 68,
                          height: 68,
                          child: exercise.imageAsset == null
                              ? Container(
                                  color: WorkoutColors.paleBlue,
                                  child: const Icon(
                                    Icons.fitness_center_rounded,
                                    color: WorkoutColors.primary,
                                  ),
                                )
                              : Image.asset(
                                  exercise.imageAsset!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: WorkoutColors.paleBlue,
                                    child: const Icon(
                                      Icons.fitness_center_rounded,
                                      color: WorkoutColors.primary,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        exercise.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: exercise.isCompleted
                            ? const Color(0xFF20A36A)
                            : WorkoutColors.muted,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              workoutText(
                                context,
                                exercise.nameEn,
                                exercise.nameAr,
                              ),
                              style: const TextStyle(
                                color: WorkoutColors.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${workoutText(context, exercise.muscleEn, exercise.muscleAr)} • ${workoutText(context, exercise.equipmentEn, exercise.equipmentAr)}',
                              style: const TextStyle(
                                color: WorkoutColors.muted,
                                fontSize: 10.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              workoutText(
                                context,
                                '${exercise.sets} sets × ${workoutNumericRange(exercise.reps)} reps  •  Rest ${exercise.restSeconds}s',
                                '${exercise.sets} مجموعات × ${workoutNumericRange(exercise.reps)} تكرار  •  راحة ${exercise.restSeconds} ثانية',
                              ),
                              style: const TextStyle(
                                color: WorkoutColors.primary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            workoutText(
              context,
              'This is a read-only record of the saved workout session.',
              'ده سجل محفوظ للقراءة فقط، ولا يمكن تعديل الجلسة السابقة.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: WorkoutColors.muted, fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: WorkoutColors.paleBlue,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: WorkoutColors.primary),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: WorkoutColors.primaryDark,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
