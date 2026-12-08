part of 'sleep_support_screens.dart';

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
