import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../services/local_nutrition_repository.dart';
import '../../services/local_sleep_repository.dart';
import '../../services/local_water_repository.dart';
import '../../services/local_workout_history_repository.dart';
import '../../services/nutrition_repository.dart';
import '../../services/sleep_repository.dart';
import '../../services/water_repository.dart';
import '../../services/workout_history_repository.dart';

/// Progress tab: real totals for the last seven days, read from the same local
/// storage the other tabs write to. Nothing here is invented: a week with no
/// records shows an empty state instead of a number.
class ProgressScreen extends StatefulWidget {
  ProgressScreen({
    super.key,
    this.onBack,
    WaterRepository? waterRepository,
    NutritionRepository? nutritionRepository,
    SleepRepository? sleepRepository,
    WorkoutHistoryRepository? workoutRepository,
  }) : waterRepository = waterRepository ?? LocalWaterRepository(),
       nutritionRepository = nutritionRepository ?? LocalNutritionRepository(),
       sleepRepository = sleepRepository ?? LocalSleepRepository(),
       workoutRepository = workoutRepository ?? LocalWorkoutHistoryRepository();

  final VoidCallback? onBack;
  final WaterRepository waterRepository;
  final NutritionRepository nutritionRepository;
  final SleepRepository sleepRepository;
  final WorkoutHistoryRepository workoutRepository;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  static const int _dayCount = 7;

  bool _loading = true;
  String? _error;

  DateTime _weekStart = DateTime.now();
  DateTime _weekEnd = DateTime.now();

  int _workoutSessions = 0;
  int _workoutMinutes = 0;
  int _workoutExercises = 0;

  int _nutritionDays = 0;
  double _nutritionAverageKcal = 0;

  int _waterDays = 0;
  int _waterAverageMl = 0;
  int _waterDaysOnGoal = 0;
  int? _waterGoalMl;

  int _sleepNights = 0;
  int _sleepAverageMinutes = 0;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  bool get _hasAnyData =>
      _workoutSessions > 0 ||
      _nutritionDays > 0 ||
      _waterDays > 0 ||
      _sleepNights > 0;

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

    final today = _dateOnly(DateTime.now());
    final start = DateTime(
      today.year,
      today.month,
      today.day - (_dayCount - 1),
    );
    final end = DateTime(today.year, today.month, today.day + 1);

    try {
      final water = await widget.waterRepository.getEntries();
      final waterGoal = await widget.waterRepository.getDailyGoalMl();
      final nutrition = await widget.nutritionRepository.getEntriesBetween(
        start,
        end,
      );
      final sleep = await widget.sleepRepository.getRecords();
      final workouts = await widget.workoutRepository.getSessions();

      if (!mounted) return;

      // One bucket per day so a day without records stays empty instead of
      // pulling the average down with a zero.
      final nutritionByDay = List<double?>.filled(_dayCount, null);
      for (final entry in nutrition) {
        final index = _dayIndex(entry.date, start);
        if (index == null) continue;
        final calories = entry.nutrientsSnapshot.caloriesKcal;
        if (calories == null) continue;
        nutritionByDay[index] = (nutritionByDay[index] ?? 0) + calories;
      }

      final waterByDay = List<int?>.filled(_dayCount, null);
      for (final entry in water) {
        final index = _dayIndex(entry.dateTime, start);
        if (index == null) continue;
        waterByDay[index] = (waterByDay[index] ?? 0) + entry.amountMl;
      }

      final nutritionDays = nutritionByDay.whereType<double>().toList();
      final nutritionTotal = nutritionDays.fold<double>(
        0,
        (sum, value) => sum + value,
      );

      final waterDays = waterByDay.whereType<int>().toList();
      final waterTotal = waterDays.fold<int>(0, (sum, value) => sum + value);
      final goal = waterGoal != null && waterGoal > 0 ? waterGoal : null;

      final nights = sleep
          .where((record) => _inRange(record.wakeUpAt, start, end))
          .toList();
      final nightMinutes = nights.fold<int>(
        0,
        (sum, record) => sum + record.durationMinutes,
      );

      final sessions = workouts
          .where((session) => _inRange(session.startedAt, start, end))
          .toList();
      final now = DateTime.now();
      var sessionMinutes = 0;
      var exercises = 0;
      for (final session in sessions) {
        final ended = session.finishedAt ?? now;
        final minutes = ended.difference(session.startedAt).inMinutes;
        sessionMinutes += minutes < 0 ? 0 : minutes;
        exercises += session.exercises.where((item) => item.isCompleted).length;
      }

      setState(() {
        _weekStart = start;
        _weekEnd = DateTime(today.year, today.month, today.day);
        _workoutSessions = sessions.length;
        _workoutMinutes = sessionMinutes;
        _workoutExercises = exercises;
        _nutritionDays = nutritionDays.length;
        _nutritionAverageKcal = nutritionDays.isEmpty
            ? 0
            : nutritionTotal / nutritionDays.length;
        _waterDays = waterDays.length;
        _waterAverageMl = waterDays.isEmpty
            ? 0
            : (waterTotal / waterDays.length).round();
        _waterGoalMl = goal;
        _waterDaysOnGoal = goal == null
            ? 0
            : waterByDay
                  .where((value) => value != null && value >= goal)
                  .length;
        _sleepNights = nights.length;
        _sleepAverageMinutes = nights.isEmpty
            ? 0
            : (nightMinutes / nights.length).round();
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

  int? _dayIndex(DateTime value, DateTime start) {
    final day = _dateOnly(value);
    final index = day.difference(start).inDays;
    if (index < 0 || index >= _dayCount) return null;
    return index;
  }

  bool _inRange(DateTime value, DateTime start, DateTime end) =>
      !value.isBefore(start) && value.isBefore(end);

  String _number(int value) => value.toString();

  String _liters(int amountMl) {
    final value = amountMl / 1000;
    final text = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    return _isArabic ? '$text لتر' : '$text L';
  }

  String _minutes(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (_isArabic) {
      if (hours == 0) return '$minutes دقيقة';
      if (minutes == 0) return '$hours ساعة';
      return '$hours ساعة و$minutes دقيقة';
    }
    if (hours == 0) return '$minutes min';
    if (minutes == 0) return '$hours h';
    return '$hours h $minutes min';
  }

  String _kcal(double value) {
    final rounded = value.round().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
    return _isArabic ? '$rounded سعرة' : '$rounded kcal';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F9FC),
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
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.mutedText),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _load,
                      child: Text(_text('Retry', 'حاول مرة أخرى')),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
                children: [
                  _buildRangeCard(),
                  const SizedBox(height: 12),
                  if (!_hasAnyData) _buildEmptyCard(),
                  if (!_hasAnyData) const SizedBox(height: 12),
                  _buildWorkoutCard(),
                  const SizedBox(height: 10),
                  _buildNutritionCard(),
                  const SizedBox(height: 10),
                  _buildWaterCard(),
                  const SizedBox(height: 10),
                  _buildSleepCard(),
                  const SizedBox(height: 14),
                  Text(
                    _text(
                      'Averages count only the days you logged something. Days '
                          'with no records are left out instead of counted as zero.',
                      'المتوسطات بتحسب الأيام اللي سجلت فيها بس. الأيام اللي مفيهاش '
                          'سجلات بتتجاهل بدل ما تتحسب صفر.',
                    ),
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildRangeCard() {
    final start = _weekStart;
    final end = _weekEnd;
    final range = _isArabic
        ? '${start.day}/${start.month} - ${end.day}/${end.month}'
        : '${start.day}/${start.month} - ${end.day}/${end.month}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEAF0FA)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FF),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.insights_rounded,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _text('Last 7 days', 'آخر 7 أيام'),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  range,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEAF0FA)),
      ),
      child: Text(
        _text(
          'No records in the last 7 days yet. Log water, food, sleep or a '
              'workout and the totals will appear here.',
          'مفيش سجلات في آخر 7 أيام. سجّل مياه أو أكل أو نوم أو تمرين والمجاميع '
              'هتظهر هنا.',
        ),
        style: const TextStyle(
          color: AppColors.mutedText,
          fontSize: 12.5,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _buildWorkoutCard() {
    return _ProgressCard(
      icon: Icons.fitness_center_rounded,
      iconColor: const Color(0xFF245BFF),
      iconBackground: const Color(0xFFE8F0FF),
      title: _text('Workouts', 'التمارين'),
      value: _workoutSessions == 0
          ? _text('No sessions', 'لا توجد جلسات')
          : _isArabic
          ? '${_number(_workoutSessions)} جلسة'
          : '${_number(_workoutSessions)} ${_workoutSessions == 1 ? 'session' : 'sessions'}',
      detail: _workoutSessions == 0
          ? _text('Nothing logged this week.', 'مفيش تسجيل هذا الأسبوع.')
          : _text(
              '${_minutes(_workoutMinutes)} total, $_workoutExercises ${_workoutExercises == 1 ? 'exercise' : 'exercises'} completed',
              '${_minutes(_workoutMinutes)} إجمالي، $_workoutExercises تمرين مكتمل',
            ),
    );
  }

  Widget _buildNutritionCard() {
    return _ProgressCard(
      icon: Icons.restaurant_rounded,
      iconColor: const Color(0xFFFF8B25),
      iconBackground: const Color(0xFFFFF0E4),
      title: _text('Nutrition', 'التغذية'),
      value: _nutritionDays == 0
          ? _text('No days logged', 'مفيش أيام مسجلة')
          : _kcal(_nutritionAverageKcal),
      detail: _nutritionDays == 0
          ? _text(
              'Add food to see your daily average.',
              'أضف طعام لعرض متوسطك اليومي.',
            )
          : _text(
              'Daily average over $_nutritionDays of $_dayCount days',
              'متوسط يومي على $_nutritionDays من $_dayCount أيام',
            ),
    );
  }

  Widget _buildWaterCard() {
    final goal = _waterGoalMl;
    return _ProgressCard(
      icon: Icons.water_drop_rounded,
      iconColor: const Color(0xFF1687FF),
      iconBackground: const Color(0xFFE7F3FF),
      title: _text('Water', 'المياه'),
      value: _waterDays == 0
          ? _text('No days logged', 'مفيش أيام مسجلة')
          : _liters(_waterAverageMl),
      detail: _waterDays == 0
          ? _text(
              'Log water to see your daily average.',
              'سجّل المياه لعرض متوسطك اليومي.',
            )
          : goal == null
          ? _text(
              'Daily average over $_waterDays of $_dayCount days. Set a daily goal to track days on target.',
              'متوسط يومي على $_waterDays من $_dayCount أيام. حدد هدف يومي لمتابعة أيام الوصول للهدف.',
            )
          : _text(
              'Daily average over $_waterDays days, $_waterDaysOnGoal of $_dayCount days reached the goal',
              'متوسط يومي على $_waterDays أيام، و$_waterDaysOnGoal من $_dayCount أيام وصلت للهدف',
            ),
    );
  }

  Widget _buildSleepCard() {
    return _ProgressCard(
      icon: Icons.bedtime_rounded,
      iconColor: const Color(0xFF8158F5),
      iconBackground: const Color(0xFFF0EAFE),
      title: _text('Sleep', 'النوم'),
      value: _sleepNights == 0
          ? _text('No nights logged', 'مفيش ليالي مسجلة')
          : _minutes(_sleepAverageMinutes),
      detail: _sleepNights == 0
          ? _text(
              'Log a night to see your average sleep.',
              'سجّل ليلة لعرض متوسط نومك.',
            )
          : _text(
              'Average over $_sleepNights ${_sleepNights == 1 ? 'night' : 'nights'}',
              'المتوسط على $_sleepNights ${_sleepNights == 1 ? 'ليلة' : 'ليالي'}',
            ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.value,
    required this.detail,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEAF0FA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
