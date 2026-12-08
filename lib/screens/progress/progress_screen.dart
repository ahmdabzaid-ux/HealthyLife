import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../models/weight_entry.dart';
import '../../models/weight_goal.dart';
import '../../services/local_nutrition_repository.dart';
import '../../services/local_sleep_repository.dart';
import '../../services/local_water_repository.dart';
import '../../services/local_weight_repository.dart';
import '../../services/cardio_workout_history_repository.dart';
import '../../services/nutrition_repository.dart';
import '../../services/sleep_repository.dart';
import '../../services/water_repository.dart';
import '../../services/weight_repository.dart';
import '../../services/workout_history_repository.dart';
import 'analytics_screen.dart';
import 'goals_reports_screen.dart';
import 'progress_format.dart';
import 'progress_widgets.dart';
import 'weight_tracking_screen.dart';
import '../../app/app_palette.dart';

Color get _pageColor => appPalette.background;
Color get _successBackground => appPalette.tint(appPalette.green);

enum _Period { week, month, threeMonths, custom }

/// Progress tab.
///
/// The overview reads the same local storage the Nutrition, Workouts, Water and
/// Sleep tabs write to, plus the weight measurements saved here. A metric with
/// no records shows a dash instead of a zero, and no number is estimated.
class ProgressScreen extends StatefulWidget {
  ProgressScreen({
    super.key,
    this.onBack,
    this.onOpenTab,
    this.onOpenWater,
    WaterRepository? waterRepository,
    NutritionRepository? nutritionRepository,
    SleepRepository? sleepRepository,
    WorkoutHistoryRepository? workoutRepository,
    WeightRepository? weightRepository,
  }) : waterRepository = waterRepository ?? LocalWaterRepository(),
       nutritionRepository = nutritionRepository ?? LocalNutritionRepository(),
       sleepRepository = sleepRepository ?? LocalSleepRepository(),
       workoutRepository = workoutRepository ?? CardioMergedWorkoutHistoryRepository(),
       weightRepository = weightRepository ?? LocalWeightRepository();

  final VoidCallback? onBack;

  /// Opens another bottom-navigation tab (1 nutrition, 2 workouts, 3 sleep).
  final ValueChanged<int>? onOpenTab;

  /// Opens the Water page, which has no bottom-navigation entry of its own.
  final VoidCallback? onOpenWater;

  final WaterRepository waterRepository;
  final NutritionRepository nutritionRepository;
  final SleepRepository sleepRepository;
  final WorkoutHistoryRepository workoutRepository;
  final WeightRepository weightRepository;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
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

  int _workouts = 0;
  int? _workoutsDelta;

  int _nutritionDays = 0;
  int? _nutritionDelta;

  int _waterDays = 0;
  int? _waterDelta;

  int _sleepNights = 0;
  int _sleepMinutes = 0;
  int? _sleepDeltaMinutes;

  List<WeightEntry> _weights = <WeightEntry>[];
  double? _targetKg;
  double? _weightCurrent;
  double? _weightChange;
  DateTime? _weightChangeFrom;
  List<WeightEntry> _weightPoints = <WeightEntry>[];

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTimeRange get _range {
    final today = weightDateOnly(DateTime.now());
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
    final previousEnd = range.start;

    try {
      final workouts = await widget.workoutRepository.getSessions();
      final nutrition = await widget.nutritionRepository.getEntriesBetween(
        range.start,
        range.end,
      );
      final previousNutrition = await widget.nutritionRepository
          .getEntriesBetween(previousStart, previousEnd);
      final water = await widget.waterRepository.getEntries();
      final sleep = await widget.sleepRepository.getRecords();
      final weights = await widget.weightRepository.getEntries();
      final target = await widget.weightRepository.getTargetWeightKg();

      if (!mounted) return;

      bool inRange(DateTime value, DateTime start, DateTime end) =>
          !value.isBefore(start) && value.isBefore(end);

      int workoutCount(DateTime start, DateTime end) => workouts
          .where((session) => inRange(session.startedAt, start, end))
          .length;

      Set<DateTime> loggedDays(
        Iterable<DateTime> values,
        DateTime start,
        DateTime end,
      ) {
        final days = <DateTime>{};
        for (final value in values) {
          if (!inRange(value, start, end)) continue;
          days.add(weightDateOnly(value));
        }
        return days;
      }

      final nutritionDays = loggedDays(
        nutrition.map((entry) => entry.date),
        range.start,
        range.end,
      ).length;
      final previousNutritionDays = loggedDays(
        previousNutrition.map((entry) => entry.date),
        previousStart,
        previousEnd,
      ).length;

      final waterDays = loggedDays(
        water.map((entry) => entry.dateTime),
        range.start,
        range.end,
      ).length;
      final previousWaterDays = loggedDays(
        water.map((entry) => entry.dateTime),
        previousStart,
        previousEnd,
      ).length;

      final nights = sleep
          .where((record) => inRange(record.wakeUpAt, range.start, range.end))
          .toList();
      final previousNights = sleep
          .where(
            (record) => inRange(record.wakeUpAt, previousStart, previousEnd),
          )
          .toList();
      final nightMinutes = nights.fold<int>(
        0,
        (sum, record) => sum + record.durationMinutes,
      );
      final previousNightMinutes = previousNights.fold<int>(
        0,
        (sum, record) => sum + record.durationMinutes,
      );

      // Current weight is the newest measurement on or before the period end.
      WeightEntry? current;
      for (final entry in weights) {
        if (entry.recordedAt.isBefore(range.end)) {
          current = entry;
          break;
        }
      }
      final periodWeights = weights
          .where((entry) => inRange(entry.recordedAt, range.start, range.end))
          .toList();
      double? change;
      DateTime? changeFrom;
      if (current != null && periodWeights.length >= 2) {
        final oldest = periodWeights.last;
        change = current.weightKg - oldest.weightKg;
        changeFrom = oldest.recordedAt;
      } else if (current != null && periodWeights.length == 1) {
        for (final entry in weights) {
          if (entry.recordedAt.isBefore(range.start)) {
            change = current.weightKg - entry.weightKg;
            changeFrom = entry.recordedAt;
            break;
          }
        }
      }

      // A delta needs something to compare with. Two empty periods have no
      // change to report, so the card stays on "no data yet".
      int? deltaOf(int current, int previous) =>
          current == 0 && previous == 0 ? null : current - previous;

      final previousWorkouts = workoutCount(previousStart, previousEnd);

      setState(() {
        _workouts = workoutCount(range.start, range.end);
        _workoutsDelta = deltaOf(_workouts, previousWorkouts);
        _nutritionDays = nutritionDays;
        _nutritionDelta = deltaOf(nutritionDays, previousNutritionDays);
        _waterDays = waterDays;
        _waterDelta = deltaOf(waterDays, previousWaterDays);
        _sleepNights = nights.length;
        _sleepMinutes = nights.isEmpty
            ? 0
            : (nightMinutes / nights.length).round();
        _sleepDeltaMinutes = nights.isEmpty || previousNights.isEmpty
            ? null
            : _sleepMinutes -
                  (previousNightMinutes / previousNights.length).round();
        _weights = weights;
        _targetKg = target;
        _weightCurrent = current?.weightKg;
        _weightChange = change;
        _weightChangeFrom = changeFrom;
        _weightPoints = periodWeights.reversed.toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _text(
          'Could not load your progress.',
          'تعذر تحميل بيانات التقدم.',
        );
      });
    }
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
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

  Future<void> _addWeight() async {
    final saved = await showWeightEntrySheet(
      context,
      repository: widget.weightRepository,
    );
    if (saved == true) await _load();
  }

  Future<void> _setTarget() async {
    final saved = await showWeightTargetSheet(
      context,
      repository: widget.weightRepository,
      currentTargetKg: _targetKg,
    );
    if (saved == true) await _load();
  }

  Future<void> _openWeightTracking() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WeightTrackingScreen(
          repository: widget.weightRepository,
          onChanged: _load,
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
      appBar: AppBar(
        backgroundColor: _pageColor,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: false,
        leading: widget.onBack == null
            ? null
            : IconButton(
                tooltip: _text('Back to Home', 'العودة للرئيسية'),
                onPressed: widget.onBack,
                icon: const BackButtonIcon(),
              ),
        title: Text(
          _text('Progress', 'التقدم'),
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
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

  /// True before the user has recorded anything at all. The whole page then
  /// becomes the "start here" state instead of a wall of empty cards.
  bool get _hasNothing =>
      _weights.isEmpty &&
      _workouts == 0 &&
      _nutritionDays == 0 &&
      _waterDays == 0 &&
      _sleepNights == 0;

  Widget _buildBody() {
    if (_hasNothing) return _buildEmptyProgress();
    final range = _range;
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
          _rangeLabel(range),
          style: TextStyle(color: AppColors.mutedText, fontSize: 13),
        ),
        const SizedBox(height: 14),
        _buildWeightSection(),
        const SizedBox(height: 16),
        ProgressSectionTitle(title: _text('Quick indicators', 'مؤشرات سريعة')),
        const SizedBox(height: 8),
        _buildIndicators(),
        const SizedBox(height: 6),
        Text(
          _text(
            'The change is compared with the period right before this one.',
            'التغيير مقارنة بالفترة السابقة مباشرة.',
          ),
          style: TextStyle(color: AppColors.mutedText, fontSize: 13),
        ),
        const SizedBox(height: 14),
        _buildWeightLink(),
        const SizedBox(height: 10),
        ProgressLinkTile(
          icon: Icons.insights_rounded,
          label: _text('Open analytics', 'افتح التحليلات'),
          isArabic: _isArabic,
          onTap: _openAnalytics,
        ),
        const SizedBox(height: 10),
        ProgressLinkTile(
          icon: Icons.flag_rounded,
          label: _text('Goals & reports', 'الأهداف والتقارير'),
          isArabic: _isArabic,
          onTap: _openGoalsReports,
        ),
        const SizedBox(height: 14),
        Text(
          _text(
            'Only the days you logged something count toward the averages. '
                'Nothing here is estimated.',
            'تُحسَب المتوسطات من الأيام التي سُجّلت فيها فقط. لا يوجد أي رقم تقديري هنا.',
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

  String _rangeLabel(DateTimeRange range) {
    final lastDay = range.end.subtract(const Duration(days: 1));
    final start = weightFormatShortDate(range.start, isArabic: _isArabic);
    final end = weightFormatDate(lastDay, isArabic: _isArabic);
    return _isArabic ? '$start - $end' : '$start - $end';
  }

  Widget _buildWeightSection() {
    if (_weights.isEmpty) return _buildStartWeightCard();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildGoalCard(),
        const SizedBox(height: 10),
        // Both cards take the height of the taller one so the pair reads as
        // one row in Arabic and English alike.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: _buildCurrentWeightCard()),
              const SizedBox(width: 10),
              Expanded(child: _buildWeightChangeCard()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStartWeightCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ProgressIconBadge(
                icon: Icons.monitor_weight_outlined,
                color: AppColors.primary,
                background: appPalette.tintBlue,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _text('Start tracking your weight', 'ابدأ تتبع وزنك'),
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _text(
              'Save your first measurement to see your trend and your goal '
                  'progress here.',
              'سجّل أول قياس لترى اتجاهك وتقدمك نحو الهدف هنا.',
            ),
            style: TextStyle(
              color: AppColors.mutedText,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: FilledButton(
              onPressed: _addWeight,
              child: Text(_text('Add your first weight', 'أضف وزنك الأول')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard() {
    final target = _targetKg;
    final current = _weightCurrent;
    if (target == null || current == null) {
      return Container(
        padding: const EdgeInsets.all(15),
        decoration: progressCardDecoration(),
        child: Row(
          children: <Widget>[
            ProgressIconBadge(
              icon: Icons.flag_outlined,
              color: AppColors.primary,
              background: appPalette.tintBlue,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _text(
                  'Set a target weight to track how close you are.',
                  'حدد هدف الوزن لمتابعة قربك منه.',
                ),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 44,
              child: OutlinedButton(
                onPressed: _setTarget,
                child: Text(_text('Set target', 'حدد الهدف')),
              ),
            ),
          ],
        ),
      );
    }

    final goal = WeightGoalProgress(
      startKg: _weights.last.weightKg,
      currentKg: current,
      targetKg: target,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.flag_rounded, size: 17, color: appPalette.onPrimary),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  _text('Your weight goal', 'هدفك: الوزن'),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: appPalette.onPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${goal.percent}%',
                style: TextStyle(
                  color: appPalette.onPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              _text('of the way to the goal', 'من الطريق للهدف'),
              style: TextStyle(color: appPalette.tintBlue, fontSize: 13),
            ),
          ),
          const SizedBox(height: 10),
          ProgressTrack(
            ratio: goal.ratio,
            color: appPalette.onPrimary,
            background: const Color(0x332A62FF),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Flexible(
                child: Text(
                  '${_text('Target', 'الهدف')} ${weightFormatKg(target)} '
                  '${_text('kg', 'كجم')}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: appPalette.tintBlue,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  goal.reachedTarget
                      ? _text('Target reached', 'وصلت للهدف')
                      : _text(
                          '${weightFormatKg(goal.remainingKg)} kg to go',
                          'ناقصك ${weightFormatKg(goal.remainingKg)} كجم',
                        ),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: appPalette.onPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentWeightCard() {
    final current = _weightCurrent;
    final latestDate = _weights.isEmpty ? null : _weights.first.recordedAt;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ProgressIconBadge(
                icon: Icons.monitor_weight_outlined,
                color: AppColors.primary,
                background: appPalette.tintBlue,
                size: 30,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _text('Current weight', 'الوزن الحالي'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                current == null ? '—' : weightFormatKg(current),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                _text('kg', 'كجم'),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          if (latestDate != null) ...<Widget>[
            const Spacer(),
            Text(
              weightFormatShortDate(latestDate, isArabic: _isArabic),
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 13,
              ),
            ),
          ],
          if (_weightPoints.length >= 2) ...<Widget>[
            const SizedBox(height: 6),
            SizedBox(
              height: 30,
              width: double.infinity,
              child: CustomPaint(
                painter: _SparkPainter(
                  values: _weightPoints
                      .map((entry) => entry.weightKg)
                      .toList(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWeightChangeCard() {
    final change = _weightChange;
    final from = _weightChangeFrom;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ProgressIconBadge(
                icon: Icons.show_chart_rounded,
                color: appPalette.green,
                background: _successBackground,
                size: 30,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _text('Weight change', 'تغير الوزن'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                change == null
                    ? '—'
                    : weightBidiNumber(weightFormatSignedKg(change)),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                _text('kg', 'كجم'),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            change == null || from == null
                ? _text(
                    'Needs two measurements',
                    'يحتاج قياسين على الأقل',
                  )
                : '${_text('since', 'من')} '
                      '${weightFormatShortDate(from, isArabic: _isArabic)}',
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildIndicators() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: _buildIndicator(
            icon: Icons.fitness_center_rounded,
            color: appPalette.accent,
            background: appPalette.tintBlue,
            label: _text('Workouts', 'تمارين'),
            value: _workouts == 0
                ? '—'
                : '$_workouts ${progressSessionsLabel(_workouts, isArabic: _isArabic)}',
            delta: _deltaText(
              _workoutsDelta,
              progressSessionsLabel(math.max(1, _workoutsDelta?.abs() ?? 1),
                  isArabic: _isArabic),
            ),
            hasValue: _workouts > 0,
            onTap: widget.onOpenTab == null
                ? null
                : () => widget.onOpenTab!(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildIndicator(
            icon: Icons.restaurant_rounded,
            color: appPalette.orange,
            background: appPalette.tint(appPalette.orange),
            label: _text('Nutrition', 'تغذية'),
            value: _nutritionDays == 0
                ? '—'
                : '$_nutritionDays ${progressDaysLabel(_nutritionDays, isArabic: _isArabic)}',
            delta: _deltaText(
              _nutritionDelta,
              progressDaysLabel(
                math.max(1, _nutritionDelta?.abs() ?? 1),
                isArabic: _isArabic,
              ),
            ),
            hasValue: _nutritionDays > 0,
            onTap: widget.onOpenTab == null
                ? null
                : () => widget.onOpenTab!(1),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildIndicator(
            icon: Icons.water_drop_rounded,
            color: appPalette.waterBlue,
            background: appPalette.tint(appPalette.waterBlue),
            label: _text('Water', 'مياه'),
            value: _waterDays == 0
                ? '—'
                : '$_waterDays ${progressDaysLabel(_waterDays, isArabic: _isArabic)}',
            delta: _deltaText(
              _waterDelta,
              progressDaysLabel(
                math.max(1, _waterDelta?.abs() ?? 1),
                isArabic: _isArabic,
              ),
            ),
            hasValue: _waterDays > 0,
            onTap: widget.onOpenWater,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildIndicator(
            icon: Icons.bedtime_rounded,
            color: appPalette.purple,
            background: appPalette.tintPurple,
            label: _text('Sleep', 'نوم'),
            value: _sleepNights == 0
                ? '—'
                : '${progressClockDuration(_sleepMinutes)} '
                      '${_text('h', 'ساعة')}',
            delta: _deltaText(
              _sleepDeltaMinutes,
              _text('min', 'دقيقة'),
            ),
            hasValue: _sleepNights > 0,
            onTap: widget.onOpenTab == null
                ? null
                : () => widget.onOpenTab!(3),
          ),
        ),
      ],
    );
  }

  /// "+3 sessions" / "−2 days". Null means there is nothing to compare with,
  /// so the card says so instead of showing a zero change.
  String? _deltaText(int? delta, String unit) {
    if (delta == null) return null;
    if (delta == 0) return _text('no change', 'بدون تغيير');
    final sign = delta > 0 ? '+' : '−';
    final value = weightBidiNumber('$sign${delta.abs()}');
    return '$value $unit';
  }

  Widget _buildIndicator({
    required IconData icon,
    required Color color,
    required Color background,
    required String label,
    required String value,
    required String? delta,
    required bool hasValue,
    required VoidCallback? onTap,
  }) {
    final positive = delta != null && delta.startsWith('+');
    final negative = delta != null && delta.startsWith('−');
    final deltaColor = positive
        ? appPalette.green
        : negative
        ? AppColors.error
        : AppColors.mutedText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: progressCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ProgressIconBadge(
                icon: icon,
                color: color,
                background: background,
                size: 28,
              ),
              const SizedBox(height: 7),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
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
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  delta ??
                      (hasValue
                          ? _text('no comparison', 'لا توجد مقارنة')
                          : _text('no data yet', 'لا توجد بيانات')),
                  style: TextStyle(
                    color: delta == null ? AppColors.mutedText : deltaColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The analytics page returns where a link wants to go instead of switching
  /// tabs itself, so the tab change happens here where the tabs live.
  Future<void> _openAnalytics() async {
    final destination = await Navigator.of(context).push<ProgressDestination>(
      MaterialPageRoute<ProgressDestination>(
        builder: (_) => AnalyticsScreen(
          onOpenTab: widget.onOpenTab,
          onOpenWater: widget.onOpenWater,
        ),
      ),
    );
    if (destination != null) {
      if (destination.openWater) {
        widget.onOpenWater?.call();
      } else if (destination.openWeight) {
        await _openWeightTracking();
      } else if (destination.tabIndex != null) {
        widget.onOpenTab?.call(destination.tabIndex!);
      }
    }
    if (mounted) await _load();
  }

  Future<void> _openGoalsReports() async {
    final destination = await Navigator.of(context).push<ProgressDestination>(
      MaterialPageRoute<ProgressDestination>(
        builder: (_) => GoalsReportsScreen(
          onOpenTab: widget.onOpenTab,
          onOpenWater: widget.onOpenWater,
        ),
      ),
    );
    if (destination != null) {
      if (destination.openWater) {
        widget.onOpenWater?.call();
      } else if (destination.openWeight) {
        await _openWeightTracking();
      } else if (destination.tabIndex != null) {
        widget.onOpenTab?.call(destination.tabIndex!);
      }
    }
    if (mounted) await _load();
  }

  Widget _buildEmptyProgress() {
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 26),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: appPalette.tintBlue,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: appPalette.tintBlue),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: appPalette.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.flag_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _text('Start with a goal', 'ابدأ بتحديد هدفك'),
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _text(
                  'Pick a weight goal (lose, gain or maintain) and log your '
                      'first measurement. The rest builds itself from '
                      'nutrition, workouts, water and sleep.',
                  'حدد هدف الوزن (خسارة، زيادة، أو تثبيت) وسجّل أول قياس. '
                      'تُجمع بقية الأرقام تلقائياً من التغذية والتمارين '
                      'والمياه والنوم.',
                ),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 46,
                child: FilledButton(
                  onPressed: _setTarget,
                  child: Text(_text('Set goal', 'تحديد الهدف')),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _emptyMiniCard(
          icon: Icons.monitor_weight_outlined,
          color: AppColors.primary,
          background: appPalette.tintBlue,
          title: _text('Weight', 'الوزن'),
          message: _text('Start tracking your weight', 'ابدأ بتسجيل وزنك'),
          action: _text('Add weight', 'إضافة وزن'),
          onTap: _addWeight,
        ),
        if (widget.onOpenTab != null) ...<Widget>[
          const SizedBox(height: 10),
          _emptyMiniCard(
            icon: Icons.fitness_center_rounded,
            color: appPalette.accent,
            background: appPalette.tintBlue,
            title: _text('Workouts', 'التمارين'),
            message: _text(
              'Complete your first workout to see your progress',
              'أكمل أول تمرين لترى تقدمك',
            ),
            action: _text('Open workouts', 'افتح التمارين'),
            onTap: () => widget.onOpenTab!(2),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: progressCardDecoration(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 15,
                color: AppColors.mutedText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _text(
                    'Nutrition, water and sleep appear here once you log them.',
                    'ستظهر التغذية والمياه والنوم هنا عند تسجيل أول بيانات فيها.',
                  ),
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _emptyMiniCard({
    required IconData icon,
    required Color color,
    required Color background,
    required String title,
    required String message,
    required String action,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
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
                    size: 28,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                message,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: <Widget>[
                  Text(
                    action,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(
                    _isArabic
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 14,
                    color: color,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeightLink() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _openWeightTracking,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: progressCardDecoration(),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.monitor_weight_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _text('Open weight tracking', 'افتح تتبع الوزن'),
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                _isArabic
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A bare sparkline for the current-weight card: no axes, no labels.
class _SparkPainter extends CustomPainter {
  _SparkPainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    var min = values.reduce(math.min);
    var max = values.reduce(math.max);
    if ((max - min).abs() < 0.2) {
      min -= 0.1;
      max += 0.1;
    }
    final path = Path();
    for (int i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y =
          size.height - (values[i] - min) / (max - min) * (size.height - 4) - 2;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter oldDelegate) => oldDelegate.values != values;
}
