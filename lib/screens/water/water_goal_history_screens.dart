part of 'water_support_screens.dart';

class WaterGoalScreen extends StatefulWidget {
  const WaterGoalScreen({
    super.key,
    required this.repository,
    required this.currentGoalMl,
  });
  final WaterRepository repository;
  final int? currentGoalMl;

  @override
  State<WaterGoalScreen> createState() => _WaterGoalScreenState();
}

class _WaterGoalScreenState extends State<WaterGoalScreen> {
  late int _goalMl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _goalMl = widget.currentGoalMl ?? 0;
  }

  void _adjust(int amount) =>
      setState(() => _goalMl = (_goalMl + amount).clamp(0, 10000).toInt());

  Future<void> _save() async {
    if (_goalMl < 250) {
      showWaterInfo(
        context,
        waterTextFor(
          context,
          'Choose a daily goal of at least 250 ml.',
          'اختر هدفًا يوميًا لا يقل عن 250 مل.',
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.repository.setDailyGoalMl(_goalMl);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      AppLog.warn('lib/screens/water/water_support_screens.dart', error);
      if (mounted) {
        showWaterInfo(
          context,
          waterTextFor(
            context,
            'Couldn’t save your goal. Please retry.',
            'تعذر حفظ الهدف. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.of(appPalette),
    child: Scaffold(
      appBar: AppPageHeader(
        title: waterTextFor(context, 'Daily Water Goal', 'هدف المياه اليومي'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          const SizedBox(height: 18),
          Icon(Icons.water_drop_rounded, size: 70, color: waterBlue),
          const SizedBox(height: 10),
          Text(
            waterTextFor(
              context,
              'Set a goal that works for you',
              'حدد هدفًا مناسبًا لك',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: waterMuted),
          ),
          const SizedBox(height: 26),
          WaterCard(
            child: Column(
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    IconButton.filledTonal(
                      tooltip: waterTextFor(
                        context,
                        'Decrease by 250 ml',
                        'تقليل ٢٥٠ مل',
                      ),
                      onPressed: () => _adjust(-250),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      children: <Widget>[
                        Text(
                          _goalMl == 0
                              ? waterTextFor(context, 'Not set', 'غير محدد')
                              : waterLitersText(context, _goalMl),
                          style: TextStyle(
                            fontSize: 30,
                            color: waterBlue,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          waterTextFor(context, 'per day', 'يوميًا'),
                          style: TextStyle(color: waterMuted),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    IconButton.filledTonal(
                      tooltip: waterTextFor(
                        context,
                        'Increase by 250 ml',
                        'زيادة ٢٥٠ مل',
                      ),
                      onPressed: () => _adjust(250),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <int>[1500, 2000, 2500, 3000].map((amount) {
                    final selected = _goalMl == amount;
                    return ChoiceChip(
                      label: Text(waterLitersText(context, amount)),
                      selected: selected,
                      onSelected: (_) => setState(() => _goalMl = amount),
                      selectedColor: waterBlue,
                      labelStyle: TextStyle(
                        color: selected ? appPalette.onPrimary : waterText,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: waterPaleBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.info_outline_rounded, color: waterBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    waterTextFor(
                      context,
                      'Hydration needs vary by person, activity, climate, and health. This is a personal tracking target, not medical advice.',
                      'احتياجك من المياه يختلف حسب نشاطك والمناخ وحالتك الصحية. هذا هدف شخصي للمتابعة وليس نصيحة طبية.',
                    ),
                    style: TextStyle(
                      color: waterText,
                      height: 1.4,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          WaterPrimaryButton(
            label: _saving
                ? waterTextFor(context, 'Saving…', 'جارٍ الحفظ…')
                : waterTextFor(context, 'Save Goal', 'حفظ الهدف'),
            onPressed: _saving ? null : _save,
          ),
          if (widget.currentGoalMl != null) ...<Widget>[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () async {
                final confirmed = await appConfirm(
                  context,
                  title: waterTextFor(
                    context,
                    'Remove daily goal?',
                    'إزالة الهدف اليومي؟',
                  ),
                  message: waterTextFor(
                    context,
                    'Your daily water goal will be cleared. Your logged water stays.',
                    'سيُزال هدف المياه اليومي. السجلات التي سجّلتها ستبقى موجودة.',
                  ),
                  confirmLabel: waterTextFor(context, 'Remove', 'إزالة'),
                );
                if (!confirmed) return;
                await widget.repository.setDailyGoalMl(null);
                if (context.mounted) Navigator.pop(context, true);
              },
              child: Text(
                waterTextFor(
                  context,
                  'Remove daily goal',
                  'إزالة الهدف اليومي',
                ),
                style: TextStyle(color: waterMuted),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class WaterHistoryScreen extends StatefulWidget {
  const WaterHistoryScreen({super.key, required this.repository});
  final WaterRepository repository;

  @override
  State<WaterHistoryScreen> createState() => _WaterHistoryScreenState();
}

class _WaterHistoryScreenState extends State<WaterHistoryScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime.now();
  List<WaterEntry> _entries = <WaterEntry>[];
  int? _goalMl;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      final entries = await widget.repository.getEntries();
      final goal = await widget.repository.getDailyGoalMl();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _goalMl = goal;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/water/water_support_screens.dart', error);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  List<WaterEntry> _entriesFor(DateTime date) =>
      _entries.where((entry) => waterSameDay(entry.dateTime, date)).toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  int _totalFor(DateTime date) =>
      _entriesFor(date).fold<int>(0, (sum, entry) => sum + entry.amountMl);

  Future<void> _openDayDetails(DateTime date) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            WaterDayDetailsScreen(repository: widget.repository, date: date),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final offset =
        DateTime(_month.year, _month.month, 1).weekday % 7; // Sunday first
    final cellCount = ((offset + days) / 7).ceil() * 7;
    final selectedEntries = _entriesFor(_selectedDate);
    final selectedTotal = selectedEntries.fold<int>(
      0,
      (sum, entry) => sum + entry.amountMl,
    );
    final weekdays = waterWeekdayLabels(context, singleLetter: true);

    return Theme(
      data: AppTheme.of(appPalette),
      child: Scaffold(
        appBar: AppPageHeader(
          title: waterTextFor(context, 'Water History', 'سجل المياه'),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: waterBlue))
            : _failed
            ? _WaterLoadError(onRetry: _load)
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  WaterCard(
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            IconButton(
                              onPressed: () => setState(
                                () => _month = DateTime(
                                  _month.year,
                                  _month.month - 1,
                                ),
                              ),
                              tooltip: waterTextFor(
                                context,
                                'Previous month',
                                'الشهر السابق',
                              ),
                              icon: const Icon(Icons.chevron_left_rounded),
                            ),
                            Expanded(
                              child: Text(
                                waterMonthText(context, _month),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: waterText,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                final next = DateTime(
                                  _month.year,
                                  _month.month + 1,
                                );
                                if (!next.isAfter(DateTime.now())) {
                                  setState(() => _month = next);
                                }
                              },
                              tooltip: waterTextFor(
                                context,
                                'Next month',
                                'الشهر التالي',
                              ),
                              icon: Icon(
                                Icons.chevron_right_rounded,
                                color:
                                    DateTime(
                                      _month.year,
                                      _month.month + 1,
                                    ).isAfter(DateTime.now())
                                    ? waterMuted.withValues(alpha: 0.35)
                                    : waterText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: weekdays
                              .map(
                                (d) => Expanded(
                                  child: Center(
                                    child: Text(
                                      d,
                                      style: TextStyle(
                                        color: waterMuted,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 8),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: cellCount,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                mainAxisSpacing: 4,
                                crossAxisSpacing: 4,
                              ),
                          itemBuilder: (context, index) {
                            final day = index - offset + 1;
                            if (day < 1 || day > days) {
                              return const SizedBox.shrink();
                            }
                            final date = DateTime(
                              _month.year,
                              _month.month,
                              day,
                            );
                            final selected = waterSameDay(date, _selectedDate);
                            final total = _totalFor(date);
                            final now = DateTime.now();
                            final isFuture = date.isAfter(
                              DateTime(now.year, now.month, now.day),
                            );
                            return InkWell(
                              onTap: isFuture
                                  ? null
                                  : () => setState(() => _selectedDate = date),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: selected
                                      ? waterBlue
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      '$day',
                                      style: TextStyle(
                                        color: selected
                                            ? appPalette.onPrimary
                                            : (isFuture
                                                  ? waterMuted.withValues(
                                                      alpha: 0.4,
                                                    )
                                                  : waterText),
                                        fontWeight: selected
                                            ? FontWeight.w900
                                            : FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    if (total > 0)
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? appPalette.surface
                                              : waterBlue,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  WaterCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          waterDateText(context, _selectedDate),
                          style: TextStyle(
                            color: waterText,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                waterLitersText(context, selectedTotal),
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: waterBlue,
                                ),
                              ),
                            ),
                            if (_goalMl != null && _goalMl! > 0)
                              Text(
                                waterLtr(
                                  '${(selectedTotal / _goalMl! * 100).round()}%',
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: waterMuted,
                                ),
                              ),
                          ],
                        ),
                        if (_goalMl != null && _goalMl! > 0) ...<Widget>[
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: LinearProgressIndicator(
                              value: (selectedTotal / _goalMl!)
                                  .clamp(0.0, 1.0)
                                  .toDouble(),
                              minHeight: 8,
                              color: waterBlue,
                              backgroundColor: waterPaleBlue,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (selectedEntries.isEmpty)
                          Text(
                            waterTextFor(
                              context,
                              'No entries recorded for this day.',
                              'لا توجد تسجيلات في هذا اليوم.',
                            ),
                            style: TextStyle(color: waterMuted),
                          )
                        else
                          ...selectedEntries.map(
                            (entry) => WaterTile(
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const WaterEntryIcon(size: 38),
                                title: Text(
                                  waterAmountText(context, entry.amountMl),
                                  style: TextStyle(
                                    color: waterText,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  waterTimeText(context, entry.dateTime),
                                  style: TextStyle(color: waterMuted),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 6),
                        WaterPrimaryButton(
                          label: waterTextFor(
                            context,
                            'View Day Details',
                            'تفاصيل اليوم',
                          ),
                          onPressed: () => _openDayDetails(_selectedDate),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class WaterDayDetailsScreen extends StatefulWidget {
  const WaterDayDetailsScreen({
    super.key,
    required this.repository,
    required this.date,
  });
  final WaterRepository repository;
  final DateTime date;

  @override
  State<WaterDayDetailsScreen> createState() => _WaterDayDetailsScreenState();
}

class _WaterDayDetailsScreenState extends State<WaterDayDetailsScreen> {
  List<WaterEntry> _entries = <WaterEntry>[];
  int? _goalMl;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      final all = await widget.repository.getEntries();
      final goal = await widget.repository.getDailyGoalMl();
      if (!mounted) return;
      setState(() {
        _entries =
            all
                .where((entry) => waterSameDay(entry.dateTime, widget.date))
                .toList()
              ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
        _goalMl = goal;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/water/water_support_screens.dart', error);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  int get _total => _entries.fold<int>(0, (sum, entry) => sum + entry.amountMl);

  Future<void> _add() async {
    final amounts = await widget.repository.getQuickAddAmountsMl();
    if (!mounted) return;
    final amount = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WaterAddSheet(quickAddAmountsMl: amounts),
    );
    if (amount == null) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(widget.date.year, widget.date.month, widget.date.day);
    // Only today's entries take the current clock time; a past day gets midday,
    // which the user can change from the entry's edit screen.
    final stamp = day == today
        ? DateTime(day.year, day.month, day.day, now.hour, now.minute)
        : DateTime(day.year, day.month, day.day, 12);
    try {
      await widget.repository.addEntry(amountMl: amount, dateTime: stamp);
      await _load();
    } catch (error) {
      AppLog.warn('lib/screens/water/water_support_screens.dart', error);
      if (mounted) {
        showWaterInfo(
          context,
          waterTextFor(
            context,
            'Couldn’t add water. Please try again.',
            'تعذر إضافة المياه. حاول مرة أخرى.',
          ),
        );
      }
    }
  }

  Future<void> _edit(WaterEntry entry) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            WaterEditEntryScreen(repository: widget.repository, entry: entry),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.of(appPalette),
    child: Scaffold(
      appBar: AppPageHeader(
        title: waterTextFor(context, 'Day Details', 'تفاصيل اليوم'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: waterBlue))
          : _failed
          ? _WaterLoadError(onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                WaterCard(
                  child: Column(
                    children: <Widget>[
                      WaterProgressRing(
                        consumedMl: _total,
                        goalMl: _goalMl,
                        size: 190,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.check_circle_rounded,
                            color: appPalette.green,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _goalMl == null
                                  ? waterTextFor(
                                      context,
                                      'Set a goal to track progress',
                                      'حدد هدفًا لمتابعة التقدم',
                                    )
                                  : (_total >= _goalMl!
                                        ? waterTextFor(
                                            context,
                                            'Daily goal reached',
                                            'تم الوصول للهدف اليومي',
                                          )
                                        : waterTextFor(
                                            context,
                                            'Keep going at your own pace',
                                            'استمر على وتيرتك',
                                          )),
                              style: TextStyle(
                                color: waterMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                WaterSectionTitle(
                  waterTextFor(context, 'Water Log', 'سجل المياه'),
                ),
                const SizedBox(height: 8),
                WaterCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 3,
                  ),
                  child: _entries.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Text(
                            waterTextFor(
                              context,
                              'No water logged for this day.',
                              'لا توجد مياه مسجلة في هذا اليوم.',
                            ),
                            style: TextStyle(color: waterMuted),
                          ),
                        )
                      : Column(
                          children: _entries
                              .map(
                                (entry) => WaterTile(
                                  child: ListTile(
                                    onTap: () => _edit(entry),
                                    contentPadding: EdgeInsets.zero,
                                    leading: const WaterEntryIcon(size: 40),
                                    title: Text(
                                      waterAmountText(context, entry.amountMl),
                                      style: TextStyle(
                                        color: waterText,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    subtitle: Text(
                                      waterTimeText(context, entry.dateTime),
                                      style: TextStyle(color: waterMuted),
                                    ),
                                    trailing: Icon(
                                      Icons.chevron_right_rounded, // Flutter mirrors this in RTL
                                      color: waterMuted,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                ),
                const SizedBox(height: 16),
                WaterPrimaryButton(
                  label: waterTextFor(context, 'Add Water', 'إضافة مياه'),
                  icon: Icons.add_rounded,
                  onPressed: _add,
                ),
              ],
            ),
    ),
  );
}
