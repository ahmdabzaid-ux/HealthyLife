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

part 'water_goal_history_screens.dart';
part 'water_insights_reminders_screens.dart';
part 'water_settings_widgets.dart';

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
