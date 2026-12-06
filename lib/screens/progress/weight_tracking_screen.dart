import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_theme.dart';
import '../../models/weight_entry.dart';
import '../../models/weight_goal.dart';
import '../../services/weight_repository.dart';
import 'progress_widgets.dart';

const Color _pageColor = Color(0xFFF7F9FC);
const Color _successBackground = Color(0xFFE6F7F0);
const Color _dangerBackground = Color(0xFFFDECEC);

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
    } catch (_) {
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
        title: Text(_text('Delete this measurement?', 'تحذف القياس ده؟')),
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
        : weightDateOnly(
            DateTime.now(),
          ).subtract(Duration(days: days - 1));
    final byDay = <DateTime, WeightEntry>{};
    for (final entry in _entries) {
      if (cutoff != null && entry.recordedAt.isBefore(cutoff)) continue;
      byDay.putIfAbsent(weightDateOnly(entry.recordedAt), () => entry);
    }
    final points = byDay.entries
        .map(
          (item) => WeightChartPoint(date: item.key, kg: item.value.weightKg),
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
    return Scaffold(
      backgroundColor: _pageColor,
      appBar: AppBar(
        backgroundColor: _pageColor,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          icon: const BackButtonIcon(),
        ),
        title: Text(
          _text('Weight tracking', 'تتبع الوزن'),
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
            'كل رقم هنا جاي من قياس سجلته. الأيام اللي مفيهاش قياس مش داخلة في '
                'المتوسطات.',
          ),
          style: const TextStyle(
            color: AppColors.mutedText,
            fontSize: 11,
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
          const ProgressIconBadge(
            icon: Icons.monitor_weight_outlined,
            color: AppColors.primary,
            background: Color(0xFFE8F0FF),
            size: 44,
          ),
          const SizedBox(height: 14),
          Text(
            _text('Start tracking your weight', 'ابدأ تتبع وزنك'),
            style: const TextStyle(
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
              'سجّل أول قياس، والصفحة دي هتوريك اتجاهك وتقدمك للهدف وسجلك.',
            ),
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 12.5,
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
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                _text('kg', 'كجم'),
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${_text('Latest measurement', 'آخر قياس')} · '
            '${weightFormatDate(latest.recordedAt, isArabic: _isArabic)}',
            style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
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
                hasChange ? weightBidiNumber(weightFormatSignedKg(change)) : '—',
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
            style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: const TextStyle(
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
                style: const TextStyle(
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
                    'مفيش قياسات في الفترة دي. جرّب فترة أطول.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12,
                  ),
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
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _text(
                      'One measurement so far. A line needs at least two.',
                      'قياس واحد لحد الآن. الخط محتاج قياسين على الأقل.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 11.5,
                    ),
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
              const Icon(
                Icons.flag_rounded,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _text('Goal progress', 'التقدم للهدف'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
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
                      ? const Color(0xFF1F7A44)
                      : AppColors.primaryDark,
                  background: goal.reachedTarget
                      ? _successBackground
                      : const Color(0xFFEAF1FF),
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
                    'حدد الوزن اللي عايز توصله، والشريط هيوريك قربت منه قد إيه.',
                  ),
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12,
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
              color: goal.reachedTarget
                  ? const Color(0xFF28A85A)
                  : AppColors.primary,
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Text(
                  weightFormatKg(goal.startKg),
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 10.5,
                  ),
                ),
                const Spacer(),
                Text(
                  '${goal.percent}%',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  weightFormatKg(goal.targetKg),
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _goalExplanation(goal),
              style: const TextStyle(
                color: AppColors.mutedText,
                fontSize: 11.5,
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
                    fontSize: 12,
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
          'التقدم بيتحسب من وزن البداية لحد الهدف. لو نزلت تحت الهدف، الشريط '
              'بيقف عند 100%.',
        );
      case WeightGoalDirection.gain:
        return _text(
          'Progress counts up from your starting weight to the target. '
              'Going above the target stops the bar at 100%.',
          'التقدم بيتحسب من وزن البداية طالع للهدف. لو زودت عن الهدف، الشريط '
              'بيقف عند 100%.',
        );
      case WeightGoalDirection.maintain:
        return _text(
          'Your goal is to stay around ${weightFormatKg(goal.targetKg)} kg. '
              'The bar measures how close you are, not how much you lose.',
          'هدفك إنك تفضل حوالين ${weightFormatKg(goal.targetKg)} كجم. الشريط '
              'بيقيس قربك من الهدف مش مقدار النزول.',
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
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                _entries.length.toString(),
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (int i = 0; i < _entries.length; i++)
            _buildHistoryRow(_entries[i], i + 1 < _entries.length ? _entries[i + 1] : null),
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
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 11,
                ),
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
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _text('kg', 'كجم'),
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 10.5,
                      ),
                    ),
                    if (change != null && change.abs() >= 0.05) ...<Widget>[
                      const SizedBox(width: 8),
                      ProgressPill(
                        text: weightBidiNumber(weightFormatSignedKg(change)),
                        color: switch (_isTowardGoal(change)) {
                          true => const Color(0xFF1F7A44),
                          false => AppColors.error,
                          null => AppColors.primaryDark,
                        },
                        background: switch (_isTowardGoal(change)) {
                          true => _successBackground,
                          false => _dangerBackground,
                          null => const Color(0xFFEAF1FF),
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

class _WeightEntrySheet extends StatefulWidget {
  const _WeightEntrySheet({required this.repository, this.entry});

  final WeightRepository repository;
  final WeightEntry? entry;

  @override
  State<_WeightEntrySheet> createState() => _WeightEntrySheetState();
}

class _WeightEntrySheetState extends State<_WeightEntrySheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.entry == null ? '' : weightFormatKg(widget.entry!.weightKg),
  );
  late DateTime _date = widget.entry?.recordedAt ?? DateTime.now();
  bool _saving = false;
  String? _error;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  Future<void> _save() async {
    final raw = _controller.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (value == null || value < weightMinKg || value > weightMaxKg) {
      setState(() {
        _error = _text(
          'Enter a weight between ${weightMinKg.toInt()} and '
              '${weightMaxKg.toInt()} kg.',
          'اكتب وزن بين ${weightMinKg.toInt()} و${weightMaxKg.toInt()} كجم.',
        );
      });
      return;
    }
    final today = DateTime.now();
    if (weightDateOnly(_date).isAfter(weightDateOnly(today))) {
      setState(() {
        _error = _text(
          'The date cannot be in the future.',
          'التاريخ مينفعش يكون في المستقبل.',
        );
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (widget.entry == null) {
        await widget.repository.addEntry(weightKg: value, recordedAt: _date);
      } else {
        await widget.repository.updateEntry(
          widget.entry!.copyWith(weightKg: value, recordedAt: _date),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _text(
          'Could not save this measurement. Try again.',
          'تعذر حفظ القياس. جرّب تاني.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 18),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8E0EF),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.entry == null
                    ? _text('Add weight', 'إضافة وزن')
                    : _text('Edit weight', 'تعديل الوزن'),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _text('Weight in kg', 'الوزن بالكجم'),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: InputDecoration(
                  hintText: '86.4',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _pickDate,
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 17,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _text('Measurement date', 'تاريخ القياس'),
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        weightFormatDate(_date, isArabic: _isArabic),
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: Text(_text('Cancel', 'إلغاء')),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_text('Save', 'حفظ')),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeightTargetSheet extends StatefulWidget {
  const _WeightTargetSheet({
    required this.repository,
    required this.currentTargetKg,
  });

  final WeightRepository repository;
  final double? currentTargetKg;

  @override
  State<_WeightTargetSheet> createState() => _WeightTargetSheetState();
}

class _WeightTargetSheetState extends State<_WeightTargetSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.currentTargetKg == null
        ? ''
        : weightFormatKg(widget.currentTargetKg!),
  );
  bool _saving = false;
  String? _error;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save({bool clear = false}) async {
    if (clear) {
      await widget.repository.setTargetWeightKg(null);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      return;
    }
    final raw = _controller.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (value == null || value < weightMinKg || value > weightMaxKg) {
      setState(() {
        _error = _text(
          'Enter a weight between ${weightMinKg.toInt()} and '
              '${weightMaxKg.toInt()} kg.',
          'اكتب وزن بين ${weightMinKg.toInt()} و${weightMaxKg.toInt()} كجم.',
        );
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.setTargetWeightKg(value);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _text(
          'Could not save the target. Try again.',
          'تعذر حفظ الهدف. جرّب تاني.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 18),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8E0EF),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _text('Target weight', 'هدف الوزن'),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _text(
                  'Progress is measured from your starting weight toward this '
                      'number.',
                  'التقدم بيتقاس من وزن البداية لحد الرقم ده.',
                ),
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _text('Target in kg', 'الهدف بالكجم'),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: InputDecoration(
                  hintText: '80.0',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _saving ? null : () => _save(),
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_text('Save target', 'حفظ الهدف')),
                ),
              ),
              if (widget.currentTargetKg != null) ...<Widget>[
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _saving ? null : () => _save(clear: true),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(_text('Remove target', 'إزالة الهدف')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One point on the weight line.
class WeightChartPoint {
  const WeightChartPoint({required this.date, required this.kg});

  final DateTime date;
  final double kg;
}

class _Bounds {
  const _Bounds(this.min, this.max);

  final double min;
  final double max;

  double get span => max - min;
}

class _ChartGeometry {
  const _ChartGeometry({
    required this.plot,
    required this.bounds,
    required this.count,
  });

  final Rect plot;
  final _Bounds bounds;
  final int count;

  double x(int index) => count <= 1
      ? plot.center.dx
      : plot.left + plot.width * index / (count - 1);

  double y(double kg) {
    final ratio = (kg - bounds.min) / bounds.span;
    return plot.bottom - ratio * plot.height;
  }
}

/// A line chart drawn with a CustomPainter so it stays inside the app's own
/// palette and needs no chart package.
class WeightTrendChart extends StatefulWidget {
  const WeightTrendChart({
    super.key,
    required this.points,
    required this.isArabic,
    this.targetKg,
  });

  final List<WeightChartPoint> points;
  final bool isArabic;
  final double? targetKg;

  @override
  State<WeightTrendChart> createState() => _WeightTrendChartState();
}

class _WeightTrendChartState extends State<WeightTrendChart> {
  static const double _height = 196;
  static const double _topPadding = 18;
  static const double _bottomPadding = 26;
  static const double _sidePadding = 8;
  static const double _axisLabelWidth = 34;

  int? _selected;

  _Bounds _bounds() {
    final values = <double>[
      for (final point in widget.points) point.kg,
      if (widget.targetKg != null) widget.targetKg!,
    ];
    var min = values.reduce(math.min);
    var max = values.reduce(math.max);
    if ((max - min).abs() < 0.8) {
      min -= 0.5;
      max += 0.5;
    }
    final padding = (max - min) * 0.18;
    return _Bounds(min - padding, max + padding);
  }

  void _selectNearest(double dx, _ChartGeometry geometry) {
    var nearest = 0;
    var best = double.infinity;
    for (int i = 0; i < widget.points.length; i++) {
      final distance = (geometry.x(i) - dx).abs();
      if (distance < best) {
        best = distance;
        nearest = i;
      }
    }
    setState(() => _selected = nearest);
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _bounds();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final width = constraints.maxWidth;
        final plotLeft = widget.isArabic
            ? _sidePadding
            : _sidePadding + _axisLabelWidth;
        final plotRight = width -
            (widget.isArabic ? _sidePadding + _axisLabelWidth : _sidePadding);
        final plot = Rect.fromLTRB(
          plotLeft,
          _topPadding,
          plotRight,
          _height - _bottomPadding,
        );
        final geometry = _ChartGeometry(
          plot: plot,
          bounds: bounds,
          count: widget.points.length,
        );
        final selected = _selected;
        final tooltipWidth = 132.0;
        final tooltipLeft = selected == null
            ? 0.0
            : (geometry.x(selected) - tooltipWidth / 2)
                  .clamp(0.0, math.max(0.0, width - tooltipWidth))
                  .toDouble();
        final tooltipTop = selected == null
            ? 0.0
            : (geometry.y(widget.points[selected].kg) - 52)
                  .clamp(0.0, _height - 52)
                  .toDouble();

        return SizedBox(
          height: _height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) =>
                _selectNearest(details.localPosition.dx, geometry),
            onHorizontalDragUpdate: (details) =>
                _selectNearest(details.localPosition.dx, geometry),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WeightChartPainter(
                      points: widget.points,
                      geometry: geometry,
                      isArabic: widget.isArabic,
                      selected: selected,
                      targetKg: widget.targetKg,
                      fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                    ),
                  ),
                ),
                if (selected != null)
                  Positioned(
                    left: tooltipLeft,
                    top: tooltipTop,
                    width: tooltipWidth,
                    child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF17233C),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            weightFormatShortDate(
                              widget.points[selected].date,
                              isArabic: widget.isArabic,
                            ),
                            style: const TextStyle(
                              color: Color(0xFFB9C4D8),
                              fontSize: 9.5,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '${weightFormatKg(widget.points[selected].kg)} '
                            '${widget.isArabic ? 'كجم' : 'kg'}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  _WeightChartPainter({
    required this.points,
    required this.geometry,
    required this.isArabic,
    required this.selected,
    required this.targetKg,
    required this.fontFamily,
  });

  final List<WeightChartPoint> points;
  final _ChartGeometry geometry;
  final bool isArabic;
  final int? selected;
  final double? targetKg;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    _paintGrid(canvas, size);
    _paintTargetLine(canvas, size);
    _paintArea(canvas);
    _paintLine(canvas);
    _paintPoints(canvas);
    _paintAxisLabels(canvas, size);
  }

  void _paintGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFEFF3FB)
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      final y = geometry.plot.top + geometry.plot.height * i / 2;
      canvas.drawLine(
        Offset(geometry.plot.left, y),
        Offset(geometry.plot.right, y),
        paint,
      );
    }
  }

  void _paintTargetLine(Canvas canvas, Size size) {
    final target = targetKg;
    if (target == null) return;
    final y = geometry.y(target);
    if (y < geometry.plot.top - 1 || y > geometry.plot.bottom + 1) return;
    final paint = Paint()
      ..color = const Color(0xFF8FA3C8)
      ..strokeWidth = 1.2;
    const dashWidth = 5.0;
    const dashGap = 4.0;
    var x = geometry.plot.left;
    while (x < geometry.plot.right) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dashWidth, geometry.plot.right), y),
        paint,
      );
      x += dashWidth + dashGap;
    }
    final label = TextPainter(
      text: TextSpan(
        text: '${isArabic ? 'الهدف' : 'Target'} '
            '${weightFormatKg(target)}',
        style: TextStyle(
          color: const Color(0xFF8FA3C8),
          fontSize: 9,
          fontWeight: FontWeight.w600,
          fontFamily: fontFamily,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelX = isArabic
        ? geometry.plot.left + 2
        : geometry.plot.right - label.width - 2;
    label.paint(canvas, Offset(labelX, y - label.height - 1));
  }

  void _paintArea(Canvas canvas) {
    final path = _smoothPath();
    final area = Path.from(path)
      ..lineTo(geometry.x(points.length - 1), geometry.plot.bottom)
      ..lineTo(geometry.x(0), geometry.plot.bottom)
      ..close();
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0x33245CFF), Color(0x00245CFF)],
      ).createShader(geometry.plot);
    canvas.drawPath(area, paint);
  }

  void _paintLine(Canvas canvas) {
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(_smoothPath(), paint);
  }

  /// Quadratic curves through the midpoints keep the line smooth without
  /// overshooting below the real measurements.
  Path _smoothPath() {
    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final offset = Offset(geometry.x(i), geometry.y(points[i].kg));
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
        continue;
      }
      final previous = Offset(geometry.x(i - 1), geometry.y(points[i - 1].kg));
      final midpoint = Offset(
        (previous.dx + offset.dx) / 2,
        (previous.dy + offset.dy) / 2,
      );
      path.quadraticBezierTo(previous.dx, previous.dy, midpoint.dx, midpoint.dy);
      if (i == points.length - 1) {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    return path;
  }

  void _paintPoints(Canvas canvas) {
    for (int i = 0; i < points.length; i++) {
      final center = Offset(geometry.x(i), geometry.y(points[i].kg));
      final isSelected = i == selected;
      final isNewest = i == points.length - 1;
      final radius = isSelected ? 5.0 : (isNewest ? 4.5 : 3.2);
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = isNewest ? AppColors.primary : Colors.white,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _paintAxisLabels(Canvas canvas, Size size) {
    // Weight labels sit on the reading-end side: right for Arabic.
    final labelLeft = isArabic
        ? geometry.plot.right + 6
        : geometry.plot.left - _WeightTrendChartState._axisLabelWidth - 6;
    final values = <double>[
      geometry.bounds.max,
      (geometry.bounds.max + geometry.bounds.min) / 2,
      geometry.bounds.min,
    ];
    for (int i = 0; i < values.length; i++) {
      final y = geometry.plot.top + geometry.plot.height * i / 2;
      final painter = TextPainter(
        text: TextSpan(
          text: weightFormatKg(values[i]),
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 9,
            fontFamily: fontFamily,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(labelLeft, y - painter.height / 2),
      );
    }

    final indices = points.length >= 3
        ? <int>[0, points.length ~/ 2, points.length - 1]
        : <int>[0, points.length - 1];
    for (final index in indices) {
      final painter = TextPainter(
        text: TextSpan(
          text: weightFormatShortDate(points[index].date, isArabic: isArabic),
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 9,
            fontFamily: fontFamily,
          ),
        ),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      final x = (geometry.x(index) - painter.width / 2)
          .clamp(0.0, math.max(0.0, size.width - painter.width))
          .toDouble();
      painter.paint(canvas, Offset(x, geometry.plot.bottom + 7));
    }
  }

  @override
  bool shouldRepaint(_WeightChartPainter oldDelegate) => true;
}
