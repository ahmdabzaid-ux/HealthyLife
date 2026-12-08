import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../models/water_entry.dart';
import '../../models/workout_session.dart';
import '../../models/weight_entry.dart';
import '../../services/local_nutrition_repository.dart';
import '../../services/local_sleep_repository.dart';
import '../../services/local_water_repository.dart';
import '../../services/cardio_workout_history_repository.dart';
import '../../services/nutrition_repository.dart';
import '../../services/sleep_repository.dart';
import '../../services/water_repository.dart';
import '../../services/workout_history_repository.dart';
import '../workouts/workout_session_details_screen.dart';
import 'analytics_charts.dart';
import 'progress_analytics.dart';
import 'progress_format.dart';
import 'progress_widgets.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

part 'analytics_destinations.dart';

Color get _pageColor => appPalette.background;
Color get _success => appPalette.green;
Color get _successBackground => appPalette.tint(appPalette.green);
Color get _workoutColor => appPalette.accent;
Color get _workoutBackground => appPalette.tintBlue;
Color get _nutritionColor => appPalette.orange;
Color get _nutritionBackground => appPalette.tint(appPalette.orange);
Color get _waterColor => appPalette.waterBlue;
Color get _waterBackground => appPalette.tint(appPalette.waterBlue);
Color get _sleepColor => appPalette.purple;
Color get _sleepBackground => appPalette.tintPurple;
Color get _softFill => appPalette.tintBlue;

/// The Analytics page: workouts, nutrition, water and sleep stacked on one
/// scrollable page, all read from the same records the four modules save.
///
/// Nothing is estimated. A section without records shows an explicit empty
/// state with the action that fills it, and every change is compared with the
/// period right before the selected one.
class AnalyticsScreen extends StatefulWidget {
  AnalyticsScreen({
    super.key,
    this.onOpenTab,
    this.onOpenWater,
    this.today,
    WaterRepository? waterRepository,
    NutritionRepository? nutritionRepository,
    SleepRepository? sleepRepository,
    WorkoutHistoryRepository? workoutRepository,
  }) : waterRepository = waterRepository ?? LocalWaterRepository(),
       nutritionRepository = nutritionRepository ?? LocalNutritionRepository(),
       sleepRepository = sleepRepository ?? LocalSleepRepository(),
       workoutRepository =
           workoutRepository ?? CardioMergedWorkoutHistoryRepository();

  /// Used only to know which links can be offered; the page returns a
  /// [ProgressDestination] for the caller to act on.
  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onOpenWater;

  /// Fixed "today" for tests; the real clock otherwise.
  final DateTime? today;

  final WaterRepository waterRepository;
  final NutritionRepository nutritionRepository;
  final SleepRepository sleepRepository;
  final WorkoutHistoryRepository workoutRepository;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  static const List<List<String>> _periodLabels = <List<String>>[
    <String>['أسبوع', 'Week'],
    <String>['شهر', 'Month'],
    <String>['3 شهور', '3 months'],
    <String>['مخصص', 'Custom'],
  ];

  _Period _period = _Period.month;
  DateTimeRange? _customRange;

  bool _loading = true;
  String? _error;

  ProgressAnalytics? _analytics;
  bool _customSleepGoal = false;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  DateTime get _today => weightDateOnly(widget.today ?? DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTimeRange get _range {
    final today = _today;
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    if (_period == _Period.custom && _customRange != null) {
      final start = weightDateOnly(_customRange!.start);
      final end = DateTime(
        _customRange!.end.year,
        _customRange!.end.month,
        _customRange!.end.day + 1,
      );
      return DateTimeRange(
        start: start,
        end: end.isAfter(tomorrow) ? tomorrow : end,
      );
    }
    final days = switch (_period) {
      _Period.week => 7,
      _Period.month => 30,
      _Period.threeMonths => 90,
      _Period.custom => 30,
    };
    return DateTimeRange(
      start: DateTime(today.year, today.month, today.day - (days - 1)),
      end: tomorrow,
    );
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    final range = _range;
    final length = range.end.difference(range.start);
    final previousStart = range.start.subtract(length);
    final lastDay = range.end.subtract(const Duration(days: 1));

    try {
      final sessions = await widget.workoutRepository.getSessions();
      // The previous window comes from the same read so the comparison is
      // measured on the records that actually exist.
      final nutrition = await widget.nutritionRepository.getEntriesBetween(
        previousStart,
        range.end,
      );
      final water = await widget.waterRepository.getEntries();
      final sleep = await widget.sleepRepository.getRecords();
      final sleepGoal = await widget.sleepRepository.getSleepGoalMinutes();
      final customSleepGoal = await widget.sleepRepository.hasCustomSleepGoal();
      final targets = await widget.nutritionRepository.getTargetsForDate(
        lastDay,
      );

      // A goal changed mid-period is judged against the number that was in
      // force on that day, not against today's number.
      final caloriesGoalByDay = <DateTime, double?>{};
      for (final day
          in nutrition.map((entry) => weightDateOnly(entry.date)).toSet()) {
        if (day.isBefore(range.start) || !day.isBefore(range.end)) continue;
        final dayTargets = await widget.nutritionRepository.getTargetsForDate(
          day,
        );
        caloriesGoalByDay[day] = dayTargets.caloriesKcal;
      }

      final waterGoalByDay = <DateTime, int?>{};
      for (final day
          in water.map((entry) => weightDateOnly(entry.dateTime)).toSet()) {
        if (day.isBefore(range.start) || !day.isBefore(range.end)) continue;
        waterGoalByDay[day] = await widget.waterRepository.getDailyGoalMlFor(
          day,
        );
      }

      final analytics = ProgressAnalytics.build(
        start: range.start,
        end: range.end,
        sessions: sessions,
        nutritionEntries: nutrition,
        waterEntries: water,
        sleepRecords: sleep,
        caloriesGoalByDay: caloriesGoalByDay,
        waterGoalMl: await widget.waterRepository.getDailyGoalMl(),
        waterGoalByDay: waterGoalByDay,
        sleepGoalMinutes: sleepGoal,
        nutritionTargets: targets,
      );

      if (!mounted) return;
      setState(() {
        _analytics = analytics;
        _customSleepGoal = customSleepGoal;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/progress/analytics_screen.dart', error);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = tr(context, 'couldNotLoadYourAnalytics');
      });
    }
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: _today,
      initialDateRange: _customRange,
    );
    if (picked == null) return;
    setState(() {
      _customRange = picked;
      _period = _Period.custom;
    });
    await _load();
  }

  Future<void> _changePeriod(int index) async {
    final period = _Period.values[index];
    if (period == _Period.custom) {
      await _pickCustomRange();
      return;
    }
    setState(() => _period = period);
    await _load();
  }

  void _close(ProgressDestination destination) =>
      Navigator.of(context).pop(destination);

  bool get _canOpenTab => widget.onOpenTab != null;

  bool get _canOpenWater => widget.onOpenWater != null;

  Future<void> _openSession(WorkoutSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSessionDetailsScreen(
          session: session,
          repository: widget.workoutRepository,
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Scaffold(
      backgroundColor: _pageColor,
      appBar: AppPageHeader(title: tr(context, 'analytics')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildError()
          : RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText),
            ),
            const SizedBox(height: 14),
            FilledButton(onPressed: _load, child: Text(tr(context, 'retry'))),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 26),
      children: <Widget>[
        ProgressChips(
          labels: _periodLabels,
          index: _period.index,
          isArabic: _isArabic,
          onChanged: _changePeriod,
        ),
        const SizedBox(height: 8),
        Text(
          _rangeLabel(),
          style: TextStyle(color: AppColors.mutedText, fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            context,
            'everyChangeHereIsComparedWithThePeriodRightBeforeThisOne',
          ),
          style: TextStyle(color: AppColors.mutedText, fontSize: 13),
        ),
        const SizedBox(height: 18),
        ..._workoutSection(analytics.workouts),
        const SizedBox(height: 20),
        ..._nutritionSection(analytics.nutrition),
        const SizedBox(height: 20),
        ..._waterSection(analytics.water),
        const SizedBox(height: 20),
        ..._sleepSection(analytics.sleep),
        const SizedBox(height: 16),
        Text(
          _text(
            'Only the days you recorded something count toward an average. '
                'Nothing on this page is estimated.',
            'تُحسَب المتوسطات من الأيام التي سُجّلت فيها فقط. لا يوجد رقم تقديري في هذه الصفحة.',
          ),
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  String _rangeLabel() {
    final range = _range;
    final lastDay = range.end.subtract(const Duration(days: 1));
    final start = weightFormatShortDate(range.start, isArabic: _isArabic);
    final end = weightFormatDate(lastDay, isArabic: _isArabic);
    return '$start - $end';
  }

  // ---------------------------------------------------------------- workouts

  List<Widget> _workoutSection(WorkoutAnalytics data) {
    if (!data.hasData) {
      return <Widget>[
        ProgressSectionTitle(title: tr(context, 'workouts')),
        const SizedBox(height: 8),
        _emptyCard(
          icon: Icons.fitness_center_rounded,
          color: _workoutColor,
          background: _workoutBackground,
          title: tr(context, 'noWorkoutsRecordedYet'),
          body: tr(context, 'completeYourFirstWorkoutToSeeYourProgressHere'),
          actionLabel: tr(context, 'openWorkouts'),
          onAction: _canOpenTab
              ? () => _close(const ProgressDestination.tab(2))
              : null,
        ),
      ];
    }

    final target = tr(context, 'weeklyTargetNotSetYet');

    return <Widget>[
      ProgressSectionTitle(title: tr(context, 'workouts')),
      const SizedBox(height: 8),
      _card(
        children: <Widget>[
          _cardHeader(
            icon: Icons.fitness_center_rounded,
            color: _workoutColor,
            background: _workoutBackground,
            title: tr(context, 'completedWorkouts'),
            trailing: _comparisonPill(
              data.completedDelta,
              unitEn: data.completed == 1 ? 'session' : 'sessions',
              unitAr: 'جلسة',
            ),
          ),
          const SizedBox(height: 8),
          _bigValue(
            '${data.completed}',
            progressCountLabel(
              data.completed,
              isArabic: _isArabic,
              enOne: 'workout',
              enMany: 'workouts',
              arOne: 'تمرين',
              arTwo: 'تمرينين',
              arFew: 'تمارين',
              arMany: 'تمرين',
            ),
          ),
          const SizedBox(height: 12),
          _miniStats(<Widget>[
            _miniStat(tr(context, 'partial'), '${data.partiallyCompleted}'),
            _miniStat(
              tr(context, 'exercisesDone'),
              '${data.completedExercises}',
            ),
            _miniStat(tr(context, 'activeDays'), '${data.activeDays}'),
          ]),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _text(
                    'Active days: ${data.activeDays} of ${data.days} '
                        '${progressDaysLabel(data.days, isArabic: _isArabic)}',
                    'أيام النشاط: ${data.activeDays} من ${data.days} '
                        '${progressDaysLabel(data.days, isArabic: _isArabic)}',
                  ),
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
              ),
              Text(
                data.consistencyPercent == null
                    ? '—'
                    : '${data.consistencyPercent}%',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ProgressTrack(ratio: data.consistencyRatio, color: _workoutColor),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Icon(Icons.flag_outlined, size: 14, color: AppColors.mutedText),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  target,
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 10),
      _chartCard(
        title: tr(context, 'workoutActivity'),
        subtitle: tr(context, 'sessionsPerDayAGreyLineMeansNoSessionThatDay'),
        chart: AnalyticsBarChart(
          buckets: data.buckets,
          color: _workoutColor,
          isArabic: _isArabic,
          maxLabel: trArgs(
            context,
            'peakDayBucketmaxDataBucketsRound',
            <String>['${_bucketMax(data.buckets).round()}'],
          ),
        ),
      ),
      if (data.recent.isNotEmpty) ...<Widget>[
        const SizedBox(height: 10),
        _card(
          children: <Widget>[
            Text(
              tr(context, 'recentWorkouts'),
              style: TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            for (final session in data.recent)
              _sessionRow(
                title: _isArabic ? session.dayTitleAr : session.dayTitleEn,
                split: _isArabic ? session.splitTitleAr : session.splitTitleEn,
                date: weightFormatShortDate(
                  session.startedAt,
                  isArabic: _isArabic,
                ),
                ratio: session.completionRatio,
                status: session.status,
                onTap: () => _openSession(session),
              ),
          ],
        ),
      ],
      const SizedBox(height: 10),
      if (_canOpenTab)
        ProgressLinkTile(
          icon: Icons.fitness_center_rounded,
          label: tr(context, 'openWorkouts'),
          isArabic: _isArabic,
          onTap: () => _close(const ProgressDestination.tab(2)),
        ),
    ];
  }

  Widget _sessionRow({
    required String title,
    required String split,
    required String date,
    required double ratio,
    required WorkoutSessionStatus status,
    required VoidCallback onTap,
  }) {
    final (String label, Color color, Color background) = switch (status) {
      WorkoutSessionStatus.partiallyCompleted => (
        tr(context, 'partial2'),
        appPalette.warning,
        appPalette.tint(appPalette.orange),
      ),
      WorkoutSessionStatus.inProgress => (
        tr(context, 'inProgress'),
        _workoutColor,
        _workoutBackground,
      ),
      WorkoutSessionStatus.completed => (
        tr(context, 'completed'),
        _success,
        _successBackground,
      ),
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title.isEmpty ? split : title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$split · $date · ${(ratio * 100).round()}%',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ProgressPill(text: label, color: color, background: background),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- nutrition

  List<Widget> _nutritionSection(NutritionAnalytics data) {
    if (!data.hasData) {
      return <Widget>[
        ProgressSectionTitle(title: tr(context, 'nutrition')),
        const SizedBox(height: 8),
        _emptyCard(
          icon: Icons.restaurant_rounded,
          color: _nutritionColor,
          background: _nutritionBackground,
          title: tr(context, 'noMealsLoggedYet'),
          body: tr(context, 'logYourMealsToUnlockNutritionAnalytics'),
          actionLabel: tr(context, 'openNutrition'),
          onAction: _canOpenTab
              ? () => _close(const ProgressDestination.tab(1))
              : null,
        ),
      ];
    }

    final loggedDays = data.loggedDays;
    final goal = data.caloriesGoal;

    return <Widget>[
      ProgressSectionTitle(title: tr(context, 'nutrition')),
      const SizedBox(height: 8),
      _card(
        children: <Widget>[
          _cardHeader(
            icon: Icons.restaurant_rounded,
            color: _nutritionColor,
            background: _nutritionBackground,
            title: tr(context, 'dailyAverage'),
            trailing: _comparisonPill(
              data.caloriesDelta,
              unitEn: 'kcal',
              unitAr: 'كالوري',
              positiveIsGood: false,
              decimals: 0,
            ),
          ),
          const SizedBox(height: 8),
          _bigValue(
            data.avgCalories == null
                ? '—'
                : weightBidiNumber(progressThousands(data.avgCalories!)),
            tr(context, 'kcalPerDay'),
          ),
          const SizedBox(height: 4),
          Text(
            _text(
              'Over $loggedDays logged '
                  '${progressDaysLabel(loggedDays, isArabic: _isArabic)}',
              'على $loggedDays '
                  '${progressDaysLabel(loggedDays, isArabic: _isArabic)} مسجل',
            ),
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (goal != null && goal > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: _softFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      trArgs(
                        context,
                        'dailyGoalProgressthousandsGoalKcal',
                        <String>[(progressThousands(goal))],
                      ),
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (data.daysWithGoal > 0)
                    ProgressPill(
                      text: _text(
                        '${data.daysInsideTarget} of ${data.daysWithGoal} '
                            'on target',
                        '${data.daysInsideTarget} من ${data.daysWithGoal} '
                            'داخل الهدف',
                      ),
                      color: _success,
                      background: _successBackground,
                    ),
                ],
              ),
            )
          else
            _note(
              _text(
                'No calorie goal set. Set one in Nutrition to see how many '
                    'days land on it.',
                'لا يوجد هدف سعرات محدد. حدده من التغذية لترى عدد الأيام التي بقيت فيها داخل الهدف.',
              ),
            ),
          if (data.hasMacros) ...<Widget>[
            const SizedBox(height: 12),
            _miniStats(<Widget>[
              _miniStat(
                tr(context, 'protein'),
                data.avgProteinG == null
                    ? '—'
                    : '${progressThousands(data.avgProteinG!)} g',
              ),
              _miniStat(
                tr(context, 'carbs'),
                data.avgCarbsG == null
                    ? '—'
                    : '${progressThousands(data.avgCarbsG!)} g',
              ),
              _miniStat(
                tr(context, 'fat'),
                data.avgFatG == null
                    ? '—'
                    : '${progressThousands(data.avgFatG!)} g',
              ),
            ]),
            if (data.proteinTargetG != null ||
                data.carbsTargetG != null ||
                data.fatTargetG != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _text(
                  'Targets: protein ${_grams(data.proteinTargetG)}, '
                      'carbs ${_grams(data.carbsTargetG)}, '
                      'fat ${_grams(data.fatTargetG)} per day',
                  'الهدف: بروتين ${_grams(data.proteinTargetG)}، '
                      'كربوهيدرات ${_grams(data.carbsTargetG)}، '
                      'دهون ${_grams(data.fatTargetG)} في اليوم',
                ),
                style: TextStyle(color: AppColors.mutedText, fontSize: 13),
              ),
            ],
          ],
        ],
      ),
      const SizedBox(height: 10),
      _chartCard(
        title: tr(context, 'caloriesPerDay'),
        subtitle: tr(context, 'theDashedLineIsYourDailyGoal'),
        chart: AnalyticsBarChart(
          buckets: data.buckets,
          color: _nutritionColor,
          isArabic: _isArabic,
          goalValue: goal,
          maxLabel: trArgs(
            context,
            'highestProgressthousandsBucketmaxDataBuckets',
            <String>[(progressThousands(_bucketMax(data.buckets)))],
          ),
          goalLabel: goal == null || goal <= 0
              ? null
              : trArgs(context, 'goalProgressthousandsGoal', <String>[
                  (progressThousands(goal)),
                ]),
        ),
      ),
      const SizedBox(height: 10),
      if (_canOpenTab)
        ProgressLinkTile(
          icon: Icons.restaurant_rounded,
          label: tr(context, 'openNutrition'),
          isArabic: _isArabic,
          color: _nutritionColor,
          onTap: () => _close(const ProgressDestination.tab(1)),
        ),
    ];
  }

  String _grams(double? value) =>
      value == null ? '—' : '${progressThousands(value)} g';

  // ------------------------------------------------------------------- water

  List<Widget> _waterSection(WaterAnalytics data) {
    if (!data.hasData) {
      return <Widget>[
        ProgressSectionTitle(title: tr(context, 'water')),
        const SizedBox(height: 8),
        _emptyCard(
          icon: Icons.water_drop_rounded,
          color: _waterColor,
          background: _waterBackground,
          title: tr(context, 'noWaterLoggedYet'),
          body: tr(context, 'startTrackingYourDailyWaterIntake'),
          actionLabel: tr(context, 'openTheWaterPage'),
          onAction: _canOpenWater
              ? () => _close(const ProgressDestination.water())
              : null,
        ),
      ];
    }

    final goal = data.goalMl;
    final average = data.avgMl;

    return <Widget>[
      ProgressSectionTitle(title: tr(context, 'water')),
      const SizedBox(height: 8),
      _card(
        children: <Widget>[
          _cardHeader(
            icon: Icons.water_drop_rounded,
            color: _waterColor,
            background: _waterBackground,
            title: tr(context, 'dailyAverage'),
            trailing: _comparisonPillMl(data.avgDelta),
          ),
          const SizedBox(height: 8),
          _bigValue(
            average == null
                ? '—'
                : weightBidiNumber(waterFormatLiters(average.round())),
            tr(context, 'lPerDay'),
          ),
          const SizedBox(height: 4),
          Text(
            _text(
              'Over ${data.loggedDays} logged '
                  '${progressDaysLabel(data.loggedDays, isArabic: _isArabic)}',
              'على ${data.loggedDays} '
                  '${progressDaysLabel(data.loggedDays, isArabic: _isArabic)} مسجل',
            ),
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (goal != null && goal > 0) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    trArgs(context, 'dailyGoalWaterformatlitersGoalL', <String>[
                      (waterFormatLiters(goal)),
                    ]),
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _text(
                    '${data.daysAchieved} of ${data.days} '
                        '${progressDaysLabel(data.days, isArabic: _isArabic)} '
                        'reached',
                    '${data.daysAchieved} من ${data.days} '
                        '${progressDaysLabel(data.days, isArabic: _isArabic)} '
                        'وصلت للهدف',
                  ),
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ProgressTrack(
              ratio: (data.daysAchieved / (data.days == 0 ? 1 : data.days))
                  .clamp(0.0, 1.0)
                  .toDouble(),
              color: _waterColor,
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Text(
                  tr(context, 'hydrationConsistency'),
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
                const Spacer(),
                Text(
                  data.consistencyPercent == null
                      ? '—'
                      : '${data.consistencyPercent}%',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ] else
            _note(
              _text(
                'No water goal set. Set one on the Water page to see how many '
                    'days reach it.',
                'لا يوجد هدف مياه محدد. حدده من صفحة المياه لترى عدد الأيام التي وصلت فيها إلى الهدف.',
              ),
            ),
        ],
      ),
      const SizedBox(height: 10),
      _chartCard(
        title: tr(context, 'waterPerDay'),
        subtitle: tr(context, 'theDashedLineIsYourDailyGoal'),
        chart: AnalyticsBarChart(
          buckets: data.buckets,
          color: _waterColor,
          isArabic: _isArabic,
          goalValue: goal?.toDouble(),
          maxLabel: trArgs(
            context,
            'highestWaterformatlitersBucketmaxDataBucketsRoundL',
            <String>[(waterFormatLiters(_bucketMax(data.buckets).round()))],
          ),
          goalLabel: goal == null || goal <= 0
              ? null
              : trArgs(context, 'goalWaterformatlitersGoalL', <String>[
                  (waterFormatLiters(goal)),
                ]),
        ),
      ),
      const SizedBox(height: 10),
      if (_canOpenWater)
        ProgressLinkTile(
          icon: Icons.water_drop_rounded,
          label: tr(context, 'openTheWaterPage'),
          isArabic: _isArabic,
          color: _waterColor,
          onTap: () => _close(const ProgressDestination.water()),
        ),
    ];
  }

  // ------------------------------------------------------------------- sleep

  List<Widget> _sleepSection(SleepAnalytics data) {
    if (!data.hasData) {
      return <Widget>[
        ProgressSectionTitle(title: tr(context, 'sleep')),
        const SizedBox(height: 8),
        _emptyCard(
          icon: Icons.nightlight_round,
          color: _sleepColor,
          background: _sleepBackground,
          title: tr(context, 'noSleepRecordedYet'),
          body: tr(context, 'recordYourSleepToDiscoverYourPatterns'),
          actionLabel: tr(context, 'openSleep'),
          onAction: _canOpenTab
              ? () => _close(const ProgressDestination.tab(3))
              : null,
        ),
      ];
    }

    final average = data.avgMinutes;

    return <Widget>[
      ProgressSectionTitle(title: tr(context, 'sleep')),
      const SizedBox(height: 8),
      _card(
        children: <Widget>[
          _cardHeader(
            icon: Icons.nightlight_round,
            color: _sleepColor,
            background: _sleepBackground,
            title: tr(context, 'averageNight'),
            trailing: _comparisonPill(
              data.avgDelta,
              unitEn: 'min',
              unitAr: 'دقيقة',
            ),
          ),
          const SizedBox(height: 8),
          _bigValue(
            average == null
                ? '—'
                : weightBidiNumber(progressClockDuration(average)),
            tr(context, 'hPerNight'),
          ),
          const SizedBox(height: 4),
          Text(
            _text(
              '${data.nights} '
                  '${progressNightsLabel(data.nights, isArabic: _isArabic)} '
                  'recorded',
              '${data.nights} '
                  '${progressNightsLabel(data.nights, isArabic: _isArabic)} مسجلة',
            ),
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _text(
                    'Goal ${progressClockDuration(data.goalMinutes)} h'
                        '${_customSleepGoal ? '' : ' (default)'}',
                    'الهدف ${progressClockDuration(data.goalMinutes)} ساعة'
                        '${_customSleepGoal ? '' : ' (افتراضي)'}',
                  ),
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                trArgs(context, 'dataNightsatgoalOfDataNightsAtGoal', <String>[
                  '${data.nightsAtGoal}',
                  '${data.nights}',
                ]),
                style: TextStyle(color: AppColors.mutedText, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ProgressTrack(
            ratio: data.nights == 0 ? 0 : data.nightsAtGoal / data.nights,
            color: _sleepColor,
          ),
          const SizedBox(height: 12),
          _miniStats(<Widget>[
            _miniStat(
              tr(context, 'avgBedtime'),
              data.avgBedtimeMinutes == null
                  ? '—'
                  : weightBidiNumber(
                      progressClockDuration(data.avgBedtimeMinutes!),
                    ),
            ),
            _miniStat(
              tr(context, 'avgWakeUp'),
              data.avgWakeMinutes == null
                  ? '—'
                  : weightBidiNumber(
                      progressClockDuration(data.avgWakeMinutes!),
                    ),
            ),
            _miniStat(
              tr(context, 'variation'),
              data.spreadMinutes == null
                  ? '—'
                  : '±${data.spreadMinutes} ${tr(context, 'min')}',
            ),
          ]),
        ],
      ),
      const SizedBox(height: 10),
      _chartCard(
        title: tr(context, 'sleepPerNight'),
        subtitle: tr(context, 'theDashedLineIsYourSleepGoal'),
        chart: AnalyticsBarChart(
          buckets: data.buckets,
          color: _sleepColor,
          isArabic: _isArabic,
          goalValue: data.goalMinutes.toDouble(),
          maxLabel: trArgs(
            context,
            'longestProgressclockdurationBucketmaxDataBucketsRound',
            <String>[(progressClockDuration(_bucketMax(data.buckets).round()))],
          ),
          goalLabel: trArgs(
            context,
            'goalProgressclockdurationDataGoalminutes',
            <String>[(progressClockDuration(data.goalMinutes))],
          ),
        ),
      ),
      const SizedBox(height: 10),
      if (_canOpenTab)
        ProgressLinkTile(
          icon: Icons.nightlight_round,
          label: tr(context, 'openSleep'),
          isArabic: _isArabic,
          color: _sleepColor,
          onTap: () => _close(const ProgressDestination.tab(3)),
        ),
    ];
  }

  // ------------------------------------------------------------------- parts

  double _bucketMax(List<AnalyticsBucket> buckets) {
    double max = 0;
    for (final bucket in buckets) {
      if (bucket.hasData && bucket.value > max) max = bucket.value;
    }
    return max;
  }

  Widget _card({required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: progressCardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _chartCard({
    required String title,
    required String subtitle,
    required Widget chart,
  }) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 12),
          chart,
        ],
      ),
    );
  }

  Widget _cardHeader({
    required IconData icon,
    required Color color,
    required Color background,
    required String title,
    Widget? trailing,
  }) {
    return Row(
      children: <Widget>[
        ProgressIconBadge(
          icon: icon,
          color: color,
          background: background,
          size: 30,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.mutedText,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }

  Widget _bigValue(String value, String unit) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        Text(
          value,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            unit,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _miniStats(List<Widget> stats) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: _softFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (int i = 0; i < stats.length; i++) ...<Widget>[
            if (i > 0)
              Container(
                width: 1,
                height: 26,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                color: appPalette.border,
              ),
            Expanded(child: stats[i]),
          ],
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 2,
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 13,
            height: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _note(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: _softFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: AppColors.mutedText,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A change against the previous period. Null means there is nothing to
  /// compare with, and the pill says exactly that instead of showing a zero.
  Widget _comparisonPill(
    num? delta, {
    required String unitEn,
    required String unitAr,
    bool positiveIsGood = true,
    int decimals = 0,
  }) {
    if (delta == null) {
      return ProgressPill(
        text: tr(context, 'noComparisonPeriod'),
        color: AppColors.mutedText,
        background: _softFill,
      );
    }
    final value = delta.toDouble();
    final magnitude = decimals > 0
        ? value.abs().toStringAsFixed(decimals)
        : progressThousands(value.abs());
    if (value.abs() < 0.5) {
      return ProgressPill(
        text: tr(context, 'noChange'),
        color: AppColors.mutedText,
        background: _softFill,
      );
    }
    final sign = value > 0 ? '+' : '−';
    final text = weightBidiNumber(
      '$sign$magnitude ${_isArabic ? unitAr : unitEn}',
    );
    final positive = value > 0;
    final color = !positiveIsGood
        ? appPalette.muted
        : positive
        ? _success
        : AppColors.error;
    final background = !positiveIsGood
        ? appPalette.tintBlue
        : positive
        ? _successBackground
        : appPalette.tint(appPalette.red);
    return ProgressPill(text: text, color: color, background: background);
  }

  Widget _comparisonPillMl(double? delta) {
    if (delta == null) {
      return ProgressPill(
        text: tr(context, 'noComparisonPeriod'),
        color: AppColors.mutedText,
        background: _softFill,
      );
    }
    final liters = delta / 1000;
    if (liters.abs() < 0.05) {
      return ProgressPill(
        text: tr(context, 'noChange'),
        color: AppColors.mutedText,
        background: _softFill,
      );
    }
    final sign = liters > 0 ? '+' : '−';
    final text = weightBidiNumber(
      '$sign${liters.abs().toStringAsFixed(1)} ${tr(context, 'l')}',
    );
    return ProgressPill(
      text: text,
      color: liters > 0 ? _success : AppColors.error,
      background: liters > 0
          ? _successBackground
          : appPalette.tint(appPalette.red),
    );
  }

  Widget _emptyCard({
    required IconData icon,
    required Color color,
    required Color background,
    required String title,
    required String body,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              ProgressIconBadge(
                icon: icon,
                color: color,
                background: background,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              color: AppColors.mutedText,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              height: 46,
              child: FilledButton(
                onPressed: onAction,
                child: Text(actionLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
