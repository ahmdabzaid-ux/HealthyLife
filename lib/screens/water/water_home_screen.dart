import 'package:flutter/material.dart';

import '../../models/water_entry.dart';
import '../../services/local_water_repository.dart';
import '../../services/water_repository.dart';
import '../common/day_watcher.dart';
import 'water_support_screens.dart';
import 'water_ui.dart';
import '../common/app_format.dart';
import '../../app/app_palette.dart';
import '../../app/app_theme.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

/// Main Water page. Open this screen from the existing HealthyLife dashboard.
/// It intentionally does not create a sixth global bottom-navigation tab.
class WaterHomeScreen extends StatefulWidget {
  WaterHomeScreen({super.key, WaterRepository? repository})
    : repository = repository ?? LocalWaterRepository();

  final WaterRepository repository;

  @override
  State<WaterHomeScreen> createState() => _WaterHomeScreenState();
}

class _WaterHomeScreenState extends State<WaterHomeScreen>
    with WidgetsBindingObserver {
  DateTime _selectedDate = DateTime.now();
  List<WaterEntry> _entries = <WaterEntry>[];
  List<int> _quickAddAmounts = <int>[250, 500, 1000];
  int? _goalMl;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isToday => waterSameDay(_selectedDate, DateTime.now());

  List<WaterEntry> get _dayEntries {
    final items = _entries
        .where((entry) => waterSameDay(entry.dateTime, _selectedDate))
        .toList();
    items.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return items;
  }

  int get _consumedMl =>
      _dayEntries.fold<int>(0, (sum, entry) => sum + entry.amountMl);

  // Keeps the screen on "today" when the day changes under an open app.
  late final DayWatcher _dayWatcher = DayWatcher(_handleNewDay);

  void _handleNewDay(DateTime day) {
    if (!mounted) return;
    final yesterday = DateTime(day.year, day.month, day.day - 1);
    final wasShowingToday =
        waterSameDay(_selectedDate, yesterday) ||
        waterSameDay(_selectedDate, day);
    if (!wasShowingToday) return;
    setState(() => _selectedDate = day);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
      final goal = await widget.repository.getDailyGoalMl();
      final quickAdd = await widget.repository.getQuickAddAmountsMl();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _goalMl = goal;
        _quickAddAmounts = quickAdd;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/water/water_home_screen.dart', error);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = waterTextFor(
          context,
          'Couldn’t load your water log. Please retry.',
          'تعذر تحميل سجل المياه. حاول مرة أخرى.',
        );
      });
    }
  }

  /// Moves the selected day without adding 24-hour blocks, so daylight-saving
  /// changes cannot leave the date stuck on the same day.
  Future<void> _shiftDate(int dayDelta) async {
    final next = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day + dayDelta,
    );
    final today = DateTime.now();
    if (next.isAfter(DateTime(today.year, today.month, today.day))) return;
    await _selectDate(next);
  }

  Future<void> _selectDate(DateTime date) async {
    setState(() => _selectedDate = DateTime(date.year, date.month, date.day));
    await _load();
  }

  /// Water added to a past day is stamped at midday, because the current clock
  /// time belongs to today and would show a misleading time in the log.
  DateTime _entryTimestamp() {
    if (_isToday) {
      final now = DateTime.now();
      return DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        now.hour,
        now.minute,
      );
    }
    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      12,
    );
  }

  Future<void> _addAmount(int amountMl) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final entry = await widget.repository.addEntry(
        amountMl: amountMl,
        dateTime: _entryTimestamp(),
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            waterTextFor(
              context,
              '${waterAmountText(context, amountMl)} added',
              'تمت إضافة ${waterAmountText(context, amountMl)}',
            ),
          ),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: waterTextFor(context, 'Undo', 'تراجع'),
            onPressed: () async {
              await widget.repository.deleteEntry(entry.id);
              await _load();
            },
          ),
        ),
      );
    } catch (error) {
      AppLog.warn('lib/screens/water/water_home_screen.dart', error);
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
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openAddSheet() async {
    final amount = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WaterAddSheet(quickAddAmountsMl: _quickAddAmounts),
    );
    if (amount != null) await _addAmount(amount);
  }

  Future<void> _editEntry(WaterEntry entry) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            WaterEditEntryScreen(repository: widget.repository, entry: entry),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _deleteEntry(WaterEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          waterTextFor(context, 'Delete water entry?', 'حذف تسجيل المياه؟'),
        ),
        content: Text(
          waterTextFor(
            context,
            'This entry will be removed from your water log.',
            'سيتم حذف هذا التسجيل من سجل المياه.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(waterTextFor(context, 'Cancel', 'إلغاء')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              waterTextFor(context, 'Delete', 'حذف'),
              style: TextStyle(color: appPalette.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.repository.deleteEntry(entry.id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          waterTextFor(context, 'Water entry removed', 'تم حذف التسجيل'),
        ),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: waterTextFor(context, 'Undo', 'تراجع'),
          onPressed: () async {
            await widget.repository.addEntry(
              amountMl: entry.amountMl,
              dateTime: entry.dateTime,
            );
            await _load();
          },
        ),
      ),
    );
  }

  Future<void> _openGoal() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WaterGoalScreen(
          repository: widget.repository,
          currentGoalMl: _goalMl,
        ),
      ),
    );
    if (result == true) await _load();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(today.year, today.month, today.day),
      builder: (context, child) => child!,
    );
    if (picked != null) await _selectDate(picked);
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WaterHistoryScreen(repository: widget.repository),
      ),
    );
    await _load();
  }

  Future<void> _openInsights() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            WaterWeeklyInsightsScreen(repository: widget.repository),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WaterSettingsScreen(repository: widget.repository),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    _dayWatcher.scheduleCheck();
    return Theme(
      data: AppTheme.of(appPalette),
      child: Scaffold(
        appBar: AppPageHeader(
          title: waterTextFor(context, 'Water', 'المياه'),
          subtitle: waterTextFor(
            context,
            'Stay hydrated for a healthier you',
            'اشرب مياه كفاية لصحة أفضل',
          ),
          actions: <Widget>[
            IconButton(
              tooltip: waterTextFor(context, 'History', 'السجل'),
              onPressed: _openHistory,
              icon: const Icon(Icons.calendar_month_outlined),
            ),
            IconButton(
              tooltip: waterTextFor(
                context,
                'Weekly insights',
                'الملخص الأسبوعي',
              ),
              onPressed: _openInsights,
              icon: const Icon(Icons.bar_chart_rounded),
            ),
            IconButton(
              tooltip: waterTextFor(
                context,
                'Water settings',
                'إعدادات المياه',
              ),
              onPressed: _openSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: waterBlue))
            : _error != null
            ? _ErrorState(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: _load,
                color: waterBlue,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: <Widget>[
                    _DateNavigator(
                      date: _selectedDate,
                      isToday: _isToday,
                      onPrevious: () => _shiftDate(-1),
                      onNext: _isToday ? null : () => _shiftDate(1),
                      onCalendar: _pickDate,
                      onToday: () => _selectDate(DateTime.now()),
                    ),
                    const SizedBox(height: 14),
                    WaterCard(
                      child: Column(
                        children: <Widget>[
                          WaterProgressRing(
                            consumedMl: _consumedMl,
                            goalMl: _goalMl,
                            size: 206,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: <Widget>[
                              const WaterEntryIcon(),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      waterTextFor(
                                        context,
                                        'Daily Goal',
                                        'الهدف اليومي',
                                      ),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: waterText,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _goalMl == null
                                          ? waterTextFor(
                                              context,
                                              'No goal set yet',
                                              'لم تحدد هدفًا بعد',
                                            )
                                          : waterTextFor(
                                              context,
                                              '${waterLitersText(context, _goalMl!)} per day',
                                              '${waterLitersText(context, _goalMl!)} يوميًا',
                                            ),
                                      style: TextStyle(
                                        color: waterMuted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: _openGoal,
                                child: Text(
                                  _goalMl == null
                                      ? waterTextFor(
                                          context,
                                          'Set goal',
                                          'حدد الهدف',
                                        )
                                      : waterTextFor(
                                          context,
                                          'Edit Goal',
                                          'تعديل الهدف',
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    WaterSectionTitle(
                      waterTextFor(context, 'Quick Add', 'إضافة سريعة'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        for (
                          int i = 0;
                          i < _quickAddAmounts.length;
                          i++
                        ) ...<Widget>[
                          if (i > 0) const SizedBox(width: 9),
                          Expanded(
                            child: _QuickAddButton(
                              amountMl: _quickAddAmounts[i],
                              onTap: _saving
                                  ? null
                                  : () => _addAmount(_quickAddAmounts[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 9),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _openAddSheet,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(
                        waterTextFor(context, 'Custom Amount', 'كمية مخصصة'),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: waterBlue,
                        backgroundColor: waterPaleBlue,
                        side: BorderSide.none,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    WaterSectionTitle(
                      _isToday
                          ? waterTextFor(
                              context,
                              "Today's Water Log",
                              'سجل مياه اليوم',
                            )
                          : waterTextFor(
                              context,
                              'Selected Day Water Log',
                              'سجل المياه لليوم المحدد',
                            ),
                      actionLabel: waterTextFor(context, 'See All', 'عرض الكل'),
                      onAction: _openHistory,
                    ),
                    const SizedBox(height: 6),
                    if (_dayEntries.isEmpty)
                      WaterCard(
                        child: Column(
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: waterPaleBlue,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.water_drop_outlined,
                                size: 34,
                                color: waterBlue,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              waterTextFor(
                                context,
                                'No water logged yet',
                                'لم يتم تسجيل مياه بعد',
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: waterText,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              waterTextFor(
                                context,
                                'Start tracking your water intake to see your progress.',
                                'ابدأ بتسجيل شرب المياه لمتابعة تقدمك.',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(color: waterMuted, height: 1.4),
                            ),
                            const SizedBox(height: 14),
                            WaterPrimaryButton(
                              label: waterTextFor(
                                context,
                                'Add Water',
                                'إضافة مياه',
                              ),
                              icon: Icons.add_rounded,
                              onPressed: _openAddSheet,
                            ),
                          ],
                        ),
                      )
                    else
                      WaterCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 4,
                        ),
                        child: Column(
                          children: <Widget>[
                            for (
                              int i = 0;
                              i < _dayEntries.length;
                              i++
                            ) ...<Widget>[
                              if (i > 0) Divider(height: 1, color: waterLine),
                              _WaterEntryRow(
                                entry: _dayEntries[i],
                                onTap: () => _editEntry(_dayEntries[i]),
                                onDelete: () => _deleteEntry(_dayEntries[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    if (!_isToday)
                      OutlinedButton.icon(
                        onPressed: () => _selectDate(DateTime.now()),
                        icon: const Icon(Icons.today_rounded),
                        label: Text(
                          waterTextFor(
                            context,
                            'Back to Today',
                            'العودة لليوم',
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: waterBlue,
                          minimumSize: const Size.fromHeight(46),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _DateNavigator extends StatelessWidget {
  const _DateNavigator({
    required this.date,
    required this.isToday,
    required this.onPrevious,
    required this.onNext,
    required this.onCalendar,
    required this.onToday,
  });
  final DateTime date;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onCalendar;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final bool arabic = waterIsArabic(context);
    return Row(
      children: <Widget>[
        IconButton.filledTonal(
          onPressed: onPrevious,
          tooltip: waterTextFor(context, 'Previous day', 'اليوم السابق'),
          icon: const Icon(Icons.chevron_left_rounded),
          style: IconButton.styleFrom(
            backgroundColor: appPalette.surface,
            foregroundColor: waterText,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: InkWell(
            onTap: onCalendar,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: appPalette.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: waterLine),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: waterBlue,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      isToday
                          ? waterTextFor(
                              context,
                              'Today, ${waterDateText(context, date)}',
                              'اليوم، ${waterDateText(context, date)}',
                            )
                          : waterDateText(context, date),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: waterText,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton.filledTonal(
          onPressed: onNext,
          tooltip: waterTextFor(context, 'Next day', 'اليوم التالي'),
          icon: Icon(
            arabic ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
          ),
          style: IconButton.styleFrom(
            backgroundColor: appPalette.surface,
            foregroundColor: onNext == null
                ? waterMuted.withValues(alpha: 0.5)
                : waterText,
          ),
        ),
        if (!isToday)
          IconButton(
            tooltip: waterTextFor(context, 'Back to today', 'العودة لليوم'),
            onPressed: onToday,
            icon: Icon(Icons.today_outlined, color: waterBlue),
          ),
      ],
    );
  }
}

class _QuickAddButton extends StatelessWidget {
  const _QuickAddButton({required this.amountMl, required this.onTap});
  final int amountMl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: appPalette.surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 84,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: waterLine),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.water_drop_outlined, color: waterBlue, size: 24),
            const SizedBox(height: 7),
            Text(
              waterAmountText(context, amountMl),
              style: TextStyle(
                color: waterBlue,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WaterEntryRow extends StatelessWidget {
  const _WaterEntryRow({
    required this.entry,
    required this.onTap,
    required this.onDelete,
  });
  final WaterEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => WaterTile(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 1),
      leading: const WaterEntryIcon(size: 40),
      title: Text(
        waterAmountText(context, entry.amountMl),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: waterText,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        waterTimeText(context, entry.dateTime),
        style: TextStyle(color: waterMuted, fontSize: 13),
      ),
      onTap: onTap,
      trailing: IconButton(
        tooltip: waterTextFor(context, 'Delete entry', 'حذف التسجيل'),
        onPressed: onDelete,
        icon: Icon(Icons.delete_outline_rounded, size: 21, color: waterMuted),
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.cloud_off_outlined, size: 48, color: waterMuted),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: waterText),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(appRetryLabel(context))),
        ],
      ),
    ),
  );
}
