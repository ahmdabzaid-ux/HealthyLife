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
import '../../app/app_strings.dart';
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
        tr(context, 'enterACustomAmountBetween1And10000Ml'),
      );
      return;
    }
    final amount = custom ?? _selectedAmount;
    if (amount == null || amount <= 0) {
      showWaterInfo(context, tr(context, 'chooseAValidAmountInMillilitres'));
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
                    tr(context, 'addWater'),
                    style: TextStyle(
                      color: waterText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr(context, 'close2'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              tr(context, 'chooseAQuickAmountOrEnterYourOwn'),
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
              tr(context, 'customAmount'),
              style: TextStyle(fontWeight: FontWeight.w800, color: waterText),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _customController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: tr(context, 'enterAmountInMl'),
                suffixText: tr(context, 'ml'),
                prefixIcon: Icon(Icons.water_drop_outlined, color: waterBlue),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            WaterPrimaryButton(
              label: tr(context, 'addWater'),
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
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => child!,
    );
    if (picked == null || !mounted) return;
    setState(() => _time = picked);
  }

  Future<void> _save() async {
    final amount = appParseInt(_amountController.text);
    if (amount == null || amount <= 0 || amount > 10000) {
      showWaterInfo(context, tr(context, 'enterAnAmountBetween1And10000Ml'));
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
      showWaterInfo(context, tr(context, 'theEntryTimeCannotBeInTheFuture'));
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
        showWaterInfo(context, tr(context, 'couldnTSaveThisEntryPleaseRetry'));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await appConfirmDestructive(
      context,
      title: tr(context, 'deleteWaterEntry'),
      message: tr(context, 'thisEntryWillBeRemovedFromYourWaterLog'),
      confirmLabel: tr(context, 'delete'),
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
        title: tr(context, 'editWaterEntry'),
        actions: <Widget>[
          IconButton(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: tr(context, 'deleteEntry'),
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
            tr(context, 'amount'),
            style: TextStyle(color: waterText, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              suffixText: tr(context, 'ml'),
              prefixIcon: Icon(Icons.water_drop_outlined, color: waterBlue),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            tr(context, 'date'),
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
            tr(context, 'time'),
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
            label: _saving ? tr(context, 'saving') : tr(context, 'saveChanges'),
            onPressed: _saving ? null : _save,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _delete,
            icon: Icon(Icons.delete_outline_rounded, color: appPalette.red),
            label: Text(
              tr(context, 'deleteEntry2'),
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
