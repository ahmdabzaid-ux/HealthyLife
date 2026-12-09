import 'package:flutter/material.dart';

import '../../models/bro_split_plan.dart';
import '../../services/workout_plan_selection_repository.dart';
import 'bro_split_schedule_screen.dart';
import 'workout_splits_screen.dart';
import 'workout_shared_widgets.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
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
            tr(context, 'couldNotSaveYourPlanSelectionPleaseTryAgain'),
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
      appBar: AppPageHeader(title: tr(context, 'broSplit')),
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
                    errorBuilder: (_, _, _) => Container(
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
                          tr(context, 'broSplit'),
                          style: TextStyle(
                            color: appPalette.onPrimary,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(context, 'oneMainMuscleGroupPerTrainingDay'),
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
            tr(
              context,
              'aClassicBodybuildingSplitThatGivesEachMajorMuscleGroupItsOwnFocusedTrainingDay',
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
                child: WorkoutPlanStat(
                  icon: Icons.calendar_month_rounded,
                  value: '5',
                  label: tr(context, 'daysWeek'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: WorkoutPlanStat(
                  icon: Icons.center_focus_strong_rounded,
                  value: tr(context, 'muscle'),
                  label: tr(context, 'focus'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: WorkoutPlanStat(
                  icon: Icons.trending_up_rounded,
                  value: workoutText(
                    context,
                    BroSplitPlan.levelEn,
                    BroSplitPlan.levelAr,
                  ),
                  label: tr(context, 'level'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          WorkoutSectionTitle(title: tr(context, 'weeklySchedule')),
          const SizedBox(height: 9),
          ...BroSplitPlan.days.map(
            (day) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: WorkoutDayPreviewRow(day: day),
            ),
          ),
          const SizedBox(height: 8),
          WorkoutGlassCard(
            child: Row(
              children: <Widget>[
                Icon(Icons.info_outline_rounded, color: WorkoutColors.primary),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    tr(
                      context,
                      'thisIsAFiveDayPlanWithTwoRecoveryDaysChooseItOnlyIfTheScheduleFitsYourExperienceAndRecoveryNeeds',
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
                ? tr(context, 'loading')
                : isSelected
                ? tr(context, 'continueThisPlan')
                : tr(context, 'chooseThisPlan'),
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
                tr(context, 'changePlan'),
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
