import 'package:flutter/material.dart';

import '../../models/water_entry.dart';
import '../../services/water_repository.dart';
import 'water_ui.dart';

class WaterAddSheet extends StatefulWidget {
  const WaterAddSheet({super.key, required this.quickAddAmountsMl, this.date});

  final List<int> quickAddAmountsMl;
  final DateTime? date;

  @override
  State<WaterAddSheet> createState() => _WaterAddSheetState();
}

class _WaterAddSheetState extends State<WaterAddSheet> {
  int? _selectedAmount;
  final TextEditingController _customController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.quickAddAmountsMl.isNotEmpty) _selectedAmount = widget.quickAddAmountsMl.first;
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _add() {
    final customText = _customController.text.trim();
    final custom = customText.isEmpty ? null : int.tryParse(customText);
    if (customText.isNotEmpty && (custom == null || custom <= 0 || custom > 10000)) {
      showWaterInfo(context, 'Enter a custom amount between 1 and 10,000 ml.');
      return;
    }
    final amount = custom ?? _selectedAmount;
    if (amount == null || amount <= 0) {
      showWaterInfo(context, 'Choose a valid amount in millilitres.');
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: waterLine, borderRadius: BorderRadius.circular(9)))),
                Row(
                  children: <Widget>[
                    const Expanded(child: Text('Add Water', style: TextStyle(color: waterText, fontSize: 20, fontWeight: FontWeight.w800))),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                  ],
                ),
                const Text('Choose a quick amount or enter your own.', style: TextStyle(color: waterMuted)),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: widget.quickAddAmountsMl.map((amount) {
                    final selected = _selectedAmount == amount && _customController.text.isEmpty;
                    return SizedBox(
                      width: (MediaQuery.of(context).size.width - 58) / 3,
                      child: InkWell(
                        onTap: () => setState(() { _selectedAmount = amount; _customController.clear(); }),
                        borderRadius: BorderRadius.circular(15),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 5),
                          decoration: BoxDecoration(
                            color: selected ? waterBlue : waterPaleBlue,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: selected ? waterBlue : waterLine),
                          ),
                          child: Column(
                            children: <Widget>[
                              Icon(Icons.water_drop_outlined, color: selected ? Colors.white : waterBlue, size: 24),
                              const SizedBox(height: 7),
                              Text(waterFormatAmount(amount), style: TextStyle(color: selected ? Colors.white : waterText, fontWeight: FontWeight.w800, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text('Custom Amount', style: TextStyle(fontWeight: FontWeight.w800, color: waterText)),
                const SizedBox(height: 8),
                TextField(
                  controller: _customController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Enter amount in ml',
                    suffixText: 'ml',
                    prefixIcon: Icon(Icons.water_drop_outlined, color: waterBlue),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                WaterPrimaryButton(label: 'Add Water', icon: Icons.add_rounded, onPressed: _add),
              ],
            ),
          ),
        ),
      );
}

class WaterEditEntryScreen extends StatefulWidget {
  const WaterEditEntryScreen({super.key, required this.repository, required this.entry});
  final WaterRepository repository;
  final WaterEntry entry;

  @override
  State<WaterEditEntryScreen> createState() => _WaterEditEntryScreenState();
}

class _WaterEditEntryScreenState extends State<WaterEditEntryScreen> {
  late final TextEditingController _amountController;
  late DateTime _date;
  late TimeOfDay _time;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: '${widget.entry.amountMl}');
    _date = widget.entry.dateTime;
    _time = TimeOfDay.fromDateTime(widget.entry.dateTime);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(data: waterTheme(), child: child!),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time, builder: (context, child) => Theme(data: waterTheme(), child: child!));
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0 || amount > 10000) {
      showWaterInfo(context, 'Enter an amount between 1 and 10,000 ml.');
      return;
    }
    setState(() => _saving = true);
    try {
      final updatedDate = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
      await widget.repository.updateEntry(widget.entry.copyWith(amountMl: amount, dateTime: updatedDate));
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) showWaterInfo(context, 'Couldn’t save this entry. Please retry.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete water entry?'),
        content: const Text('This entry will be removed from your water log.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.repository.deleteEntry(widget.entry.id);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: waterTheme(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Edit Water Entry'), actions: <Widget>[IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded), tooltip: 'Delete entry')]),
          body: ListView(
            padding: const EdgeInsets.all(18),
            children: <Widget>[
              const SizedBox(height: 14),
              const Center(child: Icon(Icons.local_drink_outlined, size: 76, color: waterBlue)),
              const SizedBox(height: 24),
              const Text('Amount', style: TextStyle(color: waterText, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              TextField(controller: _amountController, keyboardType: TextInputType.number, decoration: const InputDecoration(suffixText: 'ml', prefixIcon: Icon(Icons.water_drop_outlined, color: waterBlue))),
              const SizedBox(height: 22),
              const Text('Date', style: TextStyle(color: waterText, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              _PickerTile(icon: Icons.calendar_month_outlined, label: waterFormatDate(_date), onTap: _pickDate),
              const SizedBox(height: 18),
              const Text('Time', style: TextStyle(color: waterText, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              _PickerTile(icon: Icons.access_time_rounded, label: _time.format(context), onTap: _pickTime),
              const SizedBox(height: 28),
              WaterPrimaryButton(label: _saving ? 'Saving…' : 'Save Changes', onPressed: _saving ? null : _save),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                label: const Text('Delete Entry', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), side: const BorderSide(color: Color(0xFFF3D1D1)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
              ),
            ],
          ),
        ),
      );
}

class WaterGoalScreen extends StatefulWidget {
  const WaterGoalScreen({super.key, required this.repository, required this.currentGoalMl});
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

  void _adjust(int amount) => setState(() => _goalMl = (_goalMl + amount).clamp(0, 10000).toInt());

  Future<void> _save() async {
    if (_goalMl < 250) {
      showWaterInfo(context, 'Choose a daily goal of at least 250 ml.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.repository.setDailyGoalMl(_goalMl);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) showWaterInfo(context, 'Couldn’t save your goal. Please retry.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: waterTheme(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Daily Water Goal')),
          body: ListView(
            padding: const EdgeInsets.all(18),
            children: <Widget>[
              const SizedBox(height: 18),
              const Icon(Icons.water_drop_rounded, size: 70, color: waterBlue),
              const SizedBox(height: 10),
              const Text('Set a goal that works for you', textAlign: TextAlign.center, style: TextStyle(color: waterMuted)),
              const SizedBox(height: 26),
              WaterCard(
                child: Column(
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        IconButton.filledTonal(onPressed: () => _adjust(-250), icon: const Icon(Icons.remove_rounded)),
                        const SizedBox(width: 16),
                        Column(
                          children: <Widget>[
                            Text(_goalMl == 0 ? 'Not set' : '${waterFormatLiters(_goalMl)} L', style: const TextStyle(fontSize: 30, color: waterBlue, fontWeight: FontWeight.w900)),
                            const Text('per day', style: TextStyle(color: waterMuted)),
                          ],
                        ),
                        const SizedBox(width: 16),
                        IconButton.filledTonal(onPressed: () => _adjust(250), icon: const Icon(Icons.add_rounded)),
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
                          label: Text('${waterFormatLiters(amount)} L'),
                          selected: selected,
                          onSelected: (_) => setState(() => _goalMl = amount),
                          selectedColor: waterBlue,
                          labelStyle: TextStyle(color: selected ? Colors.white : waterText, fontWeight: FontWeight.w700),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: waterPaleBlue, borderRadius: BorderRadius.circular(16)),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.info_outline_rounded, color: waterBlue),
                    SizedBox(width: 10),
                    Expanded(child: Text('Hydration needs vary by person, activity, climate, and health. This is a personal tracking target, not medical advice.', style: TextStyle(color: waterText, height: 1.4, fontSize: 13))),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              WaterPrimaryButton(label: _saving ? 'Saving…' : 'Save Goal', onPressed: _saving ? null : _save),
              if (widget.currentGoalMl != null) ...<Widget>[
                const SizedBox(height: 8),
                TextButton(onPressed: () async { await widget.repository.setDailyGoalMl(null); if (context.mounted) Navigator.pop(context, true); }, child: const Text('Remove daily goal', style: TextStyle(color: waterMuted))),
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

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final entries = await widget.repository.getEntries();
    final goal = await widget.repository.getDailyGoalMl();
    if (!mounted) return;
    setState(() { _entries = entries; _goalMl = goal; _loading = false; });
  }

  List<WaterEntry> _entriesFor(DateTime date) => _entries.where((entry) => waterSameDay(entry.dateTime, date)).toList()..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  int _totalFor(DateTime date) => _entriesFor(date).fold<int>(0, (sum, entry) => sum + entry.amountMl);

  Future<void> _openDayDetails(DateTime date) async {
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => WaterDayDetailsScreen(repository: widget.repository, date: date)));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final offset = DateTime(_month.year, _month.month, 1).weekday % 7; // Sunday first
    final cellCount = ((offset + days) / 7).ceil() * 7;
    final selectedEntries = _entriesFor(_selectedDate);
    final selectedTotal = selectedEntries.fold<int>(0, (sum, entry) => sum + entry.amountMl);
    const weekdays = <String>['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return Theme(
      data: waterTheme(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Water History')),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: waterBlue))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  WaterCard(
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)), icon: const Icon(Icons.chevron_left_rounded)),
                            Expanded(child: Text('${_month.year} - ${_month.month.toString().padLeft(2, '0')}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: waterText))),
                            IconButton(onPressed: () { final next = DateTime(_month.year, _month.month + 1); if (!next.isAfter(DateTime.now())) setState(() => _month = next); }, icon: Icon(Icons.chevron_right_rounded, color: DateTime(_month.year, _month.month + 1).isAfter(DateTime.now()) ? waterMuted.withValues(alpha: 0.35) : waterText)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(children: weekdays.map((d) => Expanded(child: Center(child: Text(d, style: const TextStyle(color: waterMuted, fontWeight: FontWeight.w700))))).toList()),
                        const SizedBox(height: 8),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: cellCount,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
                          itemBuilder: (context, index) {
                            final day = index - offset + 1;
                            if (day < 1 || day > days) return const SizedBox.shrink();
                            final date = DateTime(_month.year, _month.month, day);
                            final selected = waterSameDay(date, _selectedDate);
                            final total = _totalFor(date);
                            final isFuture = date.isAfter(DateTime.now());
                            return InkWell(
                              onTap: isFuture ? null : () => setState(() => _selectedDate = date),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                decoration: BoxDecoration(color: selected ? waterBlue : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    Text('$day', style: TextStyle(color: selected ? Colors.white : (isFuture ? waterMuted.withValues(alpha: 0.4) : waterText), fontWeight: selected ? FontWeight.w900 : FontWeight.w600)),
                                    const SizedBox(height: 3),
                                    if (total > 0) Container(width: 5, height: 5, decoration: BoxDecoration(color: selected ? Colors.white : waterBlue, shape: BoxShape.circle)),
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
                        Text(waterFormatDate(_selectedDate), style: const TextStyle(color: waterText, fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            Expanded(child: Text('${waterFormatLiters(selectedTotal)} L', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: waterBlue))),
                            if (_goalMl != null) Text('${(selectedTotal / _goalMl! * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800, color: waterMuted)),
                          ],
                        ),
                        if (_goalMl != null) ...<Widget>[
                          const SizedBox(height: 6),
                          ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: (selectedTotal / _goalMl!).clamp(0.0, 1.0).toDouble(), minHeight: 8, color: waterBlue, backgroundColor: waterPaleBlue)),
                        ],
                        const SizedBox(height: 12),
                        if (selectedEntries.isEmpty)
                          const Text('No entries recorded for this day.', style: TextStyle(color: waterMuted))
                        else
                          ...selectedEntries.map((entry) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const WaterEntryIcon(size: 38),
                                title: Text(waterFormatAmount(entry.amountMl), style: const TextStyle(color: waterText, fontWeight: FontWeight.w800)),
                                subtitle: Text(waterFormatTime(entry.dateTime), style: const TextStyle(color: waterMuted)),
                              )),
                        const SizedBox(height: 6),
                        WaterPrimaryButton(label: 'View Day Details', onPressed: () => _openDayDetails(_selectedDate)),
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
  const WaterDayDetailsScreen({super.key, required this.repository, required this.date});
  final WaterRepository repository;
  final DateTime date;

  @override
  State<WaterDayDetailsScreen> createState() => _WaterDayDetailsScreenState();
}

class _WaterDayDetailsScreenState extends State<WaterDayDetailsScreen> {
  List<WaterEntry> _entries = <WaterEntry>[];
  int? _goalMl;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final all = await widget.repository.getEntries();
    final goal = await widget.repository.getDailyGoalMl();
    if (!mounted) return;
    setState(() {
      _entries = all.where((entry) => waterSameDay(entry.dateTime, widget.date)).toList()..sort((a, b) => b.dateTime.compareTo(a.dateTime));
      _goalMl = goal;
      _loading = false;
    });
  }

  int get _total => _entries.fold<int>(0, (sum, entry) => sum + entry.amountMl);

  Future<void> _add() async {
    final amounts = await widget.repository.getQuickAddAmountsMl();
    if (!mounted) return;
    final amount = await showModalBottomSheet<int>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => WaterAddSheet(quickAddAmountsMl: amounts, date: widget.date));
    if (amount == null) return;
    final now = DateTime.now();
    await widget.repository.addEntry(amountMl: amount, dateTime: DateTime(widget.date.year, widget.date.month, widget.date.day, now.hour, now.minute));
    await _load();
  }

  Future<void> _edit(WaterEntry entry) async {
    await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(builder: (_) => WaterEditEntryScreen(repository: widget.repository, entry: entry)));
    await _load();
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: waterTheme(),
        child: Scaffold(
          appBar: AppBar(
  title: const Text('Day Details'),
  bottom: PreferredSize(
    preferredSize: const Size.fromHeight(24),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          waterFormatDate(widget.date),
          style: const TextStyle(
            color: waterMuted,
            fontSize: 13,
          ),
        ),
      ),
    ),
  ),
),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: waterBlue))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    WaterCard(
                      child: Column(
                        children: <Widget>[
                          WaterProgressRing(consumedMl: _total, goalMl: _goalMl, size: 190),
                          const SizedBox(height: 12),
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[const Icon(Icons.check_circle_rounded, color: Color(0xFF16B982), size: 18), const SizedBox(width: 6), Text(_goalMl == null ? 'Set a goal to track progress' : (_total >= _goalMl! ? 'Daily goal reached' : 'Keep going at your own pace'), style: const TextStyle(color: waterMuted, fontWeight: FontWeight.w600))]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const WaterSectionTitle('Water Log'),
                    const SizedBox(height: 8),
                    WaterCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                      child: _entries.isEmpty
                          ? const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Text('No water logged for this day.', style: TextStyle(color: waterMuted)))
                          : Column(children: _entries.map((entry) => ListTile(
                                onTap: () => _edit(entry),
                                contentPadding: EdgeInsets.zero,
                                leading: const WaterEntryIcon(size: 40),
                                title: Text(waterFormatAmount(entry.amountMl), style: const TextStyle(color: waterText, fontWeight: FontWeight.w800)),
                                subtitle: Text(waterFormatTime(entry.dateTime), style: const TextStyle(color: waterMuted)),
                                trailing: const Icon(Icons.chevron_right_rounded, color: waterMuted),
                              )).toList()),
                    ),
                    const SizedBox(height: 16),
                    WaterPrimaryButton(label: 'Add Water', icon: Icons.add_rounded, onPressed: _add),
                  ],
                ),
        ),
      );
}

class WaterWeeklyInsightsScreen extends StatefulWidget {
  const WaterWeeklyInsightsScreen({super.key, required this.repository});
  final WaterRepository repository;

  @override
  State<WaterWeeklyInsightsScreen> createState() => _WaterWeeklyInsightsScreenState();
}

class _WaterWeeklyInsightsScreenState extends State<WaterWeeklyInsightsScreen> {
  List<WaterEntry> _entries = <WaterEntry>[];
  int? _goalMl;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final entries = await widget.repository.getEntries();
    final goal = await widget.repository.getDailyGoalMl();
    if (!mounted) return;
    setState(() { _entries = entries; _goalMl = goal; _loading = false; });
  }

  List<int> get _dailyTotals {
    final today = DateTime.now();
    return List<int>.generate(7, (index) {
      final day = DateTime(today.year, today.month, today.day).subtract(Duration(days: 6 - index));
      return _entries.where((entry) => waterSameDay(entry.dateTime, day)).fold<int>(0, (sum, entry) => sum + entry.amountMl);
    });
  }

  @override
  Widget build(BuildContext context) {
    final totals = _dailyTotals;
    final average = totals.fold<int>(0, (sum, value) => sum + value) ~/ 7;
    final daysOnTrack = _goalMl == null ? null : totals.where((total) => total >= _goalMl!).length;
    final maxValue = <int>[...totals, if (_goalMl != null) _goalMl!].fold<int>(1000, (a, b) => a > b ? a : b);
    const labels = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Theme(
      data: waterTheme(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Weekly Insights')),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: waterBlue))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  const Text('Your last 7 days', style: TextStyle(color: waterMuted)),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(child: _InsightMetric(icon: Icons.water_drop_rounded, title: '${waterFormatLiters(average)} L', subtitle: 'Daily average', color: waterBlue)),
                      const SizedBox(width: 10),
                      Expanded(child: _InsightMetric(icon: Icons.flag_rounded, title: daysOnTrack == null ? '— / 7' : '$daysOnTrack / 7', subtitle: 'Days on goal', color: const Color(0xFF14A879))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  WaterCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text('Daily Intake', style: TextStyle(color: waterText, fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 170,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List<Widget>.generate(7, (index) {
                              final total = totals[index];
                              final height = total == 0 ? 5.0 : (total / maxValue * 125).clamp(5.0, 125.0).toDouble();
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: <Widget>[
                                      Text(total == 0 ? '—' : waterFormatLiters(total), style: const TextStyle(fontSize: 10, color: waterMuted, fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 5),
                                      Container(height: height, decoration: BoxDecoration(color: total >= (_goalMl ?? 1) && _goalMl != null ? waterBlue : const Color(0xFF9EC0FF), borderRadius: BorderRadius.circular(9))),
                                      const SizedBox(height: 8),
                                      Text(labels[(DateTime.now().weekday - 1 + index - 6 + 7) % 7], style: const TextStyle(fontSize: 10, color: waterMuted)),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        if (_goalMl != null) ...<Widget>[
                          const SizedBox(height: 10),
                          const Divider(color: waterLine),
                          Row(children: <Widget>[Container(width: 10, height: 10, decoration: const BoxDecoration(color: waterBlue, shape: BoxShape.circle)), const SizedBox(width: 7), Text('Daily goal: ${waterFormatLiters(_goalMl!)} L', style: const TextStyle(color: waterMuted, fontSize: 12))]),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  WaterCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text('This Week', style: TextStyle(color: waterText, fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 14),
                        _SummaryRow(label: 'Total intake', value: '${waterFormatLiters(totals.fold<int>(0, (sum, value) => sum + value))} L', icon: Icons.water_drop_outlined),
                        const Divider(color: waterLine),
                        _SummaryRow(label: 'Highest day', value: '${waterFormatLiters(totals.fold<int>(0, (a, b) => a > b ? a : b))} L', icon: Icons.trending_up_rounded),
                        if (totals.every((value) => value == 0))
                          const Padding(padding: EdgeInsets.only(top: 10), child: Text('Log water for a few days to see your trends here.', style: TextStyle(color: waterMuted))),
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
  List<String> _times = <String>['09:00', '13:00', '18:00'];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final enabled = await widget.repository.getRemindersEnabled();
    final times = await widget.repository.getReminderTimes();
    if (!mounted) return;
    setState(() { _enabled = enabled; _times = times; _loading = false; });
  }

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(hour: int.tryParse(parts.first) ?? 9, minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
  }

  String _storeTime(TimeOfDay time) => '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<void> _toggle(bool value) async {
    setState(() => _enabled = value);
    await widget.repository.setRemindersEnabled(value);
    if (mounted && value) {
      showWaterInfo(context, 'Reminder preferences saved. Notification scheduling still needs to be connected.');
    }
  }

  Future<void> _editTime(int index) async {
    final selected = await showTimePicker(context: context, initialTime: _parseTime(_times[index]), builder: (context, child) => Theme(data: waterTheme(), child: child!));
    if (selected == null) return;
    final updated = List<String>.from(_times)..[index] = _storeTime(selected);
    updated.sort();
    setState(() => _times = updated);
    await widget.repository.setReminderTimes(_times);
  }

  Future<void> _addTime() async {
    final selected = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 15, minute: 0), builder: (context, child) => Theme(data: waterTheme(), child: child!));
    if (selected == null) return;
    final value = _storeTime(selected);
    if (_times.contains(value)) { if (mounted) showWaterInfo(context, 'That reminder time already exists.'); return; }
    final updated = <String>[..._times, value]..sort();
    setState(() => _times = updated);
    await widget.repository.setReminderTimes(_times);
  }

  Future<void> _removeTime(int index) async {
    final updated = List<String>.from(_times)..removeAt(index);
    setState(() => _times = updated);
    await widget.repository.setReminderTimes(_times);
  }

  String _displayTime(String value) => _parseTime(value).format(context);

  @override
  Widget build(BuildContext context) => Theme(
        data: waterTheme(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Water Reminders')),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: waterBlue))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    WaterCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      child: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Enable Reminders', style: TextStyle(fontWeight: FontWeight.w800, color: waterText)),
                        subtitle: const Text('Choose times that work for your day.', style: TextStyle(color: waterMuted, fontSize: 12)),
                        activeColor: waterBlue,
                        value: _enabled,
                        onChanged: _toggle,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const WaterSectionTitle('Reminder Times'),
                    const SizedBox(height: 8),
                    WaterCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: Column(
                        children: <Widget>[
                          if (_times.isEmpty) const Padding(padding: EdgeInsets.all(14), child: Text('No reminder times added.', style: TextStyle(color: waterMuted))),
                          for (int i = 0; i < _times.length; i++) ...<Widget>[
                            if (i > 0) const Divider(height: 1, color: waterLine),
                            ListTile(
                              enabled: _enabled,
                              onTap: _enabled ? () => _editTime(i) : null,
                              contentPadding: EdgeInsets.zero,
                              leading: Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(color: waterPaleBlue, shape: BoxShape.circle), child: const Icon(Icons.access_time_rounded, color: waterBlue)),
                              title: Text(_displayTime(_times[i]), style: const TextStyle(color: waterText, fontWeight: FontWeight.w800)),
                              subtitle: const Text('Reminder time', style: TextStyle(color: waterMuted, fontSize: 12)),
                              trailing: IconButton(onPressed: _enabled ? () => _removeTime(i) : null, icon: const Icon(Icons.delete_outline_rounded)),
                            ),
                          ],
                          TextButton.icon(onPressed: _enabled ? _addTime : null, icon: const Icon(Icons.add_rounded), label: const Text('Add Reminder Time')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: waterPaleBlue, borderRadius: BorderRadius.circular(16)),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(Icons.info_outline_rounded, color: waterBlue),
                          SizedBox(width: 10),
                          Expanded(child: Text('These settings are saved locally. Device notifications will work after the app’s notification scheduling and permissions are integrated.', style: TextStyle(color: waterText, fontSize: 12.5, height: 1.45))),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      );
}

class WaterSettingsScreen extends StatefulWidget {
  const WaterSettingsScreen({super.key, required this.repository});
  final WaterRepository repository;

  @override
  State<WaterSettingsScreen> createState() => _WaterSettingsScreenState();
}

class _WaterSettingsScreenState extends State<WaterSettingsScreen> {
  late final List<TextEditingController> _controllers;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controllers = List<TextEditingController>.generate(3, (_) => TextEditingController());
    _load();
  }

  Future<void> _load() async {
    final amounts = await widget.repository.getQuickAddAmountsMl();
    if (!mounted) return;
    for (int i = 0; i < 3; i++) { _controllers[i].text = '${amounts[i]}'; }
    setState(() => _loading = false);
  }

  @override
  void dispose() { for (final controller in _controllers) { controller.dispose(); } super.dispose(); }

  Future<void> _save() async {
    final values = _controllers.map((controller) => int.tryParse(controller.text.trim()) ?? 0).toList();
    if (values.any((value) => value <= 0 || value > 5000) || values.toSet().length != 3) {
      showWaterInfo(context, 'Enter three different amounts from 1 to 5,000 ml.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.repository.setQuickAddAmountsMl(values);
      if (mounted) showWaterInfo(context, 'Quick Add amounts saved.');
    } catch (_) {
      if (mounted) showWaterInfo(context, 'Couldn’t save settings. Please retry.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: waterTheme(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Water Settings')),
          body: _loading
              ? const Center(child: CircularProgressIndicator(color: waterBlue))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    const WaterSectionTitle('Default Quick Add Amounts'),
                    const SizedBox(height: 8),
                    WaterCard(
                      child: Column(
                        children: <Widget>[
                          for (int i = 0; i < 3; i++) ...<Widget>[
                            if (i > 0) const SizedBox(height: 12),
                            TextField(
                              controller: _controllers[i],
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: 'Quick Add ${i + 1}', suffixText: 'ml', prefixIcon: const Icon(Icons.water_drop_outlined, color: waterBlue)),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    WaterCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const WaterEntryIcon(),
                        title: const Text('Water Reminders', style: TextStyle(color: waterText, fontWeight: FontWeight.w800)),
                        subtitle: const Text('Manage optional reminder preferences', style: TextStyle(color: waterMuted, fontSize: 12)),
                        trailing: const Icon(Icons.chevron_right_rounded, color: waterMuted),
                        onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => WaterRemindersScreen(repository: widget.repository))),
                      ),
                    ),
                    const SizedBox(height: 22),
                    WaterPrimaryButton(label: _saving ? 'Saving…' : 'Save Settings', onPressed: _saving ? null : _save),
                  ],
                ),
        ),
      );
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: waterLine)),
            child: Row(children: <Widget>[Icon(icon, color: waterBlue), const SizedBox(width: 12), Expanded(child: Text(label, style: const TextStyle(color: waterText, fontWeight: FontWeight.w700))), const Icon(Icons.chevron_right_rounded, color: waterMuted)]),
          ),
        ),
      );
}

class _InsightMetric extends StatelessWidget {
  const _InsightMetric({required this.icon, required this.title, required this.subtitle, required this.color});
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) => WaterCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: waterText, fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: waterMuted, fontSize: 11.5)),
        ]),
      );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: <Widget>[Icon(icon, color: waterBlue), const SizedBox(width: 10), Expanded(child: Text(label, style: const TextStyle(color: waterMuted))), Text(value, style: const TextStyle(color: waterText, fontWeight: FontWeight.w800))]),
      );
}
