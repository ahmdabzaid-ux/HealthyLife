import 'package:flutter/material.dart';

import '../../models/water_entry.dart';
import '../../services/reminders/notification_preferences.dart';
import '../../services/reminders/reminder_scheduler.dart';
import '../../services/water_repository.dart';
import '../../services/reminders/reminder_coordinator.dart';
import 'water_ui.dart';
import '../common/app_format.dart';
import '../common/app_dialogs.dart';
import '../../app/app_palette.dart';
import '../../app/app_theme.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

class WaterAddSheet extends StatefulWidget {
  const WaterAddSheet({super.key, required this.quickAddAmountsMl});

  final List<int> quickAddAmountsMl;

  @override
  State<WaterAddSheet> createState() => _WaterAddSheetState();
}

class _WaterAddSheetState extends State<WaterAddSheet> {
  int? _selectedAmount;
  final TextEditingController _customController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.quickAddAmountsMl.isNotEmpty) {
      _selectedAmount = widget.quickAddAmountsMl.first;
    }
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _add() {
    final customText = _customController.text.trim();
    final custom = customText.isEmpty ? null : appParseInt(customText);
    if (customText.isNotEmpty &&
        (custom == null || custom <= 0 || custom > 10000)) {
      showWaterInfo(
        context,
        waterTextFor(
          context,
          'Enter a custom amount between 1 and 10,000 ml.',
          'أدخل كمية بين 1 و10,000 مل.',
        ),
      );
      return;
    }
    final amount = custom ?? _selectedAmount;
    if (amount == null || amount <= 0) {
      showWaterInfo(
        context,
        waterTextFor(
          context,
          'Choose a valid amount in millilitres.',
          'اختر كمية صحيحة بالمل.',
        ),
      );
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        decoration: BoxDecoration(
          color: appPalette.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: waterLine,
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    waterTextFor(context, 'Add Water', 'إضافة مياه'),
                    style: TextStyle(
                      color: waterText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: waterTextFor(context, 'Close', 'إغلاق'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              waterTextFor(
                context,
                'Choose a quick amount or enter your own.',
                'اختر كمية سريعة أو أدخل كميتك.',
              ),
              style: TextStyle(color: waterMuted),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: widget.quickAddAmountsMl.map((amount) {
                final selected =
                    _selectedAmount == amount && _customController.text.isEmpty;
                return SizedBox(
                  width: (MediaQuery.of(context).size.width - 58) / 3,
                  child: InkWell(
                    onTap: () => setState(() {
                      _selectedAmount = amount;
                      _customController.clear();
                    }),
                    borderRadius: BorderRadius.circular(15),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 5,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? waterBlue : waterPaleBlue,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: selected ? waterBlue : waterLine,
                        ),
                      ),
                      child: Column(
                        children: <Widget>[
                          Icon(
                            Icons.water_drop_outlined,
                            color: selected ? appPalette.onPrimary : waterBlue,
                            size: 24,
                          ),
                          const SizedBox(height: 7),
                          Text(
                            waterAmountText(context, amount),
                            style: TextStyle(
                              color: selected
                                  ? appPalette.onPrimary
                                  : waterText,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Text(
              waterTextFor(context, 'Custom Amount', 'كمية مخصصة'),
              style: TextStyle(fontWeight: FontWeight.w800, color: waterText),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _customController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: waterTextFor(
                  context,
                  'Enter amount in ml',
                  'أدخل الكمية بالمل',
                ),
                suffixText: waterTextFor(context, 'ml', 'مل'),
                prefixIcon: Icon(Icons.water_drop_outlined, color: waterBlue),
              ),
              onChanged: (_) => setState(() {}),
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
    ),
  );
}

class WaterEditEntryScreen extends StatefulWidget {
  const WaterEditEntryScreen({
    super.key,
    required this.repository,
    required this.entry,
  });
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
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(today.year, today.month, today.day),
      builder: (context, child) => child!,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => child!,
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    final amount = appParseInt(_amountController.text);
    if (amount == null || amount <= 0 || amount > 10000) {
      showWaterInfo(
        context,
        waterTextFor(
          context,
          'Enter an amount between 1 and 10,000 ml.',
          'أدخل كمية بين 1 و10,000 مل.',
        ),
      );
      return;
    }
    final updatedDate = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    // A future time today would count as intake that has not happened yet.
    if (updatedDate.isAfter(DateTime.now())) {
      showWaterInfo(
        context,
        waterTextFor(
          context,
          'The entry time cannot be in the future.',
          'وقت التسجيل لا يمكن أن يكون في المستقبل.',
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.repository.updateEntry(
        widget.entry.copyWith(amountMl: amount, dateTime: updatedDate),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      AppLog.warn('lib/screens/water/water_support_screens.dart', error);
      if (mounted) {
        showWaterInfo(
          context,
          waterTextFor(
            context,
            'Couldn’t save this entry. Please retry.',
            'تعذر حفظ هذا التسجيل. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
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
    await widget.repository.deleteEntry(widget.entry.id);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.of(appPalette),
    child: Scaffold(
      appBar: AppPageHeader(
        title: waterTextFor(context, 'Edit Water Entry', 'تعديل تسجيل المياه'),
        actions: <Widget>[
          IconButton(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: waterTextFor(context, 'Delete entry', 'حذف التسجيل'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          const SizedBox(height: 14),
          Center(
            child: Icon(Icons.local_drink_outlined, size: 76, color: waterBlue),
          ),
          const SizedBox(height: 24),
          Text(
            waterTextFor(context, 'Amount', 'الكمية'),
            style: TextStyle(color: waterText, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              suffixText: waterTextFor(context, 'ml', 'مل'),
              prefixIcon: Icon(Icons.water_drop_outlined, color: waterBlue),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            waterTextFor(context, 'Date', 'التاريخ'),
            style: TextStyle(color: waterText, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          _PickerTile(
            icon: Icons.calendar_month_outlined,
            label: waterDateText(context, _date),
            onTap: _pickDate,
          ),
          const SizedBox(height: 18),
          Text(
            waterTextFor(context, 'Time', 'الوقت'),
            style: TextStyle(color: waterText, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          _PickerTile(
            icon: Icons.access_time_rounded,
            label: waterTimeText(
              context,
              DateTime(
                _date.year,
                _date.month,
                _date.day,
                _time.hour,
                _time.minute,
              ),
            ),
            onTap: _pickTime,
          ),
          const SizedBox(height: 28),
          WaterPrimaryButton(
            label: _saving
                ? waterTextFor(context, 'Saving…', 'جارٍ الحفظ…')
                : waterTextFor(context, 'Save Changes', 'حفظ التعديلات'),
            onPressed: _saving ? null : _save,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _delete,
            icon: Icon(Icons.delete_outline_rounded, color: appPalette.red),
            label: Text(
              waterTextFor(context, 'Delete Entry', 'حذف التسجيل'),
              style: TextStyle(
                color: appPalette.red,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              side: BorderSide(color: appPalette.tint(appPalette.red)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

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
        appBar: AppPageHeader(
          title: waterTextFor(context, 'Weekly Insights', 'الملخص الأسبوعي'),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: waterBlue))
            : _failed
            ? _WaterLoadError(onRetry: _load)
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  Text(
                    waterTextFor(context, 'Your last 7 days', 'آخر 7 أيام'),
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
                          subtitle: waterTextFor(
                            context,
                            'Daily average',
                            'المتوسط اليومي',
                          ),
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
                          subtitle: waterTextFor(
                            context,
                            'Days on goal',
                            'أيام الوصول للهدف',
                          ),
                          color: appPalette.green,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 2, right: 2),
                    child: Text(
                      waterTextFor(
                        context,
                        loggedDays == 0
                            ? 'Log water on a day to see an average.'
                            : 'The average uses the $loggedDays ${loggedDays == 1 ? 'day' : 'days'} you logged water on.',
                        loggedDays == 0
                            ? 'سجّل المياه في يوم لعرض المتوسط.'
                            : 'المتوسط محسوب على $loggedDays ${loggedDays == 1 ? 'يوم' : 'أيام'} سجلت فيها مياه.',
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
                          waterTextFor(
                            context,
                            'Daily Intake',
                            'الكمية اليومية',
                          ),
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
                                waterTextFor(
                                  context,
                                  'Daily goal: ${waterLitersText(context, _goalMl!)}',
                                  'الهدف اليومي: ${waterLitersText(context, _goalMl!)}',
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
                          waterTextFor(context, 'Last 7 days', 'آخر 7 أيام'),
                          style: TextStyle(
                            color: waterText,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SummaryRow(
                          label: waterTextFor(
                            context,
                            'Total intake',
                            'إجمالي الكمية',
                          ),
                          value: waterLitersText(
                            context,
                            totals.fold<int>(0, (sum, value) => sum + value),
                          ),
                          icon: Icons.water_drop_outlined,
                        ),
                        Divider(color: waterLine),
                        _SummaryRow(
                          label: waterTextFor(
                            context,
                            'Highest day',
                            'أعلى يوم',
                          ),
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
                              waterTextFor(
                                context,
                                'Log water for a few days to see your trends here.',
                                'سجّل المياه لعدة أيام لتظهر اتجاهاتك هنا.',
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
          waterTextFor(
            context,
            'General notifications are off, so water reminders stay paused. Turn them on from Settings › Notifications.',
            'الإشعارات العامة مغلقة، لذا ستبقى تذكيرات المياه موقوفة. افتحها من الإعدادات › الإشعارات.',
          ),
        );
        return;
      }
      final granted = await ReminderScheduler.instance.requestPermission();
      if (!granted) {
        if (!mounted) return;
        showWaterInfo(
          context,
          waterTextFor(
            context,
            'Notifications are turned off for this app in the system settings, so reminders cannot arrive. Allow them for HealthyLife and try again.',
            'الإشعارات مغلقة للتطبيق من إعدادات النظام، فلن تصل التذكيرات. اسمح بها لـ HealthyLife وحاول مرة أخرى.',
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
        waterTextFor(
          context,
          'Water reminders are on. You will get one at each time below.',
          'تم تفعيل تذكيرات المياه. ستصلك تذكيرات في الأوقات المحددة أدناه.',
        ),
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
        showWaterInfo(
          context,
          waterTextFor(
            context,
            'That reminder time already exists.',
            'هذا الوقت موجود بالفعل.',
          ),
        );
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
        showWaterInfo(
          context,
          waterTextFor(
            context,
            'That reminder time already exists.',
            'هذا الوقت موجود بالفعل.',
          ),
        );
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
      title: waterTextFor(
        context,
        'Remove this reminder?',
        'إزالة هذا التذكير؟',
      ),
      message: waterTextFor(
        context,
        'Water reminders will stop at this time.',
        'ستتوقف تذكيرات المياه في هذا الوقت.',
      ),
      confirmLabel: waterTextFor(context, 'Remove', 'إزالة'),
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
      appBar: AppPageHeader(
        title: waterTextFor(context, 'Water Reminders', 'تذكيرات المياه'),
      ),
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
                      waterTextFor(
                        context,
                        'Enable Reminders',
                        'تفعيل التذكيرات',
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: waterText,
                      ),
                    ),
                    subtitle: Text(
                      !_generalEnabled
                          ? waterTextFor(
                              context,
                              'Paused until general notifications are on.',
                              'موقوفة لحد ما الإشعارات العامة تتفتح.',
                            )
                          : waterTextFor(
                              context,
                              'Choose times that work for your day.',
                              'اختر أوقاتًا مناسبة ليومك.',
                            ),
                      style: TextStyle(color: waterMuted, fontSize: 13),
                    ),
                    activeThumbColor: waterBlue,
                    value: _enabled,
                    onChanged: _toggle,
                  ),
                ),
                const SizedBox(height: 18),
                WaterSectionTitle(
                  waterTextFor(context, 'Reminder Times', 'أوقات التذكير'),
                ),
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
                            waterTextFor(
                              context,
                              'No reminder times added.',
                              'لم تُضف أوقات تذكير.',
                            ),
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
                              waterTextFor(
                                context,
                                'Reminder time',
                                'وقت التذكير',
                              ),
                              style: TextStyle(color: waterMuted, fontSize: 13),
                            ),
                            trailing: IconButton(
                              tooltip: waterTextFor(
                                context,
                                'Remove reminder',
                                'حذف التذكير',
                              ),
                              onPressed: _enabled ? () => _removeTime(i) : null,
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ),
                        ),
                      ],
                      TextButton.icon(
                        onPressed: _enabled ? _addTime : null,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(
                          waterTextFor(
                            context,
                            'Add Reminder Time',
                            'إضافة وقت تذكير',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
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
                            'Reminders are scheduled on your device. You can change the same switch from Settings › Notifications.',
                            'تُضبط التذكيرات على جهازك. المفتاح نفسه موجود في الإعدادات › الإشعارات.',
                          ),
                          style: TextStyle(
                            color: waterText,
                            fontSize: 13,
                            height: 1.45,
                          ),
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
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controllers = List<TextEditingController>.generate(
      3,
      (_) => TextEditingController(),
    );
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
      final amounts = await widget.repository.getQuickAddAmountsMl();
      if (!mounted) return;
      for (int i = 0; i < 3; i++) {
        _controllers[i].text = '${amounts[i]}';
      }
      setState(() => _loading = false);
    } catch (error) {
      AppLog.warn('lib/screens/water/water_support_screens.dart', error);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final values = _controllers
        .map((controller) => appParseInt(controller.text) ?? 0)
        .toList();
    if (values.any((value) => value <= 0 || value > 5000) ||
        values.toSet().length != 3) {
      showWaterInfo(
        context,
        waterTextFor(
          context,
          'Enter three different amounts from 1 to 5,000 ml.',
          'أدخل ثلاث كميات مختلفة من 1 إلى 5,000 مل.',
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.repository.setQuickAddAmountsMl(values);
      if (mounted) {
        showWaterInfo(
          context,
          waterTextFor(
            context,
            'Quick Add amounts saved.',
            'تم حفظ كميات الإضافة السريعة.',
          ),
        );
      }
    } catch (error) {
      AppLog.warn('lib/screens/water/water_support_screens.dart', error);
      if (mounted) {
        showWaterInfo(
          context,
          waterTextFor(
            context,
            'Couldn’t save settings. Please retry.',
            'تعذر حفظ الإعدادات. حاول مرة أخرى.',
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
        title: waterTextFor(context, 'Water Settings', 'إعدادات المياه'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: waterBlue))
          : _failed
          ? _WaterLoadError(onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                WaterSectionTitle(
                  waterTextFor(
                    context,
                    'Default Quick Add Amounts',
                    'كميات الإضافة السريعة',
                  ),
                ),
                const SizedBox(height: 8),
                WaterCard(
                  child: Column(
                    children: <Widget>[
                      for (int i = 0; i < 3; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 12),
                        TextField(
                          controller: _controllers[i],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: waterTextFor(
                              context,
                              'Quick Add ${i + 1}',
                              'إضافة سريعة ${i + 1}',
                            ),
                            suffixText: waterTextFor(context, 'ml', 'مل'),
                            prefixIcon: Icon(
                              Icons.water_drop_outlined,
                              color: waterBlue,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                WaterCard(
                  child: WaterTile(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const WaterEntryIcon(),
                      title: Text(
                        waterTextFor(
                          context,
                          'Water Reminders',
                          'تذكيرات المياه',
                        ),
                        style: TextStyle(
                          color: waterText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        waterTextFor(
                          context,
                          'Same setting as Settings › Notifications',
                          'نفس الإعداد الموجود في الإعدادات › الإشعارات',
                        ),
                        style: TextStyle(color: waterMuted, fontSize: 13),
                      ),
                      trailing: Icon(
                        waterIsArabic(context)
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        color: waterMuted,
                      ),
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => WaterRemindersScreen(
                            repository: widget.repository,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                WaterPrimaryButton(
                  label: _saving
                      ? waterTextFor(context, 'Saving…', 'جارٍ الحفظ…')
                      : waterTextFor(context, 'Save Settings', 'حفظ الإعدادات'),
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
    ),
  );
}

class _WaterLoadError extends StatelessWidget {
  const _WaterLoadError({required this.onRetry});
  final Future<void> Function() onRetry;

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
            waterTextFor(
              context,
              'Couldn’t load your water data. Please retry.',
              'تعذر تحميل بيانات المياه. حاول مرة أخرى.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: waterText),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => onRetry(),
            child: Text(appRetryLabel(context)),
          ),
        ],
      ),
    ),
  );
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: appPalette.surface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: waterLine),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: waterBlue),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: waterText, fontWeight: FontWeight.w700),
              ),
            ),
            Icon(
              waterIsArabic(context)
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              color: waterMuted,
            ),
          ],
        ),
      ),
    ),
  );
}

class _InsightMetric extends StatelessWidget {
  const _InsightMetric({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) => WaterCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, color: color, size: 25),
        const SizedBox(height: 12),
        Text(
          title,
          style: TextStyle(
            color: waterText,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(subtitle, style: TextStyle(color: waterMuted, fontSize: 13)),
      ],
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: <Widget>[
        Icon(icon, color: waterBlue),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: TextStyle(color: waterMuted)),
        ),
        Text(
          value,
          style: TextStyle(color: waterText, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

/// Bar-chart label: the litre value without the unit, so seven bars stay readable.
String _barLabel(int amountMl) {
  final double value = amountMl / 1000;
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}
