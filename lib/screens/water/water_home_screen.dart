import 'package:flutter/material.dart';

import '../../models/water_entry.dart';
import '../../services/local_water_repository.dart';
import '../../services/water_repository.dart';
import 'water_support_screens.dart';
import 'water_ui.dart';

/// Main Water page. Open this screen from the existing HealthyLife dashboard.
/// It intentionally does not create a sixth global bottom-navigation tab.
class WaterHomeScreen extends StatefulWidget {
  WaterHomeScreen({super.key, WaterRepository? repository})
      : repository = repository ?? LocalWaterRepository();

  final WaterRepository repository;

  @override
  State<WaterHomeScreen> createState() => _WaterHomeScreenState();
}

class _WaterHomeScreenState extends State<WaterHomeScreen> {
  DateTime _selectedDate = DateTime.now();
  List<WaterEntry> _entries = <WaterEntry>[];
  List<int> _quickAddAmounts = <int>[250, 500, 1000];
  int? _goalMl;
  bool _loading = true;
  String? _error;

  bool get _isToday => waterSameDay(_selectedDate, DateTime.now());

  List<WaterEntry> get _dayEntries {
    final items = _entries.where((entry) => waterSameDay(entry.dateTime, _selectedDate)).toList();
    items.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return items;
  }

  int get _consumedMl => _dayEntries.fold<int>(0, (sum, entry) => sum + entry.amountMl);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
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
    } catch (_) {
      if (!mounted) return;
      setState(() { _loading = false; _error = 'Couldn’t load your water log. Please retry.'; });
    }
  }

  Future<void> _selectDate(DateTime date) async {
    setState(() => _selectedDate = DateTime(date.year, date.month, date.day));
    await _load();
  }

  DateTime _dateWithCurrentTime() {
    final now = DateTime.now();
    return DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, now.hour, now.minute);
  }

  Future<void> _addAmount(int amountMl) async {
    try {
      final entry = await widget.repository.addEntry(amountMl: amountMl, dateTime: _dateWithCurrentTime());
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${waterFormatAmount(amountMl)} added'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await widget.repository.deleteEntry(entry.id);
              await _load();
            },
          ),
        ),
      );
    } catch (_) {
      if (mounted) showWaterInfo(context, 'Couldn’t add water. Please try again.');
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
      MaterialPageRoute<bool>(builder: (_) => WaterEditEntryScreen(repository: widget.repository, entry: entry)),
    );
    if (changed == true) await _load();
  }

  Future<void> _deleteEntry(WaterEntry entry) async {
    await widget.repository.deleteEntry(entry.id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Water entry removed'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await widget.repository.addEntry(amountMl: entry.amountMl, dateTime: entry.dateTime);
            await _load();
          },
        ),
      ),
    );
  }

  Future<void> _openGoal() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => WaterGoalScreen(repository: widget.repository, currentGoalMl: _goalMl)),
    );
    if (result == true) await _load();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(data: waterTheme(), child: child!),
    );
    if (picked != null) await _selectDate(picked);
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => WaterHistoryScreen(repository: widget.repository)),
    );
    await _load();
  }

  Future<void> _openInsights() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => WaterWeeklyInsightsScreen(repository: widget.repository)),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => WaterSettingsScreen(repository: widget.repository)),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: waterTheme(),
      child: Scaffold(
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Water'),
              SizedBox(height: 2),
              Text('Stay hydrated for a healthier you', style: TextStyle(color: waterMuted, fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
          actions: <Widget>[
            IconButton(tooltip: 'History', onPressed: _openHistory, icon: const Icon(Icons.calendar_month_outlined)),
            IconButton(tooltip: 'Weekly insights', onPressed: _openInsights, icon: const Icon(Icons.bar_chart_rounded)),
            IconButton(tooltip: 'Water settings', onPressed: _openSettings, icon: const Icon(Icons.settings_outlined)),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: waterBlue))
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
                          onPrevious: () => _selectDate(_selectedDate.subtract(const Duration(days: 1))),
                          onNext: _isToday ? null : () => _selectDate(_selectedDate.add(const Duration(days: 1))),
                          onCalendar: _pickDate,
                          onToday: () => _selectDate(DateTime.now()),
                        ),
                        const SizedBox(height: 14),
                        WaterCard(
                          child: Column(
                            children: <Widget>[
                              WaterProgressRing(consumedMl: _consumedMl, goalMl: _goalMl, size: 206),
                              const SizedBox(height: 14),
                              Row(
                                children: <Widget>[
                                  const WaterEntryIcon(),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        const Text('Daily Goal', style: TextStyle(fontWeight: FontWeight.w800, color: waterText)),
                                        const SizedBox(height: 3),
                                        Text(_goalMl == null ? 'No goal set yet' : '${waterFormatLiters(_goalMl!)} L per day', style: const TextStyle(color: waterMuted, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                  TextButton(onPressed: _openGoal, child: Text(_goalMl == null ? 'Set goal' : 'Edit Goal')),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const WaterSectionTitle('Quick Add'),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            for (int i = 0; i < _quickAddAmounts.length; i++) ...<Widget>[
                              if (i > 0) const SizedBox(width: 9),
                              Expanded(child: _QuickAddButton(amountMl: _quickAddAmounts[i], onTap: () => _addAmount(_quickAddAmounts[i]))),
                            ],
                          ],
                        ),
                        const SizedBox(height: 9),
                        OutlinedButton.icon(
                          onPressed: _openAddSheet,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Custom Amount'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: waterBlue,
                            backgroundColor: waterPaleBlue,
                            side: BorderSide.none,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        const SizedBox(height: 20),
                        WaterSectionTitle("${_isToday ? "Today's" : 'Selected Day'} Water Log", actionLabel: 'See All', onAction: _openHistory),
                        const SizedBox(height: 6),
                        if (_dayEntries.isEmpty)
                          WaterCard(
                            child: Column(
                              children: <Widget>[
                                Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: const BoxDecoration(color: waterPaleBlue, shape: BoxShape.circle),
                                  child: const Icon(Icons.water_drop_outlined, size: 34, color: waterBlue),
                                ),
                                const SizedBox(height: 12),
                                const Text('No water logged yet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: waterText)),
                                const SizedBox(height: 5),
                                const Text('Start tracking your water intake to see your progress.', textAlign: TextAlign.center, style: TextStyle(color: waterMuted, height: 1.4)),
                                const SizedBox(height: 14),
                                WaterPrimaryButton(label: 'Add Water', icon: Icons.add_rounded, onPressed: _openAddSheet),
                              ],
                            ),
                          )
                        else
                          WaterCard(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
                            child: Column(
                              children: <Widget>[
                                for (int i = 0; i < _dayEntries.length; i++) ...<Widget>[
                                  if (i > 0) const Divider(height: 1, color: waterLine),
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
                            label: const Text('Back to Today'),
                            style: OutlinedButton.styleFrom(foregroundColor: waterBlue, minimumSize: const Size.fromHeight(46)),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _DateNavigator extends StatelessWidget {
  const _DateNavigator({required this.date, required this.isToday, required this.onPrevious, required this.onNext, required this.onCalendar, required this.onToday});
  final DateTime date;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onCalendar;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) => Row(
        children: <Widget>[
          IconButton.filledTonal(onPressed: onPrevious, icon: const Icon(Icons.chevron_left_rounded), style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: waterText)),
          const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              onTap: onCalendar,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: waterLine)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(Icons.calendar_month_outlined, size: 18, color: waterBlue),
                    const SizedBox(width: 8),
                    Flexible(child: Text(isToday ? 'Today, ${waterFormatDate(date)}' : waterFormatDate(date), overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: waterText, fontSize: 12.5))),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(onPressed: onNext, icon: const Icon(Icons.chevron_right_rounded), style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: onNext == null ? waterMuted.withValues(alpha: 0.5) : waterText)),
          if (!isToday) IconButton(tooltip: 'Back to today', onPressed: onToday, icon: const Icon(Icons.today_outlined, color: waterBlue)),
        ],
      );
}

class _QuickAddButton extends StatelessWidget {
  const _QuickAddButton({required this.amountMl, required this.onTap});
  final int amountMl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 84,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: waterLine)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.water_drop_outlined, color: waterBlue, size: 24),
                const SizedBox(height: 7),
                Text(waterFormatAmount(amountMl), style: const TextStyle(color: waterBlue, fontWeight: FontWeight.w800, fontSize: 13)),
              ],
            ),
          ),
        ),
      );
}

class _WaterEntryRow extends StatelessWidget {
  const _WaterEntryRow({required this.entry, required this.onTap, required this.onDelete});
  final WaterEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 1),
        leading: const WaterEntryIcon(size: 40),
        title: Text(waterFormatAmount(entry.amountMl), style: const TextStyle(fontWeight: FontWeight.w800, color: waterText, fontSize: 14)),
        subtitle: Text(waterFormatTime(entry.dateTime), style: const TextStyle(color: waterMuted, fontSize: 12)),
        onTap: onTap,
        trailing: IconButton(tooltip: 'Delete entry', onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded, size: 21, color: waterMuted)),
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
              const Icon(Icons.cloud_off_outlined, size: 48, color: waterMuted),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: waterText)),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      );
}
