import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_theme.dart';
import '../../models/weight_entry.dart';
import '../../models/weight_goal.dart';
import '../../services/weight_repository.dart';
import 'progress_widgets.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

part 'weight_entry_sheets.dart';
part 'weight_chart.dart';

Color get _pageColor => appPalette.background;
Color get _successBackground => appPalette.tint(appPalette.green);
Color get _dangerBackground => appPalette.tint(appPalette.red);

/// Opens the add/edit sheet. Returns true when a measurement was saved.
Future<bool?> showWeightEntrySheet(
  BuildContext context, {
  required WeightRepository repository,
  WeightEntry? entry,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) =>
        _WeightEntrySheet(repository: repository, entry: entry),
  );
}

/// Opens the target-weight sheet. Returns true when the goal changed.
Future<bool?> showWeightTargetSheet(
  BuildContext context, {
  required WeightRepository repository,
  double? currentTargetKg,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) => _WeightTargetSheet(
      repository: repository,
      currentTargetKg: currentTargetKg,
    ),
  );
}

/// Weight measurements, the trend chart, the goal and the history.
///
/// Every number on this screen comes from a saved measurement. With no
/// measurements the screen asks for the first one instead of drawing an empty
/// chart or a sample line.
class WeightTrackingScreen extends StatefulWidget {
  const WeightTrackingScreen({
    super.key,
    required this.repository,
    this.onChanged,
  });

  final WeightRepository repository;

  /// Called after a measurement or the goal changes, so a parent screen can
  /// reload its own summary.
  final VoidCallback? onChanged;

  @override
  State<WeightTrackingScreen> createState() => _WeightTrackingScreenState();
}

class _WeightTrackingScreenState extends State<WeightTrackingScreen> {
  static const List<int?> _rangeDays = <int?>[7, 30, 90, 180, 365, null];
  static const List<List<String>> _rangeLabels = <List<String>>[
    <String>['7 أيام', '7 days'],
    <String>['30 يوم', '30 days'],
    <String>['3 شهور', '3 months'],
    <String>['6 شهور', '6 months'],
    <String>['سنة', '1 year'],
    <String>['الكل', 'All'],
  ];

  bool _loading = true;
  String? _error;
  List<WeightEntry> _entries = <WeightEntry>[];
  double? _targetKg;
  int _rangeIndex = 2;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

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
    try {
      final entries = await widget.repository.getEntries();
      final target = await widget.repository.getTargetWeightKg();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _targetKg = target;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/progress/weight_tracking_screen.dart', error);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _text(
          'Could not load your weight records.',
          'تعذر تحميل سجلات الوزن.',
        );
      });
    }
  }

  Future<void> _addEntry() async {
    final saved = await showWeightEntrySheet(
      context,
      repository: widget.repository,
    );
    if (saved == true) {
      await _load();
      widget.onChanged?.call();
    }
  }

  Future<void> _editEntry(WeightEntry entry) async {
    final saved = await showWeightEntrySheet(
      context,
      repository: widget.repository,
      entry: entry,
    );
    if (saved == true) {
      await _load();
      widget.onChanged?.call();
    }
  }

  Future<void> _editTarget() async {
    final saved = await showWeightTargetSheet(
      context,
      repository: widget.repository,
      currentTargetKg: _targetKg,
    );
    if (saved == true) {
      await _load();
      widget.onChanged?.call();
    }
  }

  Future<void> _deleteEntry(WeightEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(_text('Delete this measurement?', 'حذف هذا القياس؟')),
        content: Text(
          '${weightFormatKg(entry.weightKg)} ${_text('kg', 'كجم')} · '
          '${weightFormatDate(entry.recordedAt, isArabic: _isArabic)}',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(_text('Cancel', 'إلغاء')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(_text('Delete', 'حذف')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.repository.deleteEntry(entry.id);
    await _load();
    widget.onChanged?.call();
  }

  /// One point per day: when a day holds several measurements the last one
  /// wins, so the line follows the day's reading instead of zig-zagging.
  List<WeightChartPoint> _chartPoints() {
    final days = _rangeDays[_rangeIndex];
    final cutoff = days == null
        ? null
        : weightDateOnly(DateTime.now()).subtract(Duration(days: days - 1));
    final byDay = <DateTime, WeightEntry>{};
    for (final entry in _entries) {
      if (cutoff != null && entry.recordedAt.isBefore(cutoff)) continue;
      byDay.putIfAbsent(weightDateOnly(entry.recordedAt), () => entry);
    }
    final points =
        byDay.entries
            .map(
              (item) =>
                  WeightChartPoint(date: item.key, kg: item.value.weightKg),
            )
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  /// A change is good news when it moves toward the target. Without a target
  /// there is nothing to judge it against, so the pill stays neutral.
  bool? _isTowardGoal(double change) {
    final target = _targetKg;
    if (target == null) return null;
    if (target < _entries.last.weightKg) return change <= 0;
    if (target > _entries.last.weightKg) return change >= 0;
    return change.abs() <= WeightGoalProgress.maintainBandKg;
  }

  WeightGoalProgress? get _goal {
    if (_entries.isEmpty || _targetKg == null) return null;
    final start = _entries.last.weightKg;
    final current = _entries.first.weightKg;
    return WeightGoalProgress(
      startKg: start,
      currentKg: current,
      targetKg: _targetKg!,
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Scaffold(
      backgroundColor: _pageColor,
      appBar: AppPageHeader(title: _text('Weight tracking', 'تتبع الوزن')),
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
    if (_entries.isEmpty) {
      return ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
        children: <Widget>[_buildStartCard()],
      );
    }

    final points = _chartPoints();
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
      children: <Widget>[
        _buildCurrentCard(),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: _addEntry,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(_text('Add weight', 'إضافة وزن')),
          ),
        ),
        const SizedBox(height: 14),
        _buildChartCard(points),
        const SizedBox(height: 12),
        _buildGoalCard(),
        const SizedBox(height: 12),
        _buildHistoryCard(),
        const SizedBox(height: 14),
        Text(
          _text(
            'Every number here comes from a measurement you saved. Days with '
                'no measurement are left out of the averages.',
            'كل رقم هنا من قياس سجّلته. الأيام التي لا تحتوي على قياس لا تدخل في '
                'المتوسطات.',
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

  Widget _buildStartCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ProgressIconBadge(
            icon: Icons.monitor_weight_outlined,
            color: AppColors.primary,
            background: appPalette.tintBlue,
            size: 44,
          ),
          const SizedBox(height: 14),
          Text(
            _text('Start tracking your weight', 'ابدأ تتبع وزنك'),
            style: TextStyle(
              color: AppColors.text,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _text(
              'Save your first measurement and this page shows your trend, '
                  'your goal progress and your history.',
              'سجّل أول قياس، وستُظهر لك هذه الصفحة اتجاهك وتقدمك نحو الهدف وسجلك.',
            ),
            style: TextStyle(
              color: AppColors.mutedText,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: _addEntry,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(_text('Add your first weight', 'أضف وزنك الأول')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentCard() {
    final latest = _entries.first;
    final start = _entries.last;
    final target = _targetKg;
    final change = latest.weightKg - start.weightKg;
    final hasChange = _entries.length > 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                weightFormatKg(latest.weightKg),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                _text('kg', 'كجم'),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${_text('Latest measurement', 'آخر قياس')} · '
            '${weightFormatDate(latest.recordedAt, isArabic: _isArabic)}',
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _buildStat(
                _text('Start', 'البداية'),
                weightFormatKg(start.weightKg),
              ),
              _buildStat(
                _text('Target', 'الهدف'),
                target == null ? '—' : weightFormatKg(target),
              ),
              _buildStat(
                _text('Difference', 'الفرق'),
                hasChange
                    ? weightBidiNumber(weightFormatSignedKg(change))
                    : '—',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 4),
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
        ],
      ),
    );
  }

  Widget _buildChartCard(List<WeightChartPoint> points) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                _text('Weight', 'الوزن'),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 8),
          ProgressChips(
            labels: _rangeLabels,
            index: _rangeIndex,
            isArabic: _isArabic,
            onChanged: (index) => setState(() => _rangeIndex = index),
          ),
          const SizedBox(height: 6),
          if (points.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 26),
              child: Center(
                child: Text(
                  _text(
                    'No measurements in this period. Try a longer range.',
                    'لا توجد قياسات في هذه الفترة. جرّب فترة أطول.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
              ),
            )
          else if (points.length == 1)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Column(
                children: <Widget>[
                  Text(
                    '${weightFormatKg(points.first.kg)} ${_text('kg', 'كجم')}',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _text(
                      'One measurement so far. A line needs at least two.',
                      'قياس واحد حتى الآن. يحتاج الخط إلى قياسين على الأقل.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                  ),
                ],
              ),
            )
          else
            WeightTrendChart(
              points: points,
              isArabic: _isArabic,
              targetKg: _targetKg,
            ),
        ],
      ),
    );
  }

  Widget _buildGoalCard() {
    final goal = _goal;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.flag_rounded, size: 17, color: AppColors.primary),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _text('Goal progress', 'التقدم للهدف'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (goal != null)
                ProgressPill(
                  text: goal.reachedTarget
                      ? _text('Target reached', 'وصلت للهدف')
                      : _text(
                          '${weightFormatKg(goal.remainingKg)} kg to go',
                          'ناقصك ${weightFormatKg(goal.remainingKg)} كجم',
                        ),
                  color: goal.reachedTarget
                      ? appPalette.green
                      : AppColors.primaryDark,
                  background: goal.reachedTarget
                      ? _successBackground
                      : appPalette.tintBlue,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (goal == null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _text(
                    'Set the weight you want to reach and the bar shows how '
                        'close you are.',
                    'حدد الوزن الذي تريد الوصول إليه، وسيُظهر لك الشريط مدى قربك منه.',
                  ),
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: _editTarget,
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: Text(_text('Set target weight', 'حدد هدف الوزن')),
                  ),
                ),
              ],
            )
          else ...<Widget>[
            ProgressTrack(
              ratio: goal.ratio,
              color: goal.reachedTarget ? appPalette.green : AppColors.primary,
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Text(
                  weightFormatKg(goal.startKg),
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
                const Spacer(),
                Text(
                  '${goal.percent}%',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  weightFormatKg(goal.targetKg),
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _goalExplanation(goal),
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _editTarget,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: Text(
                  _text('Change target', 'تغيير الهدف'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _goalExplanation(WeightGoalProgress goal) {
    switch (goal.direction) {
      case WeightGoalDirection.lose:
        return _text(
          'Progress counts down from your starting weight to the target. '
              'Weighing in below the target stops the bar at 100%.',
          'يُحسَب التقدم من وزن البداية حتى الهدف. إذا نزلت تحت الهدف، فالشريط '
              'يتوقف عند 100%.',
        );
      case WeightGoalDirection.gain:
        return _text(
          'Progress counts up from your starting weight to the target. '
              'Going above the target stops the bar at 100%.',
          'يُحسَب التقدم من وزن البداية صعوداً إلى الهدف. إذا تجاوزت الهدف، فالشريط '
              'يتوقف عند 100%.',
        );
      case WeightGoalDirection.maintain:
        return _text(
          'Your goal is to stay around ${weightFormatKg(goal.targetKg)} kg. '
              'The bar measures how close you are, not how much you lose.',
          'هدفك إنك تفضل حوالين ${weightFormatKg(goal.targetKg)} كجم. الشريط '
              'يقيس قربك من الهدف لا مقدار النزول.',
        );
    }
  }

  Widget _buildHistoryCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 6),
      decoration: progressCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                _text('Measurement history', 'سجل القياسات'),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                _entries.length.toString(),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (int i = 0; i < _entries.length; i++)
            _buildHistoryRow(
              _entries[i],
              i + 1 < _entries.length ? _entries[i + 1] : null,
            ),
        ],
      ),
    );
  }

  Widget _buildHistoryRow(WeightEntry entry, WeightEntry? previous) {
    final change = previous == null ? null : entry.weightKg - previous.weightKg;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _editEntry(entry),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 3,
              child: Text(
                weightFormatDate(entry.recordedAt, isArabic: _isArabic),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.mutedText, fontSize: 13),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 4,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      weightFormatKg(entry.weightKg),
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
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
                    if (change != null && change.abs() >= 0.05) ...<Widget>[
                      const SizedBox(width: 8),
                      ProgressPill(
                        text: weightBidiNumber(weightFormatSignedKg(change)),
                        color: switch (_isTowardGoal(change)) {
                          true => appPalette.green,
                          false => AppColors.error,
                          null => AppColors.primaryDark,
                        },
                        background: switch (_isTowardGoal(change)) {
                          true => _successBackground,
                          false => _dangerBackground,
                          null => appPalette.tintBlue,
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: _text('Edit', 'تعديل'),
              onPressed: () => _editEntry(entry),
              iconSize: 18,
              color: AppColors.mutedText,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: _text('Delete', 'حذف'),
              onPressed: () => _deleteEntry(entry),
              iconSize: 18,
              color: AppColors.mutedText,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
