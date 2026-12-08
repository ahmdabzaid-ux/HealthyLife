import 'package:flutter/material.dart';

import '../../models/sleep_record.dart';
import '../../services/sleep_repository.dart';
import 'sleep_ui.dart';
import '../common/app_format.dart';
import '../../app/app_palette.dart';
import '../../app/app_theme.dart';
import '../../services/app_feedback.dart';

class SleepLogScreen extends StatefulWidget {
  const SleepLogScreen({super.key, required this.repository, this.record});

  final SleepRepository repository;
  final SleepRecord? record;

  @override
  State<SleepLogScreen> createState() => _SleepLogScreenState();
}

class _SleepLogScreenState extends State<SleepLogScreen> {
  late DateTime _sleepDate;
  TimeOfDay? _bedtime;
  TimeOfDay? _wakeUp;
  SleepQuality _quality = SleepQuality.good;
  late final TextEditingController _notesController;
  bool _saving = false;
  int _sleepGoalMinutes = 8 * 60;

  bool get _isEditing => widget.record != null;

  DateTime? get _wakeUpAt {
    final wakeUp = _wakeUp;

    if (wakeUp == null) return null;

    return DateTime(
      _sleepDate.year,
      _sleepDate.month,
      _sleepDate.day,
      wakeUp.hour,
      wakeUp.minute,
    );
  }

  DateTime? get _startAt {
    final bedtime = _bedtime;
    final wakeUpAt = _wakeUpAt;

    if (bedtime == null || wakeUpAt == null) return null;

    var result = DateTime(
      _sleepDate.year,
      _sleepDate.month,
      _sleepDate.day,
      bedtime.hour,
      bedtime.minute,
    );

    // Bedtime belongs to the previous day when it is later than wake-up.
    if (!result.isBefore(wakeUpAt)) {
      result = DateTime(
        _sleepDate.year,
        _sleepDate.month,
        _sleepDate.day - 1,
        bedtime.hour,
        bedtime.minute,
      );
    }

    return result;
  }

  int? get _durationMinutes {
    final start = _startAt;
    final end = _wakeUpAt;
    if (start == null || end == null) return null;
    return sleepWallClockMinutes(start, end);
  }

  @override
  void initState() {
    super.initState();

    final existing = widget.record;

    if (existing != null) {
      // Keep the original wake-up date when editing.
      _sleepDate = sleepDateOnly(existing.wakeUpAt);
      _bedtime = TimeOfDay.fromDateTime(existing.startAt);
      _wakeUp = TimeOfDay.fromDateTime(existing.wakeUpAt);
      _quality = existing.quality;
      _notesController = TextEditingController(text: existing.notes);
    } else {
      // New records use today's date as the wake-up date.
      _sleepDate = sleepDateOnly(DateTime.now());
      _bedtime = null;
      _wakeUp = null;
      _notesController = TextEditingController();
    }

    _loadSleepGoal();
  }

  Future<void> _loadSleepGoal() async {
    try {
      final goal = await widget.repository.getSleepGoalMinutes();
      if (mounted) setState(() => _sleepGoalMinutes = goal);
    } catch (error) {
      AppLog.warn('lib/screens/sleep/sleep_support_screens.dart', error);
      // Keep the recommended 8-hour fallback if local settings cannot be read.
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = sleepDateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _sleepDate.isAfter(today) ? today : _sleepDate,
      firstDate: DateTime(2000),
      lastDate: today,
      builder: (context, child) => child!,
    );
    if (picked != null && mounted) {
      setState(() => _sleepDate = sleepDateOnly(picked));
    }
  }

  Future<void> _pickTime({required bool isBedtime}) async {
    final currentValue = isBedtime ? _bedtime : _wakeUp;
    final picked = await showTimePicker(
      context: context,
      initialTime: currentValue ?? TimeOfDay.now(),
      initialEntryMode: TimePickerEntryMode.input,
      builder: (context, child) => child!,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isBedtime) {
        _bedtime = picked;
      } else {
        _wakeUp = picked;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final start = _startAt;
    final end = _wakeUpAt;

    if (start == null || end == null) {
      _showMessage(
        sleepTextFor(
          context,
          'Please select both bedtime and wake-up time.',
          'يرجى تحديد وقت النوم ووقت الاستيقاظ.',
        ),
      );
      return;
    }

    final durationMinutes = sleepWallClockMinutes(start, end);
    if (!end.isAfter(start) ||
        durationMinutes <= 0 ||
        durationMinutes > 24 * 60) {
      _showMessage(
        sleepTextFor(
          context,
          'Sleep duration must be between 1 minute and 24 hours.',
          'يجب أن تكون مدة النوم بين دقيقة واحدة و24 ساعة.',
        ),
      );
      return;
    }

    final DateTime now = DateTime.now();
    if (end.isAfter(now)) {
      final DateTime yesterday = DateTime(
        _sleepDate.year,
        _sleepDate.month,
        _sleepDate.day - 1,
      );
      final DateTime yesterdayWake = DateTime(
        yesterday.year,
        yesterday.month,
        yesterday.day,
        end.hour,
        end.minute,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sleepTextFor(
              context,
              'Wake-up time is in the future. Did you mean yesterday?',
              'وقت الاستيقاظ في المستقبل. هل تقصد أمس؟',
            ),
          ),
          action: yesterdayWake.isBefore(now)
              ? SnackBarAction(
                  label: sleepTextFor(context, 'Use yesterday', 'استخدم أمس'),
                  onPressed: () {
                    setState(() => _sleepDate = yesterday);
                    _save();
                  },
                )
              : null,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      if (_isEditing) {
        final old = widget.record!;
        await widget.repository.updateRecord(
          SleepRecord(
            id: old.id,
            startAt: start,
            wakeUpAt: end,
            quality: _quality,
            notes: _notesController.text.trim(),
            createdAt: old.createdAt,
            updatedAt: DateTime.now(),
          ),
        );
      } else {
        await widget.repository.addRecord(
          startAt: start,
          wakeUpAt: end,
          quality: _quality,
          notes: _notesController.text.trim(),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      AppLog.warn('lib/screens/sleep/sleep_support_screens.dart', error);
      if (!mounted) return;
      _showMessage(
        sleepTextFor(
          context,
          'Could not save this sleep record. Please try again.',
          'تعذر حفظ سجل النوم. حاول مرة أخرى.',
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final duration = _durationMinutes;
    return Theme(
      data: AppTheme.of(appPalette),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            sleepTextFor(
              context,
              _isEditing ? 'Edit Sleep' : 'Log Sleep',
              _isEditing ? 'تعديل النوم' : 'تسجيل النوم',
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: <Widget>[
              _FormDateTile(date: _sleepDate, onTap: _pickDate),
              const SizedBox(height: 11),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _FormTimeTile(
                      title: sleepTextFor(context, 'Bedtime', 'وقت النوم'),
                      time: _bedtime,
                      icon: Icons.bedtime_rounded,
                      onTap: () => _pickTime(isBedtime: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FormTimeTile(
                      title: sleepTextFor(
                        context,
                        'Wake Up Time',
                        'وقت الاستيقاظ',
                      ),
                      time: _wakeUp,
                      icon: Icons.alarm_rounded,
                      onTap: () => _pickTime(isBedtime: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SleepCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: <Widget>[
                    const SleepIconTile(icon: Icons.hourglass_bottom_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            sleepTextFor(
                              context,
                              'Sleep Duration',
                              'مدة النوم',
                            ),
                            style: TextStyle(
                              color: sleepText,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            duration == null ||
                                    duration <= 0 ||
                                    duration > 24 * 60
                                ? '—'
                                : sleepLocalizedDuration(context, duration),
                            style: TextStyle(
                              color: sleepText,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.info_outline_rounded, color: sleepBlue),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _SleepGoalProgressCard(
                goalMinutes: _sleepGoalMinutes,
                durationMinutes: duration,
              ),
              const SizedBox(height: 18),
              SleepSectionTitle(
                sleepTextFor(context, 'Sleep Quality', 'جودة النوم'),
              ),
              const SizedBox(height: 8),
              _QualityPicker(
                selected: _quality,
                onChanged: (value) => setState(() => _quality = value),
              ),
              const SizedBox(height: 18),
              SleepSectionTitle(
                sleepTextFor(context, 'Notes (Optional)', 'ملاحظات (اختياري)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                textDirection: sleepNotesDirection(_notesController.text),
                onChanged: (_) => setState(() {}),
                minLines: 3,
                maxLines: 5,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: sleepTextFor(
                    context,
                    'Add any notes about your sleep...',
                    'أضف أي ملاحظات عن نومك...',
                  ),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),
              SleepPrimaryButton(
                label: sleepTextFor(
                  context,
                  _isEditing ? 'Save Changes' : 'Save Sleep',
                  _isEditing ? 'حفظ التعديلات' : 'حفظ النوم',
                ),
                icon: Icons.save_rounded,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SleepGoalProgressCard extends StatelessWidget {
  const _SleepGoalProgressCard({
    required this.goalMinutes,
    required this.durationMinutes,
  });

  final int goalMinutes;
  final int? durationMinutes;

  @override
  Widget build(BuildContext context) {
    final progress = durationMinutes == null
        ? 0.0
        : (durationMinutes! / goalMinutes).clamp(0.0, 1.0).toDouble();
    final String status;
    if (durationMinutes == null || durationMinutes! <= 0) {
      status = sleepTextFor(
        context,
        'Choose both times to compare your sleep with this goal.',
        'حدد وقت النوم والاستيقاظ لمقارنة المدة بالهدف.',
      );
    } else if (durationMinutes! < goalMinutes) {
      status = sleepTextFor(
        context,
        '${sleepLocalizedDuration(context, goalMinutes - durationMinutes!)} left to reach your goal.',
        'متبقي ${sleepLocalizedDuration(context, goalMinutes - durationMinutes!)} لتحقيق هدفك.',
      );
    } else {
      status = sleepTextFor(
        context,
        'Great! You reached your sleep goal.',
        'رائع! لقد حققت هدف النوم.',
      );
    }

    return SleepCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const SleepIconTile(icon: Icons.flag_rounded, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      sleepTextFor(context, 'Your Sleep Goal', 'هدف النوم'),
                      style: TextStyle(
                        color: sleepText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sleepLocalizedDuration(context, goalMinutes),
                      style: TextStyle(
                        color: sleepBlue,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: appPalette.track,
              valueColor: AlwaysStoppedAnimation<Color>(sleepBlue),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            status,
            style: TextStyle(
              color: sleepMuted,
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class SleepHistoryScreen extends StatefulWidget {
  const SleepHistoryScreen({super.key, required this.repository});

  final SleepRepository repository;

  @override
  State<SleepHistoryScreen> createState() => _SleepHistoryScreenState();
}

class _SleepHistoryScreenState extends State<SleepHistoryScreen> {
  List<SleepRecord> _records = <SleepRecord>[];
  bool _loading = true;
  String? _error;
  int _goalMinutes = 8 * 60;
  late DateTime _weekStart;

  DateTime get _currentWeekStart => _firstDayOfWeek(DateTime.now());
  bool get _canGoToNextWeek => _weekStart.isBefore(_currentWeekStart);

  @override
  void initState() {
    super.initState();
    _weekStart = _currentWeekStart;
    _load();
  }

  DateTime _firstDayOfWeek(DateTime value) {
    final date = sleepDateOnly(value);
    return DateTime(
      date.year,
      date.month,
      date.day - (date.weekday - DateTime.monday),
    );
  }

  void _changeWeek(int offset) {
    final nextWeek = DateTime(
      _weekStart.year,
      _weekStart.month,
      _weekStart.day + offset * 7,
    );
    if (nextWeek.isAfter(_currentWeekStart)) return;
    setState(() => _weekStart = nextWeek);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final records = await widget.repository.getRecords();
      final goal = await widget.repository.getSleepGoalMinutes();
      if (!mounted) return;
      setState(() {
        _records = records;
        _goalMinutes = goal;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/sleep/sleep_support_screens.dart', error);
      if (!mounted) return;
      setState(() {
        _error = sleepTextFor(
          context,
          'Could not load sleep history.',
          'تعذر تحميل سجل النوم.',
        );
        _loading = false;
      });
    }
  }

  Future<void> _openDetails(SleepRecord record) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SleepRecordDetailsScreen(
          repository: widget.repository,
          record: record,
        ),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Theme(
      data: AppTheme.of(appPalette),
      child: Scaffold(
        appBar: AppBar(
          title: Text(sleepTextFor(context, 'Sleep History', 'سجل النوم')),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: sleepBlue))
            : _error != null
            ? _SleepErrorState(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: _load,
                color: sleepBlue,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: <Widget>[
                    _WeeklySleepChart(
                      records: _records,
                      weekStart: _weekStart,
                      goalMinutes: _goalMinutes,
                      canGoNext: _canGoToNextWeek,
                      onPrevious: () => _changeWeek(-1),
                      onNext: () => _changeWeek(1),
                    ),
                    const SizedBox(height: 18),
                    SleepSectionTitle(
                      sleepTextFor(
                        context,
                        'All Sleep Records',
                        'كل سجلات النوم',
                      ),
                    ),
                    if (_records.isEmpty)
                      SleepCard(
                        child: SleepEmptyState(
                          title: sleepTextFor(
                            context,
                            'No sleep records yet',
                            'لا توجد سجلات نوم بعد',
                          ),
                          message: sleepTextFor(
                            context,
                            'Your saved sleep sessions will appear here.',
                            'ستظهر جلسات النوم التي تسجلها هنا.',
                          ),
                        ),
                      )
                    else
                      ..._records.map(
                        (record) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _HistoryRecordCard(
                            record: record,
                            onTap: () => _openDetails(record),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      sleepTextFor(
                        context,
                        'Weekly totals are grouped by the day you wake up.',
                        'يتم تجميع إجمالي النوم أسبوعيًا حسب يوم الاستيقاظ.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: sleepMuted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _WeeklySleepChart extends StatelessWidget {
  const _WeeklySleepChart({
    required this.records,
    required this.weekStart,
    required this.goalMinutes,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
  });

  final List<SleepRecord> records;
  final DateTime weekStart;
  final int goalMinutes;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  String _weekdayLabel(BuildContext context, DateTime date) {
    const english = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const arabic = <String>['اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];
    final labels = Localizations.localeOf(context).languageCode == 'ar'
        ? arabic
        : english;
    return labels[date.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final minutesByDay = List<int>.filled(7, 0);
    for (final record in records) {
      // The weekly chart attributes a sleep session to the day the user woke up.
      final wakeDate = sleepDateOnly(record.wakeUpAt);
      final dayIndex = DateTime.utc(wakeDate.year, wakeDate.month, wakeDate.day)
          .difference(
            DateTime.utc(weekStart.year, weekStart.month, weekStart.day),
          )
          .inDays;
      if (dayIndex >= 0 && dayIndex < 7) {
        minutesByDay[dayIndex] += record.durationMinutes;
      }
    }

    var scaleMinutes = goalMinutes > 12 * 60 ? goalMinutes : 12 * 60;
    for (final minutes in minutesByDay) {
      if (minutes > scaleMinutes) scaleMinutes = minutes + 30;
    }
    const plotHeight = 126.0;
    final goalLineTop = plotHeight * (1 - (goalMinutes / scaleMinutes));
    final weekEnd = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day + 6,
    );
    final dateRange =
        '${sleepLocalizedDate(context, weekStart)} – ${sleepLocalizedDate(context, weekEnd)}';

    return SleepCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  sleepTextFor(context, 'Weekly Sleep', 'النوم الأسبوعي'),
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: sleepPaleBlue,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${sleepTextFor(context, 'Goal', 'الهدف')}: ${sleepLocalizedDuration(context, goalMinutes)}',
                  style: TextStyle(
                    color: sleepBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              IconButton(
                onPressed: onPrevious,
                visualDensity: VisualDensity.compact,
                tooltip: sleepTextFor(
                  context,
                  'Previous week',
                  'الأسبوع السابق',
                ),
                icon: Icon(Icons.chevron_left_rounded, color: sleepBlue),
              ),
              Expanded(
                child: Text(
                  dateRange,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: sleepMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: canGoNext ? onNext : null,
                visualDensity: VisualDensity.compact,
                tooltip: sleepTextFor(context, 'Next week', 'الأسبوع التالي'),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: plotHeight + 24,
            child: Stack(
              children: <Widget>[
                Positioned(
                  left: 0,
                  right: 0,
                  top: goalLineTop,
                  child: Container(
                    height: 1.5,
                    color: sleepBlue.withValues(alpha: 0.75),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 24,
                  child: Container(height: 1, color: sleepBorder),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List<Widget>.generate(7, (index) {
                    final day = DateTime(
                      weekStart.year,
                      weekStart.month,
                      weekStart.day + index,
                    );
                    final minutes = minutesByDay[index];
                    final fraction = (minutes / scaleMinutes)
                        .clamp(0.0, 1.0)
                        .toDouble();
                    final barHeight = minutes == 0
                        ? 0.0
                        : (plotHeight * fraction)
                              .clamp(4.0, plotHeight)
                              .toDouble();
                    final color = minutes == 0
                        ? sleepBorder
                        : minutes >= goalMinutes
                        ? appPalette.green
                        : sleepBlue;
                    final tooltip = minutes == 0
                        ? '${_weekdayLabel(context, day)}: ${sleepTextFor(context, 'No data', 'لا توجد بيانات')}'
                        : '${_weekdayLabel(context, day)}: ${sleepLocalizedDuration(context, minutes)}';
                    return Expanded(
                      child: Tooltip(
                        message: tooltip,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Column(
                            children: <Widget>[
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    width: 19,
                                    height: barHeight,
                                    decoration: BoxDecoration(
                                      color: color,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(7),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 24,
                                child: Center(
                                  child: Text(
                                    _weekdayLabel(context, day),
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: sleepMuted,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 16,
                height: 3,
                decoration: BoxDecoration(
                  color: sleepBlue,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                sleepTextFor(context, 'Sleep goal', 'هدف النوم'),
                style: TextStyle(
                  color: sleepMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SleepRecordDetailsScreen extends StatelessWidget {
  const SleepRecordDetailsScreen({
    super.key,
    required this.repository,
    required this.record,
  });

  final SleepRepository repository;
  final SleepRecord record;

  Future<void> _edit(BuildContext context) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SleepLogScreen(repository: repository, record: record),
      ),
    );
    if (changed == true && context.mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          sleepTextFor(context, 'Delete sleep record?', 'حذف سجل النوم؟'),
        ),
        content: Text(
          sleepTextFor(
            context,
            'This record will be permanently removed from this device.',
            'سيتم حذف هذا السجل نهائيًا من هذا الجهاز.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(sleepTextFor(context, 'Cancel', 'إلغاء')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              sleepTextFor(context, 'Delete', 'حذف'),
              style: TextStyle(color: appPalette.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repository.deleteRecord(record.id);
    } catch (error) {
      AppLog.warn('lib/screens/sleep/sleep_support_screens.dart', error);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              sleepTextFor(
                context,
                'Could not delete this sleep record. Please try again.',
                'تعذر حذف سجل النوم. حاول مرة أخرى.',
              ),
            ),
          ),
        );
      }
      return;
    }
    if (context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Theme(
      data: AppTheme.of(appPalette),
      child: Scaffold(
        appBar: AppBar(
          title: Text(sleepTextFor(context, 'Sleep Details', 'تفاصيل النوم')),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[appPalette.waterBlue, appPalette.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.nights_stay_rounded,
                    color: appPalette.onPrimary,
                    size: 48,
                  ),
                  const SizedBox(height: 9),
                  Text(
                    sleepLocalizedDurationShort(
                      context,
                      record.durationMinutes,
                    ),
                    style: TextStyle(
                      color: appPalette.onPrimary,
                      fontSize: 31,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    sleepLocalizedDate(context, record.wakeUpAt),
                    style: TextStyle(
                      color: appPalette.onPrimary.withValues(alpha: 0.92),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SleepQualityBadge(quality: record.quality),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SleepCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: <Widget>[
                  _DetailLine(
                    icon: Icons.bedtime_rounded,
                    label: sleepTextFor(context, 'Bedtime', 'وقت النوم'),
                    value: sleepLocalizedTime(context, record.startAt),
                  ),
                  Divider(height: 1, color: sleepBorder),
                  _DetailLine(
                    icon: Icons.alarm_rounded,
                    label: sleepTextFor(
                      context,
                      'Wake Up Time',
                      'وقت الاستيقاظ',
                    ),
                    value: sleepLocalizedTime(context, record.wakeUpAt),
                  ),
                  Divider(height: 1, color: sleepBorder),
                  _DetailLine(
                    icon: Icons.hourglass_bottom_rounded,
                    label: sleepTextFor(context, 'Sleep Duration', 'مدة النوم'),
                    value: sleepLocalizedDuration(
                      context,
                      record.durationMinutes,
                    ),
                  ),
                  Divider(height: 1, color: sleepBorder),
                  _DetailLine(
                    icon: Icons.equalizer_rounded,
                    label: sleepTextFor(context, 'Sleep Quality', 'جودة النوم'),
                    value: sleepQualityText(context, record.quality),
                  ),
                ],
              ),
            ),
            if (record.notes.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              SleepCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const SleepIconTile(
                          icon: Icons.description_outlined,
                          size: 38,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          sleepTextFor(context, 'Notes', 'ملاحظات'),
                          style: TextStyle(
                            color: sleepText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      record.notes,
                      textDirection: sleepNotesDirection(record.notes),
                      style: TextStyle(color: sleepText, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.edit_rounded),
                    label: Text(sleepTextFor(context, 'Edit', 'تعديل')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: sleepBlue,
                      side: BorderSide(color: sleepBlue),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _delete(context),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(sleepTextFor(context, 'Delete', 'حذف')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: appPalette.red,
                      side: BorderSide(color: appPalette.red),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FormDateTile extends StatelessWidget {
  const _FormDateTile({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: SleepCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: <Widget>[
          const SleepIconTile(icon: Icons.calendar_month_rounded, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  sleepTextFor(context, 'Wake-up Date', 'تاريخ الاستيقاظ'),
                  style: TextStyle(
                    color: sleepText,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sleepLocalizedDate(context, date),
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.keyboard_arrow_down_rounded, color: sleepMuted),
        ],
      ),
    ),
  );
}

class _FormTimeTile extends StatelessWidget {
  const _FormTimeTile({
    required this.title,
    required this.time,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final TimeOfDay? time;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: SleepCard(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              SleepIconTile(icon: icon, size: 35),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            time?.format(context) ??
                sleepTextFor(context, 'Select time', 'اختر الوقت'),
            style: TextStyle(
              color: time == null ? sleepMuted : sleepText,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    ),
  );
}

class _QualityPicker extends StatelessWidget {
  const _QualityPicker({required this.selected, required this.onChanged});

  final SleepQuality selected;
  final ValueChanged<SleepQuality> onChanged;

  @override
  Widget build(BuildContext context) => SleepCard(
    padding: const EdgeInsets.all(12),
    child: GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 9,
      crossAxisSpacing: 9,
      childAspectRatio: 2.8,
      children: SleepQuality.values.map((quality) {
        final isSelected = selected == quality;
        final color = sleepQualityColor(quality);
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onChanged(quality),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: isSelected ? sleepPaleBlue : appPalette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? sleepBlue : sleepBorder,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(sleepQualityIcon(quality), color: color, size: 21),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    sleepQualityText(context, quality),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? sleepBlue : sleepText,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle_rounded, color: sleepBlue, size: 17),
              ],
            ),
          ),
        );
      }).toList(),
    ),
  );
}

class _HistoryRecordCard extends StatelessWidget {
  const _HistoryRecordCard({required this.record, required this.onTap});

  final SleepRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(19),
    onTap: onTap,
    child: SleepCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: Row(
        children: <Widget>[
          const SleepIconTile(icon: Icons.nights_stay_rounded, size: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  sleepLocalizedDate(context, record.wakeUpAt),
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sleepLocalizedDurationShort(context, record.durationMinutes),
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 9,
                  runSpacing: 4,
                  children: <Widget>[
                    _TinyTime(
                      icon: Icons.bedtime_rounded,
                      value: sleepLocalizedTime(context, record.startAt),
                    ),
                    _TinyTime(
                      icon: Icons.alarm_rounded,
                      value: sleepLocalizedTime(context, record.wakeUpAt),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              SleepQualityBadge(quality: record.quality),
              const SizedBox(height: 7),
              Icon(Icons.chevron_right_rounded, color: sleepMuted),
            ],
          ),
        ],
      ),
    ),
  );
}

class _TinyTime extends StatelessWidget {
  const _TinyTime({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Icon(icon, size: 14, color: sleepMuted),
      const SizedBox(width: 4),
      Text(
        value,
        style: TextStyle(
          color: sleepMuted,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      children: <Widget>[
        SleepIconTile(icon: icon, size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: sleepText,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: sleepText,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

class _SleepErrorState extends StatelessWidget {
  const _SleepErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.cloud_off_rounded, color: sleepMuted, size: 38),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: sleepMuted),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onRetry,
            child: Text(appRetryLabel(context)),
          ),
        ],
      ),
    ),
  );
}
