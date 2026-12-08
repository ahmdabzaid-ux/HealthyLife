import 'package:flutter/material.dart';

import '../../models/sleep_record.dart';
import '../../services/sleep_repository.dart';
import 'sleep_ui.dart';
import '../common/app_dialogs.dart';
import '../common/app_format.dart';
import '../../app/app_palette.dart';
import '../../app/app_theme.dart';
import '../../services/app_feedback.dart';

part 'sleep_history_screens.dart';
part 'sleep_record_details_screen.dart';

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
