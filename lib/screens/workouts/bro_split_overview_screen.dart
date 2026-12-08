import 'package:flutter/material.dart';

import '../../models/bro_split_plan.dart';
import '../../services/workout_plan_selection_repository.dart';
import 'bro_split_schedule_screen.dart';
import 'workout_splits_screen.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

class BroSplitOverviewScreen extends StatefulWidget {
  const BroSplitOverviewScreen({super.key});

  @override
  State<BroSplitOverviewScreen> createState() => _BroSplitOverviewScreenState();
}

class _BroSplitOverviewScreenState extends State<BroSplitOverviewScreen> {
  final WorkoutPlanSelectionRepository _selectionRepository =
      WorkoutPlanSelectionRepository();
  String? _selectedSplitId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSelection();
  }

  Future<void> _loadSelection() async {
    final selected = await _selectionRepository.getSelectedSplitId();
    if (!mounted) return;
    setState(() {
      _selectedSplitId = selected;
      _loading = false;
    });
  }

  Future<void> _choosePlan() async {
    try {
      await _selectionRepository.selectSplit(BroSplitPlan.splitId);
      if (!mounted) return;
      setState(() => _selectedSplitId = BroSplitPlan.splitId);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const BroSplitScheduleScreen()),
      );
    } catch (error) {
      AppLog.warn('lib/screens/workouts/bro_split_overview_screen.dart', error);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            workoutText(
              context,
              'Could not save your plan selection. Please try again.',
              'تعذر حفظ اختيار الخطة. حاول مرة أخرى.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isSelected = _selectedSplitId == BroSplitPlan.splitId;
    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutText(context, 'Bro Split', 'Bro Split'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(23),
            child: SizedBox(
              height: 218,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.asset(
                    BroSplitPlan.heroImage,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: WorkoutColors.paleBlue,
                      child: Icon(
                        Icons.fitness_center_rounded,
                        size: 54,
                        color: WorkoutColors.primary,
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[Colors.transparent, Color(0xCC0E1B36)],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 18,
                    end: 18,
                    bottom: 17,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          workoutText(context, 'Bro Split', 'Bro Split'),
                          style: TextStyle(
                            color: appPalette.onPrimary,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          workoutText(
                            context,
                            'One main muscle group per training day',
                            'مجموعة عضلية أساسية واحدة في كل يوم تدريب',
                          ),
                          style: TextStyle(
                            color: appPalette.onPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 15),
          Text(
            workoutText(
              context,
              'A classic bodybuilding split that gives each major muscle group its own focused training day.',
              'تقسيمة كلاسيكية في كمال الأجسام، تخصص يومًا تدريبيًا لكل مجموعة عضلية رئيسية.',
            ),
            style: TextStyle(
              color: WorkoutColors.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _PlanStat(
                  icon: Icons.calendar_month_rounded,
                  value: '5',
                  label: workoutText(context, 'Days / Week', 'أيام أسبوعيًا'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PlanStat(
                  icon: Icons.center_focus_strong_rounded,
                  value: workoutText(context, 'Muscle', 'عضلة'),
                  label: workoutText(context, 'Focus', 'تركيز'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PlanStat(
                  icon: Icons.trending_up_rounded,
                  value: workoutText(
                    context,
                    BroSplitPlan.levelEn,
                    BroSplitPlan.levelAr,
                  ),
                  label: workoutText(context, 'Level', 'المستوى'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          WorkoutSectionTitle(
            title: workoutText(context, 'Weekly Schedule', 'الجدول الأسبوعي'),
          ),
          const SizedBox(height: 9),
          ...BroSplitPlan.days.map(
            (day) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _DayPreviewRow(day: day),
            ),
          ),
          const SizedBox(height: 8),
          WorkoutGlassCard(
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  color: WorkoutColors.primary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    workoutText(
                      context,
                      'This is a five-day plan with two recovery days. Choose it only if the schedule fits your experience and recovery needs.',
                      'الخطة تتضمن خمسة أيام تدريب ويومي استشفاء. اخترها إذا كان جدولها مناسباً لخبرتك وقدرتك على الاستشفاء.',
                    ),
                    style: TextStyle(
                      color: WorkoutColors.muted,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          WorkoutPrimaryButton(
            label: _loading
                ? workoutText(context, 'Loading...', 'جارٍ التحميل...')
                : isSelected
                ? workoutText(context, 'Continue This Plan', 'متابعة الخطة')
                : workoutText(context, 'Choose This Plan', 'اختيار هذه الخطة'),
            icon: isSelected
                ? Icons.check_circle_rounded
                : Icons.add_task_rounded,
            onPressed: _loading ? () {} : _choosePlan,
          ),

          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WorkoutSplitsScreen(),
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: WorkoutColors.primary,
                minimumSize: const Size(0, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                workoutText(context, 'Change plan', 'تغيير الخطة'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanStat extends StatelessWidget {
  const _PlanStat({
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

class _DayPreviewRow extends StatelessWidget {
  const _DayPreviewRow({required this.day});
  final BroSplitTrainingDay day;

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
              color: day.isRestDay
                  ? appPalette.track
                  : WorkoutColors.paleBlue,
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
