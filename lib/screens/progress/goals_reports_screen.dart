import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:printing/printing.dart';

import '../../app/app_theme.dart';
import '../../models/sleep_record.dart';
import '../../models/water_entry.dart';
import '../../models/weight_entry.dart';
import '../../models/workout_session.dart';
import '../../services/local_nutrition_repository.dart';
import '../../services/local_sleep_repository.dart';
import '../../services/local_water_repository.dart';
import '../../services/local_weight_repository.dart';
import '../../services/local_workout_goal_repository.dart';
import '../../services/cardio_workout_history_repository.dart';
import '../../services/nutrition_repository.dart';
import '../../services/sleep_repository.dart';
import '../../services/water_repository.dart';
import '../../services/weight_repository.dart';
import '../../services/workout_goal_repository.dart';
import '../../services/workout_history_repository.dart';
import 'analytics_screen.dart';
import 'progress_analytics.dart';
import 'progress_format.dart';
import 'progress_goals.dart';
import 'report_pdf.dart';
import 'progress_widgets.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

Color get _pageColor => appPalette.background;
Color get _success => appPalette.green;
Color get _successBackground => appPalette.tint(appPalette.green);
Color get _warn => appPalette.warning;
Color get _warnBackground => appPalette.tint(appPalette.orange);
Color get _danger => appPalette.red;
Color get _dangerBackground => appPalette.tint(appPalette.red);
Color get _softFill => appPalette.tintBlue;
Color get _workoutColor => appPalette.accent;
Color get _workoutBackground => appPalette.tintBlue;
Color get _nutritionColor => appPalette.orange;
Color get _nutritionBackground => appPalette.tint(appPalette.orange);
Color get _waterColor => appPalette.waterBlue;
Color get _waterBackground => appPalette.tint(appPalette.waterBlue);
Color get _sleepColor => appPalette.purple;
Color get _sleepBackground => appPalette.tintPurple;

const List<String> _arabicMonths = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _englishMonths = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Goals and reports: what the user is aiming at, how this month compares with
/// the month before, and the sentences that follow from those numbers.
class GoalsReportsScreen extends StatefulWidget {
  GoalsReportsScreen({
    super.key,
    this.onOpenTab,
    this.onOpenWater,
    this.today,
    WaterRepository? waterRepository,
    NutritionRepository? nutritionRepository,
    SleepRepository? sleepRepository,
    WorkoutHistoryRepository? workoutRepository,
    WeightRepository? weightRepository,
    WorkoutGoalRepository? workoutGoalRepository,
    this.sharePdf,
  }) : waterRepository = waterRepository ?? LocalWaterRepository(),
       nutritionRepository = nutritionRepository ?? LocalNutritionRepository(),
       sleepRepository = sleepRepository ?? LocalSleepRepository(),
       workoutRepository =
           workoutRepository ?? CardioMergedWorkoutHistoryRepository(),
       weightRepository = weightRepository ?? LocalWeightRepository(),
       workoutGoalRepository =
           workoutGoalRepository ?? LocalWorkoutGoalRepository();

  /// Used only to know which links can be offered; the page returns a
  /// [ProgressDestination] for the caller to act on.
  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onOpenWater;

  final DateTime? today;

  final WaterRepository waterRepository;
  final NutritionRepository nutritionRepository;
  final SleepRepository sleepRepository;
  final WorkoutHistoryRepository workoutRepository;
  final WeightRepository weightRepository;
  final WorkoutGoalRepository workoutGoalRepository;

  /// Sends the finished PDF to the share sheet. Overridden in tests so the
  /// bytes can be checked without touching a platform channel.
  final Future<void> Function(Uint8List bytes, String filename)? sharePdf;

  @override
  State<GoalsReportsScreen> createState() => _GoalsReportsScreenState();
}

class _GoalsReportsScreenState extends State<GoalsReportsScreen> {
  bool _loading = true;
  String? _error;

  GoalReading _weightGoal = const GoalReading(
    status: GoalStatus.notSet,
    ratio: 0,
  );
  GoalReading _workoutGoal = const GoalReading(
    status: GoalStatus.notSet,
    ratio: 0,
  );
  GoalReading _caloriesReading = const GoalReading(
    status: GoalStatus.notSet,
    ratio: 0,
  );
  GoalReading _waterGoal = const GoalReading(
    status: GoalStatus.notSet,
    ratio: 0,
  );
  GoalReading _sleepGoal = const GoalReading(
    status: GoalStatus.notSet,
    ratio: 0,
  );

  double? _weightStart;
  double? _weightCurrent;
  double? _weightTarget;
  int _workoutsDone = 0;
  int _weeklyTarget = WorkoutGoalRepository.defaultWeeklyTarget;
  bool _customWeeklyTarget = false;
  double? _caloriesToday;
  double? _caloriesTarget;
  int? _waterTodayMl;
  int? _waterGoalMl;
  int? _sleepLastNightMinutes;
  int _sleepGoalMinutes = 8 * 60;

  MonthlyReport? _report;
  bool _exporting = false;

  /// Captured when the PDF is exported. The whole report sits inside it.
  final GlobalKey _reportKey = GlobalKey();

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  DateTime get _today => weightDateOnly(widget.today ?? DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    final today = _today;
    try {
      final weights = await widget.weightRepository.getEntries();
      final weightTarget = await widget.weightRepository.getTargetWeightKg();
      final sessions = await widget.workoutRepository.getSessions();
      final weeklyTarget = await widget.workoutGoalRepository.getWeeklyTarget();
      final customWeeklyTarget = await widget.workoutGoalRepository
          .hasCustomWeeklyTarget();
      final nutritionToday = await widget.nutritionRepository.getEntriesForDate(
        today,
      );
      final nutritionTargets = await widget.nutritionRepository
          .getTargetsForDate(today);
      final waterEntries = await widget.waterRepository.getEntries();
      final waterGoal = await widget.waterRepository.getDailyGoalMlFor(today);
      final sleepRecords = await widget.sleepRepository.getRecords();
      final sleepGoal = await widget.sleepRepository.getSleepGoalMinutes();

      // This month and the month before, measured with the same rules the
      // Analytics page uses.
      final monthStart = DateTime(today.year, today.month);
      final previousMonthStart = DateTime(today.year, today.month - 1);
      final monthEnd = DateTime(today.year, today.month, today.day + 1);

      final current = await _analyticsFor(
        start: monthStart,
        end: monthEnd,
        sessions: sessions,
        waterEntries: waterEntries,
        sleepRecords: sleepRecords,
        sleepGoalMinutes: sleepGoal,
      );
      final previous = await _analyticsFor(
        start: previousMonthStart,
        end: monthStart,
        sessions: sessions,
        waterEntries: waterEntries,
        sleepRecords: sleepRecords,
        sleepGoalMinutes: sleepGoal,
      );

      double? changeWithin(
        List<WeightEntry> entries,
        DateTime start,
        DateTime end,
      ) {
        final inWindow = entries
            .where(
              (entry) =>
                  !entry.recordedAt.isBefore(start) &&
                  entry.recordedAt.isBefore(end),
            )
            .toList();
        if (inWindow.length < 2) return null;
        // Entries come newest first.
        return inWindow.first.weightKg - inWindow.last.weightKg;
      }

      final caloriesToday = nutritionToday
          .map((entry) => entry.nutrientsSnapshot.caloriesKcal)
          .whereType<double>()
          .fold<double>(0, (sum, value) => sum + value);
      final hasCaloriesToday = nutritionToday.any(
        (entry) => entry.nutrientsSnapshot.caloriesKcal != null,
      );

      final todayWater = waterEntries
          .where((entry) => weightSameDay(entry.dateTime, today))
          .fold<int>(0, (sum, entry) => sum + entry.amountMl);

      final latestSleep = sleepRecords.isEmpty ? null : sleepRecords.first;

      final report = MonthlyReport.build(
        today: today,
        current: current,
        previous: previous,
        weightChangeCurrent: changeWithin(weights, monthStart, monthEnd),
        weightChangePrevious: changeWithin(
          weights,
          previousMonthStart,
          monthStart,
        ),
        weightTarget: weightTarget,
        weightCurrent: weights.isEmpty ? null : weights.first.weightKg,
      );

      if (!mounted) return;
      setState(() {
        _weightStart = weights.isEmpty ? null : weights.last.weightKg;
        _weightCurrent = weights.isEmpty ? null : weights.first.weightKg;
        _weightTarget = weightTarget;
        _weightGoal = weightGoalReading(
          startKg: _weightStart,
          currentKg: _weightCurrent,
          targetKg: weightTarget,
        );

        _workoutsDone = workoutsInWeek(
          sessions.map((session) => session.startedAt).toList(),
          today,
        );
        _weeklyTarget = weeklyTarget;
        _customWeeklyTarget = customWeeklyTarget;
        _workoutGoal = countGoalReading(
          done: _workoutsDone,
          target: weeklyTarget,
        );

        _caloriesToday = hasCaloriesToday ? caloriesToday : null;
        _caloriesTarget = nutritionTargets.caloriesKcal;
        _caloriesReading = bandGoalReading(
          value: _caloriesToday,
          target: _caloriesTarget,
        );

        _waterTodayMl = todayWater > 0 ? todayWater : null;
        _waterGoalMl = waterGoal;
        _waterGoal = minimumGoalReading(
          value: _waterTodayMl?.toDouble(),
          target: _waterGoalMl?.toDouble(),
        );

        _sleepLastNightMinutes = latestSleep?.durationMinutes;
        _sleepGoalMinutes = sleepGoal;
        _sleepGoal = minimumGoalReading(
          value: _sleepLastNightMinutes?.toDouble(),
          target: sleepGoal.toDouble(),
        );

        _report = report;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/progress/goals_reports_screen.dart', error);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _text('Could not load your goals.', 'تعذر تحميل أهدافك.');
      });
    }
  }

  Future<ProgressAnalytics> _analyticsFor({
    required DateTime start,
    required DateTime end,
    required List<WorkoutSession> sessions,
    required List<WaterEntry> waterEntries,
    required List<SleepRecord> sleepRecords,
    required int sleepGoalMinutes,
  }) async {
    final nutrition = await widget.nutritionRepository.getEntriesBetween(
      start,
      end,
    );
    final caloriesGoalByDay = <DateTime, double?>{};
    for (final day in nutrition.map((entry) => weightDateOnly(entry.date))) {
      final targets = await widget.nutritionRepository.getTargetsForDate(day);
      caloriesGoalByDay[day] = targets.caloriesKcal;
    }
    final waterGoalByDay = <DateTime, int?>{};
    for (final day in waterEntries.map(
      (entry) => weightDateOnly(entry.dateTime),
    )) {
      waterGoalByDay[day] = await widget.waterRepository.getDailyGoalMlFor(day);
    }
    return ProgressAnalytics.build(
      start: start,
      end: end,
      sessions: sessions,
      nutritionEntries: nutrition,
      waterEntries: waterEntries,
      sleepRecords: sleepRecords,
      caloriesGoalByDay: caloriesGoalByDay,
      waterGoalByDay: waterGoalByDay,
      waterGoalMl: await widget.waterRepository.getDailyGoalMl(),
      sleepGoalMinutes: sleepGoalMinutes,
      nutritionTargets: await widget.nutritionRepository.getTargetsForDate(
        end.subtract(const Duration(days: 1)),
      ),
    );
  }

  void _close(ProgressDestination destination) =>
      Navigator.of(context).pop(destination);

  Future<void> _editWeeklyTarget() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _WeeklyTargetSheet(initial: _weeklyTarget, isArabic: _isArabic),
    );
    if (picked == null) return;
    await widget.workoutGoalRepository.setWeeklyTarget(picked);
    await _load();
  }

  String _monthName(DateTime month) => _isArabic
      ? '${_arabicMonths[month.month - 1]} ${month.year}'
      : '${_englishMonths[month.month - 1]} ${month.year}';

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Scaffold(
      backgroundColor: _pageColor,
      appBar: AppPageHeader(
        title: _text('Goals & reports', 'الأهداف والتقارير'),
      ),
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
            FilledButton(
              onPressed: _load,
              child: Text(_text('Retry', 'حاول مرة أخرى')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RepaintBoundary(
            key: _reportKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  _monthName(_today),
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                ProgressSectionTitle(title: _text('Your goals', 'أهدافك')),
                const SizedBox(height: 8),
                _buildGoalsCard(),
                const SizedBox(height: 18),
                ProgressSectionTitle(
                  title: _text('Monthly report', 'تقرير الشهر'),
                  trailing: _report == null
                      ? null
                      : _text(
                          'vs ${_monthName(_report!.previousMonthStart)}',
                          'مقارنة بـ${_monthName(_report!.previousMonthStart)}',
                        ),
                ),
                const SizedBox(height: 8),
                _buildReportCard(),
                const SizedBox(height: 18),
                ProgressSectionTitle(title: _text('Your insights', 'تحليلاتك')),
                const SizedBox(height: 8),
                _buildInsightsCard(),
                const SizedBox(height: 16),
                Text(
                  _text(
                    'Every goal and every line above comes from your own records. '
                        'A goal the app does not store yet shows as not set.',
                    'كل هدف وكل سطر أعلاه من سجلاتك. أي هدف غير محفوظ في التطبيق يظهر كـ"غير محدد".',
                  ),
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (_report != null && _report!.hasData) ...<Widget>[
            const SizedBox(height: 14),
            _buildExportTile(),
          ],
        ],
      ),
    );
  }

  Widget _buildExportTile() {
    return Material(
      color: _softFill,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _exporting ? null : _exportPdf,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              if (_exporting)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  Icons.file_download_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _exporting
                      ? _text('Preparing the PDF…', 'جارٍ تجهيز ملف PDF…')
                      : _text(
                          'Export this month as PDF',
                          'تصدير تقرير الشهر PDF',
                        ),
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                _isArabic
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 17,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Draws the report at print resolution, wraps it in a one-page A4 PDF and
  /// hands it to the share sheet.
  Future<void> _exportPdf() async {
    final report = _report;
    if (report == null || !report.hasData || _exporting) return;

    setState(() => _exporting = true);
    try {
      final boundary = _reportKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary) return;
      final image = await boundary.toImage(pixelRatio: 2.4);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) return;

      final bytes = await buildMonthlyReportPdf(
        imagePng: data.buffer.asUint8List(),
      );
      final month = report.monthStart.month.toString().padLeft(2, '0');
      final filename =
          'healthylife-report-${report.monthStart.year}-$month.pdf';

      final share = widget.sharePdf;
      if (share != null) {
        await share(bytes, filename);
      } else {
        await Printing.sharePdf(bytes: bytes, filename: filename);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Widget _buildGoalsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      decoration: progressCardDecoration(),
      child: Column(
        children: <Widget>[
          _goalRow(
            icon: Icons.monitor_weight_rounded,
            color: AppColors.primary,
            background: appPalette.tintBlue,
            title: _text('Weight', 'الوزن'),
            detail: _weightDetail(),
            reading: _weightGoal,
            onTap: () => _close(const ProgressDestination.weight()),
          ),
          _goalRow(
            icon: Icons.fitness_center_rounded,
            color: _workoutColor,
            background: _workoutBackground,
            title: _text('Weekly workouts', 'تمارين الأسبوع'),
            detail: _text(
              '$_workoutsDone of $_weeklyTarget '
                  '${progressSessionsLabel(_weeklyTarget, isArabic: _isArabic)}',
              '$_workoutsDone من $_weeklyTarget '
                  '${progressSessionsLabel(_weeklyTarget, isArabic: _isArabic)}',
            ),
            reading: _workoutGoal,
            onTap: _editWeeklyTarget,
            actionHint: _customWeeklyTarget
                ? null
                : _text('Default target', 'هدف افتراضي'),
          ),
          _goalRow(
            icon: Icons.restaurant_rounded,
            color: _nutritionColor,
            background: _nutritionBackground,
            title: _text('Daily calories', 'سعرات اليوم'),
            detail: _caloriesDetail(),
            reading: _caloriesReading,
            onTap: widget.onOpenTab == null
                ? null
                : () => _close(const ProgressDestination.tab(1)),
          ),
          _goalRow(
            icon: Icons.water_drop_rounded,
            color: _waterColor,
            background: _waterBackground,
            title: _text('Daily water', 'مياه اليوم'),
            detail: _waterDetail(),
            reading: _waterGoal,
            onTap: widget.onOpenWater == null
                ? null
                : () => _close(const ProgressDestination.water()),
          ),
          _goalRow(
            icon: Icons.bedtime_rounded,
            color: _sleepColor,
            background: _sleepBackground,
            title: _text('Sleep', 'النوم'),
            detail: _sleepDetail(),
            reading: _sleepGoal,
            onTap: widget.onOpenTab == null
                ? null
                : () => _close(const ProgressDestination.tab(3)),
            last: true,
          ),
        ],
      ),
    );
  }

  String _weightDetail() {
    final current = _weightCurrent;
    final target = _weightTarget;
    if (current == null) {
      return _text('No measurement yet', 'لا يوجد قياس بعد');
    }
    if (target == null) {
      return _text('No target set', 'لا يوجد هدف محدد');
    }
    return _text(
      '${weightFormatKg(current)} of ${weightFormatKg(target)} kg',
      '${weightFormatKg(current)} من ${weightFormatKg(target)} كجم',
    );
  }

  String _caloriesDetail() {
    final value = _caloriesToday;
    final target = _caloriesTarget;
    if (value == null) {
      return _text('Nothing logged today', 'لا يوجد تسجيل اليوم');
    }
    if (target == null || target <= 0) {
      return _text('No calorie goal set', 'لا يوجد هدف سعرات');
    }
    return _text(
      '${progressThousands(value)} of ${progressThousands(target)}',
      '${progressThousands(value)} من ${progressThousands(target)}',
    );
  }

  String _waterDetail() {
    final value = _waterTodayMl;
    final target = _waterGoalMl;
    if (value == null) {
      return _text('Nothing logged today', 'لا يوجد تسجيل اليوم');
    }
    if (target == null || target <= 0) {
      return _text('No water goal set', 'لا يوجد هدف مياه');
    }
    return _text(
      '${waterFormatLiters(value)} of ${waterFormatLiters(target)} L',
      '${waterFormatLiters(value)} من ${waterFormatLiters(target)} لتر',
    );
  }

  String _sleepDetail() {
    final value = _sleepLastNightMinutes;
    final target = _sleepGoalMinutes;
    if (value == null) {
      return _text('No night recorded yet', 'لا توجد ليلة مسجلة');
    }
    return _text(
      '${progressClockDuration(value)} of ${progressClockDuration(target)}',
      '${progressClockDuration(value)} من ${progressClockDuration(target)}',
    );
  }

  Widget _goalRow({
    required IconData icon,
    required Color color,
    required Color background,
    required String title,
    required String detail,
    required GoalReading reading,
    VoidCallback? onTap,
    String? actionHint,
    bool last = false,
  }) {
    final (String label, Color statusColor, Color statusBackground) =
        _statusStyle(reading.status);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.only(top: 9, bottom: last ? 9 : 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  ProgressIconBadge(
                    icon: icon,
                    color: color,
                    background: background,
                    size: 30,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (actionHint != null)
                          Text(
                            actionHint,
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ProgressPill(
                    text: label,
                    color: statusColor,
                    background: statusBackground,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ProgressTrack(ratio: reading.ratio, color: color),
            ],
          ),
        ),
      ),
    );
  }

  (String, Color, Color) _statusStyle(GoalStatus status) {
    return switch (status) {
      GoalStatus.reached => (
        _text('Inside the goal', 'داخل الهدف'),
        _success,
        _successBackground,
      ),
      GoalStatus.onTrack => (
        _text('On track', 'على المسار'),
        _success,
        _successBackground,
      ),
      GoalStatus.close => (_text('Close', 'قريب'), _warn, _warnBackground),
      GoalStatus.below => (
        _text('Below goal', 'أقل من الهدف'),
        _danger,
        _dangerBackground,
      ),
      GoalStatus.notSet => (
        _text('Not set', 'غير محدد'),
        AppColors.mutedText,
        _softFill,
      ),
      // Only the weekly workout count reaches this state: the target is real
      // but nothing has been logged toward it, so the row stays neutral
      // instead of reading as a missed goal.
      GoalStatus.notStarted => (
        _text('No workouts yet', 'لا توجد تمارين بعد'),
        AppColors.mutedText,
        _softFill,
      ),
    };
  }

  Widget _buildReportCard() {
    final report = _report;
    if (report == null || !report.hasData) {
      return _noteCard(
        icon: Icons.bar_chart_rounded,
        text: _text(
          'No records this month yet, so there is nothing to compare.',
          'لا توجد سجلات لهذا الشهر، فلا يوجد ما نقارنه.',
        ),
      );
    }

    final monthLabel = _monthName(report.monthStart);
    final previousLabel = _monthName(report.previousMonthStart);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(15, 12, 15, 6),
      decoration: progressCardDecoration(),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                flex: 4,
                child: Text(
                  _text('Metric', 'المقياس'),
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  monthLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  previousLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
              ),
              const SizedBox(width: 18),
            ],
          ),
          Divider(height: 12, color: AppColors.border),
          for (final metric in report.metrics)
            _reportRow(metric, last: metric == report.metrics.last),
        ],
      ),
    );
  }

  Widget _reportRow(MonthlyMetric metric, {bool last = false}) {
    final change = metric.change;
    final good = change != null && ((change > 0) == metric.higherIsBetter);

    // Weight is read by which way the number moved, not by which month moved
    // more: a falling number is a down arrow, and it is green only when falling
    // is what the target asks for.
    IconData? weightIcon;
    Color? weightColor;
    if (metric.kind == MonthlyMetricKind.weightChange) {
      final value = metric.current;
      if (value != null) {
        weightIcon = value < 0
            ? Icons.arrow_downward_rounded
            : value > 0
            ? Icons.arrow_upward_rounded
            : Icons.remove_rounded;
        final target = _weightTarget;
        final current = _weightCurrent;
        weightColor = (target != null && current != null)
            ? weightMovedTowardTarget(
                    changeKg: value,
                    currentKg: current,
                    targetKg: target,
                  )
                  ? _success
                  : _warn
            : AppColors.mutedText;
      }
    }

    return Padding(
      padding: EdgeInsets.only(top: 8, bottom: last ? 10 : 8),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 4,
            child: Text(
              _metricLabel(metric.kind),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              _metricValue(metric.kind, metric.current),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              _metricValue(metric.kind, metric.previous),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.mutedText, fontSize: 13),
            ),
          ),
          SizedBox(
            width: 18,
            child: Icon(
              weightIcon ??
                  (change == null
                      ? Icons.remove_rounded
                      : change > 0
                      ? Icons.arrow_upward_rounded
                      : change < 0
                      ? Icons.arrow_downward_rounded
                      : Icons.remove_rounded),
              size: 14,
              color:
                  weightColor ??
                  (change == null || change == 0
                      ? AppColors.mutedText
                      : good
                      ? _success
                      : _warn),
            ),
          ),
        ],
      ),
    );
  }

  String _metricLabel(MonthlyMetricKind kind) => switch (kind) {
    MonthlyMetricKind.weightChange => _text('Weight change', 'تغير الوزن'),
    MonthlyMetricKind.workouts => _text('Workouts', 'التمارين'),
    MonthlyMetricKind.nutritionDays => _text('Nutrition days', 'أيام التغذية'),
    MonthlyMetricKind.waterDaysAtGoal => _text(
      'Water goal days',
      'أيام هدف المياه',
    ),
    MonthlyMetricKind.sleepAverage => _text('Sleep average', 'متوسط النوم'),
  };

  String _metricValue(MonthlyMetricKind kind, double? value) {
    if (value == null) return '—';
    switch (kind) {
      case MonthlyMetricKind.weightChange:
        final signed = weightFormatSignedKg(value);
        return weightBidiNumber('$signed ${_text('kg', 'كجم')}');
      case MonthlyMetricKind.workouts:
        return weightBidiNumber(
          '${value.round()} ${progressSessionsLabel(value.round(), isArabic: _isArabic)}',
        );
      case MonthlyMetricKind.nutritionDays:
      case MonthlyMetricKind.waterDaysAtGoal:
        return weightBidiNumber(
          '${value.round()} ${progressDaysLabel(value.round(), isArabic: _isArabic)}',
        );
      case MonthlyMetricKind.sleepAverage:
        return weightBidiNumber(progressClockDuration(value.round()));
    }
  }

  Widget _buildInsightsCard() {
    final report = _report;
    if (report == null || report.insights.isEmpty) {
      return _noteCard(
        icon: Icons.lightbulb_outline_rounded,
        text: _text(
          'Two months of records are needed before a comparison can be '
              'written, so no insight is shown yet.',
          'تحتاج شهرين فيهما سجلات قبل كتابة أي مقارنة، فلا توجد جملة هنا بعد.',
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: progressCardDecoration(),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < report.insights.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            _insightRow(report.insights[i]),
          ],
        ],
      ),
    );
  }

  Widget _insightRow(InsightFact fact) {
    final (IconData icon, Color color, String text) = _insightContent(fact);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: AppColors.text, fontSize: 13, height: 1.5),
          ),
        ),
      ],
    );
  }

  String _minutesLabel(int value) {
    if (!_isArabic) return value == 1 ? 'minute' : 'minutes';
    if (value == 1) return 'دقيقة';
    if (value == 2) return 'دقيقتين';
    if (value >= 3 && value <= 10) return 'دقائق';
    return 'دقيقة';
  }

  (IconData, Color, String) _insightContent(InsightFact fact) {
    final value = fact.value.round();
    switch (fact.kind) {
      case InsightKind.workoutsUp:
        return (
          Icons.trending_up_rounded,
          _success,
          _text(
            'You finished $value more workouts than last month.',
            'أكملت $value ${progressSessionsLabel(value, isArabic: true)} أكثر من الشهر الماضي.',
          ),
        );
      case InsightKind.workoutsDown:
        return (
          Icons.trending_down_rounded,
          _warn,
          _text(
            'You finished $value fewer workouts than last month.',
            'أكملت $value ${progressSessionsLabel(value, isArabic: true)} أقل من الشهر الماضي.',
          ),
        );
      case InsightKind.nutritionUp:
        return (
          Icons.restaurant_rounded,
          _success,
          _text(
            'You logged meals on $value more days than last month.',
            'سجلت وجبات في $value ${progressDaysLabel(value, isArabic: true)} أكثر من الشهر الماضي.',
          ),
        );
      case InsightKind.nutritionDown:
        return (
          Icons.restaurant_rounded,
          _warn,
          _text(
            'You logged meals on $value fewer days than last month.',
            'سجلت وجبات في $value ${progressDaysLabel(value, isArabic: true)} أقل من الشهر الماضي.',
          ),
        );
      case InsightKind.waterUp:
        return (
          Icons.water_drop_rounded,
          _waterColor,
          _text(
            'You reached your water goal on $value more days.',
            'وصلت إلى هدف المياه في $value ${progressDaysLabel(value, isArabic: true)} أكثر.',
          ),
        );
      case InsightKind.waterDown:
        return (
          Icons.water_drop_rounded,
          _warn,
          _text(
            'You reached your water goal on $value fewer days.',
            'وصلت إلى هدف المياه في $value ${progressDaysLabel(value, isArabic: true)} أقل.',
          ),
        );
      case InsightKind.sleepUp:
        return (
          Icons.bedtime_rounded,
          _sleepColor,
          _text(
            'Your average night is $value minutes longer than last month.',
            'متوسط نومك زاد $value ${_minutesLabel(value)} عن الشهر الماضي.',
          ),
        );
      case InsightKind.sleepDown:
        return (
          Icons.bedtime_rounded,
          _warn,
          _text(
            'Your average night is $value minutes shorter than last month.',
            'انخفض متوسط نومك $value ${_minutesLabel(value)} عن الشهر الماضي.',
          ),
        );
      case InsightKind.weightTowardGoal:
        final kg = fact.value.toStringAsFixed(1);
        return (
          Icons.flag_rounded,
          AppColors.primary,
          _text(
            'Your weight moved $kg kg toward your target this month.',
            'تحرك وزنك $kg كجم نحو هدفك هذا الشهر.',
          ),
        );
    }
  }

  Widget _noteCard({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: progressCardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.mutedText),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The weekly workout target the user picks.
class _WeeklyTargetSheet extends StatefulWidget {
  const _WeeklyTargetSheet({required this.initial, required this.isArabic});

  final int initial;
  final bool isArabic;

  @override
  State<_WeeklyTargetSheet> createState() => _WeeklyTargetSheetState();
}

class _WeeklyTargetSheetState extends State<_WeeklyTargetSheet> {
  late int _value = widget.initial;

  String _text(String en, String ar) => widget.isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 20),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _text('Weekly workout target', 'هدف التمارين الأسبوعي'),
              style: TextStyle(
                color: AppColors.text,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _text(
                'How many sessions you want to finish each week.',
                'كم جلسة تريد إكمالها كل أسبوع.',
              ),
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                _stepButton(Icons.remove_rounded, () {
                  if (_value > WorkoutGoalRepository.minWeeklyTarget) {
                    setState(() => _value -= 1);
                  }
                }),
                Expanded(
                  child: Column(
                    children: <Widget>[
                      Text(
                        '$_value',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        progressSessionsLabel(
                          _value,
                          isArabic: widget.isArabic,
                        ),
                        style: TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                _stepButton(Icons.add_rounded, () {
                  if (_value < WorkoutGoalRepository.maxWeeklyTarget) {
                    setState(() => _value += 1);
                  }
                }),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_value),
                child: Text(_text('Save target', 'احفظ الهدف')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Material(
        color: _softFill,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Icon(icon, size: 22, color: AppColors.text),
        ),
      ),
    );
  }
}
