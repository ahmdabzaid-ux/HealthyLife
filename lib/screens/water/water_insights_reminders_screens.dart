part of 'water_support_screens.dart';

class WaterWeeklyInsightsScreen extends StatefulWidget {
  const WaterWeeklyInsightsScreen({super.key, required this.repository});
  final WaterRepository repository;

  @override
  State<WaterWeeklyInsightsScreen> createState() =>
      _WaterWeeklyInsightsScreenState();
}

class _WaterWeeklyInsightsScreenState extends State<WaterWeeklyInsightsScreen> {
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

  List<int> get _dailyTotals {
    final now = DateTime.now();
    return List<int>.generate(7, (index) {
      final day = DateTime(now.year, now.month, now.day - (6 - index));
      return _entries
          .where((entry) => waterSameDay(entry.dateTime, day))
          .fold<int>(0, (sum, entry) => sum + entry.amountMl);
    });
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final totals = _dailyTotals;
    final loggedDays = totals.where((value) => value > 0).length;
    final loggedTotal = totals.fold<int>(0, (sum, value) => sum + value);
    // Averaging over the days that have records, not over all seven, so a day
    // with nothing logged does not read as "drank nothing".
    final average = loggedDays == 0 ? 0 : loggedTotal ~/ loggedDays;
    final daysOnTrack = _goalMl == null || _goalMl! <= 0
        ? null
        : totals.where((total) => total >= _goalMl!).length;
    final maxValue = <int>[
      ...totals,
      if (_goalMl != null && _goalMl! > 0) _goalMl!,
    ].fold<int>(1000, (a, b) => a > b ? a : b);
    final labels = waterWeekdayLabels(context);

    return Theme(
      data: AppTheme.of(appPalette),
      child: Scaffold(
        appBar: AppPageHeader(title: tr(context, 'weeklyInsights2')),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: waterBlue))
            : _failed
            ? _WaterLoadError(onRetry: _load)
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Text(
                    tr(context, 'yourLast7Days'),
                    style: TextStyle(color: waterMuted),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _InsightMetric(
                          icon: Icons.water_drop_rounded,
                          title: loggedDays == 0
                              ? waterLtr('—')
                              : waterLitersText(context, average),
                          subtitle: tr(context, 'dailyAverage'),
                          color: waterBlue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _InsightMetric(
                          icon: Icons.flag_rounded,
                          title: daysOnTrack == null
                              ? waterLtr('— / 7')
                              : waterLtr('$daysOnTrack / 7'),
                          subtitle: tr(context, 'daysOnGoal'),
                          color: appPalette.green,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 2, right: 2),
                    child: Text(
                      loggedDays == 0
                          ? tr(context, 'logWaterOnADayToSeeAnAverage')
                          : trArgs(
                              context,
                              'theAverageUsesTheDaysYouLogged',
                              <String>[
                                '$loggedDays',
                                loggedDays == 1
                                    ? tr(context, 'day')
                                    : tr(context, 'days'),
                              ],
                            ),
                      style: TextStyle(
                        color: waterMuted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  WaterCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          tr(context, 'dailyIntake'),
                          style: TextStyle(
                            color: waterText,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          // Tall enough for the value label and the day
                          // label at 13px above the tallest bar.
                          height: 180,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List<Widget>.generate(7, (index) {
                              final total = totals[index];
                              final height = total == 0
                                  ? 5.0
                                  : (total / maxValue * 125)
                                        .clamp(5.0, 125.0)
                                        .toDouble();
                              final now = DateTime.now();
                              // The bar at index 0 is six days ago, so the
                              // label comes from that bar's own date.
                              final weekdayIndex =
                                  DateTime(
                                    now.year,
                                    now.month,
                                    now.day - (6 - index),
                                  ).weekday %
                                  7;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: <Widget>[
                                      Text(
                                        total == 0
                                            ? '—'
                                            : waterLtr(_barLabel(total)),
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: waterMuted,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Container(
                                        height: height,
                                        decoration: BoxDecoration(
                                          color:
                                              total >= (_goalMl ?? 1) &&
                                                  _goalMl != null
                                              ? waterBlue
                                              : appPalette.tintBlue,
                                          borderRadius: BorderRadius.circular(
                                            9,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        labels[weekdayIndex],
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: waterMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        if (_goalMl != null) ...<Widget>[
                          const SizedBox(height: 10),
                          Divider(color: waterLine),
                          Row(
                            children: <Widget>[
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: waterBlue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                trArgs(
                                  context,
                                  'dailyGoalWaterliterstextContextGoalml',
                                  <String>[
                                    (waterLitersText(context, _goalMl!)),
                                  ],
                                ),
                                style: TextStyle(
                                  color: waterMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  WaterCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          tr(context, 'last7Days'),
                          style: TextStyle(
                            color: waterText,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SummaryRow(
                          label: tr(context, 'totalIntake'),
                          value: waterLitersText(
                            context,
                            totals.fold<int>(0, (sum, value) => sum + value),
                          ),
                          icon: Icons.water_drop_outlined,
                        ),
                        Divider(color: waterLine),
                        _SummaryRow(
                          label: tr(context, 'highestDay'),
                          value: waterLitersText(
                            context,
                            totals.fold<int>(0, (a, b) => a > b ? a : b),
                          ),
                          icon: Icons.trending_up_rounded,
                        ),
                        if (totals.every((value) => value == 0))
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              tr(
                                context,
                                'logWaterForAFewDaysToSeeYourTrendsHere',
                              ),
                              style: TextStyle(color: waterMuted),
                            ),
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

class WaterRemindersScreen extends StatefulWidget {
  const WaterRemindersScreen({super.key, required this.repository});
  final WaterRepository repository;

  @override
  State<WaterRemindersScreen> createState() => _WaterRemindersScreenState();
}

class _WaterRemindersScreenState extends State<WaterRemindersScreen> {
  bool _enabled = false;
  bool _generalEnabled = true;
  List<String> _times = <String>['09:00', '13:00', '18:00'];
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
      final enabled = await widget.repository.getRemindersEnabled();
      final times = await widget.repository.getReminderTimes();
      final preferences = await NotificationPreferences.load();
      if (!mounted) return;
      setState(() {
        _enabled = enabled;
        _times = times;
        _generalEnabled = preferences.generalEnabled;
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

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  String _storeTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<void> _toggle(bool value) async {
    // Turning reminders on only means something if the system will deliver
    // them: general notifications must be on and the permission must be
    // granted. Otherwise the switch would promise reminders that never arrive.
    if (value) {
      final preferences = await NotificationPreferences.load();
      if (!mounted) return;
      setState(() => _generalEnabled = preferences.generalEnabled);
      if (!preferences.generalEnabled) {
        showWaterInfo(
          context,
          tr(
            context,
            'generalNotificationsAreOffSoWaterRemindersStayPausedTurnThemOnFromSettingsNotifications',
          ),
        );
        return;
      }
      final granted = await ReminderScheduler.instance.requestPermission();
      if (!granted) {
        if (!mounted) return;
        showWaterInfo(
          context,
          tr(
            context,
            'notificationsAreTurnedOffForThisAppInTheSystemSettingsSoRemindersCannotArriveAllowThemForHealthylifeAndTryAgain',
          ),
        );
        return;
      }
    }
    setState(() => _enabled = value);
    await widget.repository.setRemindersEnabled(value);
    await ReminderCoordinator.sync(waterRepository: widget.repository);
    if (mounted && value) {
      showWaterInfo(
        context,
        tr(context, 'waterRemindersAreOnYouWillGetOneAtEachTimeBelow'),
      );
    }
  }

  Future<void> _editTime(int index) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _parseTime(_times[index]),
      builder: (context, child) => child!,
    );
    if (selected == null) return;
    final value = _storeTime(selected);
    // Two identical times would schedule the same reminder twice.
    final unchanged = _times[index] == value;
    final alreadyUsed = _times.contains(value);
    if (!unchanged && alreadyUsed) {
      if (mounted) {
        showWaterInfo(context, tr(context, 'thatReminderTimeAlreadyExists'));
      }
      return;
    }
    final updated = List<String>.from(_times)..[index] = value;
    updated.sort();
    setState(() => _times = updated);
    await widget.repository.setReminderTimes(_times);
    await ReminderCoordinator.sync(waterRepository: widget.repository);
  }

  Future<void> _addTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 15, minute: 0),
      builder: (context, child) => child!,
    );
    if (selected == null) return;
    final value = _storeTime(selected);
    if (_times.contains(value)) {
      if (mounted) {
        showWaterInfo(context, tr(context, 'thatReminderTimeAlreadyExists'));
      }
      return;
    }
    final updated = <String>[..._times, value]..sort();
    setState(() => _times = updated);
    await widget.repository.setReminderTimes(_times);
    await ReminderCoordinator.sync(waterRepository: widget.repository);
  }

  Future<void> _removeTime(int index) async {
    final confirmed = await appConfirm(
      context,
      title: tr(context, 'removeThisReminder'),
      message: tr(context, 'waterRemindersWillStopAtThisTime'),
      confirmLabel: tr(context, 'remove'),
    );
    if (!confirmed) return;
    final updated = List<String>.from(_times)..removeAt(index);
    setState(() => _times = updated);
    await widget.repository.setReminderTimes(_times);
    await ReminderCoordinator.sync(waterRepository: widget.repository);
  }

  String _displayTime(String value) {
    final parsed = _parseTime(value);
    final now = DateTime.now();
    return waterTimeText(
      context,
      DateTime(now.year, now.month, now.day, parsed.hour, parsed.minute),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.of(appPalette),
    child: Scaffold(
      appBar: AppPageHeader(title: tr(context, 'waterReminders2')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: waterBlue))
          : _failed
          ? _WaterLoadError(onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                WaterCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 7,
                  ),
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      tr(context, 'enableReminders'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: waterText,
                      ),
                    ),
                    subtitle: Text(
                      !_generalEnabled
                          ? tr(context, 'pausedUntilGeneralNotificationsAreOn')
                          : tr(context, 'chooseTimesThatWorkForYourDay'),
                      style: TextStyle(color: waterMuted, fontSize: 13),
                    ),
                    activeThumbColor: waterBlue,
                    value: _enabled,
                    onChanged: _toggle,
                  ),
                ),
                const SizedBox(height: 18),
                WaterSectionTitle(tr(context, 'reminderTimes')),
                const SizedBox(height: 8),
                WaterCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Column(
                    children: <Widget>[
                      if (_times.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            tr(context, 'noReminderTimesAdded'),
                            style: TextStyle(color: waterMuted),
                          ),
                        ),
                      for (int i = 0; i < _times.length; i++) ...<Widget>[
                        if (i > 0) Divider(height: 1, color: waterLine),
                        WaterTile(
                          child: ListTile(
                            enabled: _enabled,
                            onTap: _enabled ? () => _editTime(i) : null,
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: waterPaleBlue,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.access_time_rounded,
                                color: waterBlue,
                              ),
                            ),
                            title: Text(
                              _displayTime(_times[i]),
                              style: TextStyle(
                                color: waterText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              tr(context, 'reminderTime'),
                              style: TextStyle(color: waterMuted, fontSize: 13),
                            ),
                            trailing: IconButton(
                              tooltip: tr(context, 'removeReminder'),
                              onPressed: _enabled ? () => _removeTime(i) : null,
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ),
                        ),
                      ],
                      TextButton.icon(
                        onPressed: _enabled ? _addTime : null,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(tr(context, 'addReminderTime')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                WaterInfoBox(
                  text: tr(
                    context,
                    'remindersAreScheduledOnYourDeviceYouCanChangeTheSameSwitchFromSettingsNotifications',
                  ),
                  lineHeight: 1.45,
                ),
              ],
            ),
    ),
  );
}
