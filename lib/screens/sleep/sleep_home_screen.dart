import 'package:flutter/material.dart';

import '../../models/sleep_record.dart';
import '../../services/local_sleep_repository.dart';
import '../../services/sleep_repository.dart';
import 'sleep_support_screens.dart';
import 'sleep_ui.dart';
import '../common/app_format.dart';
import '../../app/app_palette.dart';
import '../../app/app_theme.dart';
import '../../services/app_feedback.dart';

/// Sleep tab for HealthyLife. The parent app owns the bottom navigation.
/// [onBack] should select the app's Home tab when the hero back arrow is used.
class SleepHomeScreen extends StatefulWidget {
  SleepHomeScreen({super.key, SleepRepository? repository, this.onBack})
    : repository = repository ?? LocalSleepRepository();

  final SleepRepository repository;
  final VoidCallback? onBack;

  @override
  State<SleepHomeScreen> createState() => _SleepHomeScreenState();
}

class _SleepHomeScreenState extends State<SleepHomeScreen> {
  List<SleepRecord> _records = <SleepRecord>[];
  bool _loading = true;
  String? _error;
  int _sleepGoalMinutes = 8 * 60;
  bool _hasCustomGoal = false;

  SleepRecord? get _latestRecord => _records.isEmpty ? null : _records.first;

  @override
  void initState() {
    super.initState();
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
      final records = await widget.repository.getRecords();
      final goalMinutes = await widget.repository.getSleepGoalMinutes();
      final hasCustomGoal = await widget.repository.hasCustomSleepGoal();
      if (!mounted) return;
      setState(() {
        _records = records;
        _sleepGoalMinutes = goalMinutes;
        _hasCustomGoal = hasCustomGoal;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/sleep/sleep_home_screen.dart', error);
      if (!mounted) return;
      setState(() {
        _error = sleepTextFor(
          context,
          'Could not load your sleep data.',
          'تعذر تحميل بيانات النوم.',
        );
        _loading = false;
      });
    }
  }

  Future<void> _openLog({SleepRecord? record}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            SleepLogScreen(repository: widget.repository, record: record),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SleepHistoryScreen(repository: widget.repository),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _editSleepGoal() async {
    final updatedGoal = await showDialog<int>(
      context: context,
      builder: (_) => _SleepGoalDialog(initialMinutes: _sleepGoalMinutes),
    );
    if (updatedGoal == null) return;

    try {
      await widget.repository.saveSleepGoalMinutes(updatedGoal);
      if (!mounted) return;
      setState(() {
        _sleepGoalMinutes = updatedGoal;
        _hasCustomGoal = true;
      });
    } catch (error) {
      AppLog.warn('lib/screens/sleep/sleep_home_screen.dart', error);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sleepTextFor(
              context,
              'Could not save your sleep goal.',
              'تعذر حفظ هدف النوم.',
            ),
          ),
        ),
      );
    }
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    // Safe fallback while this tab is being integrated with the parent Home.
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Theme(
      data: AppTheme.of(appPalette),
      child: Scaffold(
        body: SafeArea(
          top: false,
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _load,
            color: sleepBlue,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverToBoxAdapter(child: SleepHeroHeader(onBack: _handleBack)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    child: _loading
                        ? Padding(
                            padding: EdgeInsets.symmetric(vertical: 70),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: sleepBlue,
                              ),
                            ),
                          )
                        : _error != null
                        ? _SleepHomeError(message: _error!, onRetry: _load)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              _SleepGoalCard(
                                goalMinutes: _sleepGoalMinutes,
                                isCustom: _hasCustomGoal,
                                onEdit: _editSleepGoal,
                              ),
                              const SizedBox(height: 14),
                              if (_latestRecord == null)
                                SleepCard(
                                  child: SleepEmptyState(
                                    title: sleepTextFor(
                                      context,
                                      'No sleep logged yet',
                                      'لم يتم تسجيل النوم بعد',
                                    ),
                                    message: sleepTextFor(
                                      context,
                                      'Add your first sleep record to start tracking your sleep habits.',
                                      'أضف أول سجل نوم لبدء متابعة عادات نومك.',
                                    ),
                                  ),
                                )
                              else
                                _LatestSleepCard(record: _latestRecord!),
                              const SizedBox(height: 15),
                              SleepPrimaryButton(
                                label: sleepTextFor(
                                  context,
                                  'Log Sleep',
                                  'تسجيل النوم',
                                ),
                                icon: Icons.add_rounded,
                                onPressed: () => _openLog(),
                              ),
                              const SizedBox(height: 20),
                              SleepSectionTitle(
                                sleepTextFor(
                                  context,
                                  'Your Sleep Records',
                                  'سجلات نومك',
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: _openHistory,
                                child: SleepCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 13,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      const SleepIconTile(
                                        icon: Icons.calendar_month_rounded,
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              sleepTextFor(
                                                context,
                                                'Sleep History',
                                                'سجل النوم',
                                              ),
                                              style: TextStyle(
                                                color: sleepText,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              sleepLocalizedRecordCount(
                                                context,
                                                _records.length,
                                              ),
                                              style: TextStyle(
                                                color: sleepMuted,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        color: sleepMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_latestRecord != null) ...<Widget>[
                                const SizedBox(height: 14),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: TextButton.icon(
                                    onPressed: () =>
                                        _openLog(record: _latestRecord),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 17,
                                    ),
                                    label: Text(
                                      sleepTextFor(
                                        context,
                                        'Edit latest record',
                                        'تعديل آخر سجل',
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SleepGoalCard extends StatelessWidget {
  const _SleepGoalCard({
    required this.goalMinutes,
    required this.isCustom,
    required this.onEdit,
  });

  final int goalMinutes;
  final bool isCustom;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => SleepCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    child: Row(
      children: <Widget>[
        const SleepIconTile(icon: Icons.flag_rounded, size: 44),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                sleepTextFor(context, 'Sleep Goal', 'هدف النوم'),
                style: TextStyle(
                  color: sleepText,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                sleepLocalizedDuration(context, goalMinutes),
                style: TextStyle(
                  color: sleepText,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isCustom
                    ? sleepTextFor(context, 'Custom Goal', 'هدف مخصص')
                    : sleepTextFor(context, 'Recommended', 'مقترح'),
                style: TextStyle(
                  color: sleepMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_rounded, size: 16),
          label: Text(sleepTextFor(context, 'Edit', 'تعديل')),
        ),
      ],
    ),
  );
}

class _SleepGoalDialog extends StatefulWidget {
  const _SleepGoalDialog({required this.initialMinutes});

  final int initialMinutes;

  @override
  State<_SleepGoalDialog> createState() => _SleepGoalDialogState();
}

class _SleepGoalDialogState extends State<_SleepGoalDialog> {
  late final TextEditingController _hoursController;
  late final TextEditingController _minutesController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _hoursController = TextEditingController(
      text: (widget.initialMinutes ~/ 60).toString(),
    );
    _minutesController = TextEditingController(
      text: (widget.initialMinutes % 60).toString(),
    );
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  void _save() {
    final hours = appParseInt(_hoursController.text);
    final minutes = appParseInt(_minutesController.text);
    if (hours == null ||
        minutes == null ||
        hours < 0 ||
        hours > 24 ||
        minutes < 0 ||
        minutes > 59) {
      setState(
        () => _error = sleepTextFor(
          context,
          'Enter valid hours and minutes.',
          'أدخل عدد ساعات ودقائق صحيحًا.',
        ),
      );
      return;
    }
    final totalMinutes = hours * 60 + minutes;
    if (totalMinutes < 60 || totalMinutes > 24 * 60) {
      setState(
        () => _error = sleepTextFor(
          context,
          'Goal must be between 1 and 24 hours.',
          'يجب أن يكون الهدف بين ساعة واحدة و24 ساعة.',
        ),
      );
      return;
    }
    Navigator.of(context).pop(totalMinutes);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(sleepTextFor(context, 'Set Sleep Goal', 'تحديد هدف النوم')),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          sleepTextFor(
            context,
            'Choose how long you want to sleep each day.',
            'اختر عدد ساعات النوم الذي تستهدفه يوميًا.',
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _hoursController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: sleepTextFor(context, 'Hours', 'ساعات'),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _minutesController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: sleepTextFor(context, 'Minutes', 'دقائق'),
                ),
              ),
            ),
          ],
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 9),
          Text(
            _error!,
            style: TextStyle(color: appPalette.red, fontSize: 13),
          ),
        ],
      ],
    ),
    actions: <Widget>[
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(sleepTextFor(context, 'Cancel', 'إلغاء')),
      ),
      FilledButton(
        onPressed: _save,
        child: Text(sleepTextFor(context, 'Save', 'حفظ')),
      ),
    ],
  );
}

/// "Last Night's Sleep" only for a record that ended today and lasted a
/// night, so an afternoon nap is not called last night; anything else is
/// labelled as the latest record saved.
String _latestSleepTitle(BuildContext context, SleepRecord record) {
  final DateTime wake = sleepDateOnly(record.wakeUpAt);
  final DateTime today = sleepDateOnly(DateTime.now());
  final int daysAgo = DateTime.utc(today.year, today.month, today.day)
      .difference(DateTime.utc(wake.year, wake.month, wake.day))
      .inDays;
  final bool endedToday = daysAgo == 0;
  final bool lastedANight = record.durationMinutes >= 180;
  if (endedToday && lastedANight) {
    return sleepTextFor(context, "Last Night's Sleep", 'نومك الأخير');
  }
  return sleepTextFor(context, 'Latest Sleep Record', 'آخر سجل نوم');
}

class _LatestSleepCard extends StatelessWidget {
  const _LatestSleepCard({required this.record});

  final SleepRecord record;

  @override
  Widget build(BuildContext context) => SleepCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const SleepIconTile(icon: Icons.nights_stay_rounded, size: 48),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                _latestSleepTitle(context, record),
                style: TextStyle(
                  color: sleepText,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SleepQualityBadge(quality: record.quality),
          ],
        ),
        const SizedBox(height: 11),
        Text(
          sleepLocalizedDurationShort(context, record.durationMinutes),
          style: TextStyle(
            color: sleepText,
            fontSize: 31,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 13),
        Row(
          children: <Widget>[
            Expanded(
              child: _SleepTimeStat(
                icon: Icons.bedtime_rounded,
                title: sleepTextFor(context, 'Bedtime', 'وقت النوم'),
                value: sleepLocalizedTime(context, record.startAt),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _SleepTimeStat(
                icon: Icons.alarm_rounded,
                title: sleepTextFor(context, 'Wake Up', 'الاستيقاظ'),
                value: sleepLocalizedTime(context, record.wakeUpAt),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          sleepLocalizedDate(context, record.wakeUpAt),
          style: TextStyle(
            color: sleepMuted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _SleepTimeStat extends StatelessWidget {
  const _SleepTimeStat({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
    decoration: BoxDecoration(
      color: appPalette.background,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: sleepBorder),
    ),
    child: Row(
      children: <Widget>[
        Icon(icon, color: sleepBlue, size: 21),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: sleepMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: sleepText,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SleepHomeError extends StatelessWidget {
  const _SleepHomeError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => SleepCard(
    child: Column(
      children: <Widget>[
        Icon(Icons.cloud_off_rounded, color: sleepMuted, size: 35),
        const SizedBox(height: 9),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: sleepMuted),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: onRetry,
          child: Text(appRetryLabel(context)),
        ),
      ],
    ),
  );
}
