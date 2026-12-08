part of 'sleep_support_screens.dart';

class SleepRecordDetailsScreen extends StatelessWidget {
  const SleepRecordDetailsScreen({
    super.key,
    required this.repository,
    required this.record,
  });

  final SleepRepository repository;
  final SleepRecord record;

  Future<void> _edit(BuildContext context) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SleepLogScreen(repository: repository, record: record),
      ),
    );
    if (changed == true && context.mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          sleepTextFor(context, 'Delete sleep record?', 'حذف سجل النوم؟'),
        ),
        content: Text(
          sleepTextFor(
            context,
            'This record will be permanently removed from this device.',
            'سيتم حذف هذا السجل نهائيًا من هذا الجهاز.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(sleepTextFor(context, 'Cancel', 'إلغاء')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              sleepTextFor(context, 'Delete', 'حذف'),
              style: TextStyle(color: appPalette.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repository.deleteRecord(record.id);
    } catch (error) {
      AppLog.warn('lib/screens/sleep/sleep_support_screens.dart', error);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              sleepTextFor(
                context,
                'Could not delete this sleep record. Please try again.',
                'تعذر حذف سجل النوم. حاول مرة أخرى.',
              ),
            ),
          ),
        );
      }
      return;
    }
    if (context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Theme(
      data: AppTheme.of(appPalette),
      child: Scaffold(
        appBar: AppBar(
          title: Text(sleepTextFor(context, 'Sleep Details', 'تفاصيل النوم')),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[appPalette.waterBlue, appPalette.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.nights_stay_rounded,
                    color: appPalette.onPrimary,
                    size: 48,
                  ),
                  const SizedBox(height: 9),
                  Text(
                    sleepLocalizedDurationShort(
                      context,
                      record.durationMinutes,
                    ),
                    style: TextStyle(
                      color: appPalette.onPrimary,
                      fontSize: 31,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    sleepLocalizedDate(context, record.wakeUpAt),
                    style: TextStyle(
                      color: appPalette.onPrimary.withValues(alpha: 0.92),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SleepQualityBadge(quality: record.quality),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SleepCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: <Widget>[
                  _DetailLine(
                    icon: Icons.bedtime_rounded,
                    label: sleepTextFor(context, 'Bedtime', 'وقت النوم'),
                    value: sleepLocalizedTime(context, record.startAt),
                  ),
                  Divider(height: 1, color: sleepBorder),
                  _DetailLine(
                    icon: Icons.alarm_rounded,
                    label: sleepTextFor(
                      context,
                      'Wake Up Time',
                      'وقت الاستيقاظ',
                    ),
                    value: sleepLocalizedTime(context, record.wakeUpAt),
                  ),
                  Divider(height: 1, color: sleepBorder),
                  _DetailLine(
                    icon: Icons.hourglass_bottom_rounded,
                    label: sleepTextFor(context, 'Sleep Duration', 'مدة النوم'),
                    value: sleepLocalizedDuration(
                      context,
                      record.durationMinutes,
                    ),
                  ),
                  Divider(height: 1, color: sleepBorder),
                  _DetailLine(
                    icon: Icons.equalizer_rounded,
                    label: sleepTextFor(context, 'Sleep Quality', 'جودة النوم'),
                    value: sleepQualityText(context, record.quality),
                  ),
                ],
              ),
            ),
            if (record.notes.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              SleepCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const SleepIconTile(
                          icon: Icons.description_outlined,
                          size: 38,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          sleepTextFor(context, 'Notes', 'ملاحظات'),
                          style: TextStyle(
                            color: sleepText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      record.notes,
                      textDirection: sleepNotesDirection(record.notes),
                      style: TextStyle(color: sleepText, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.edit_rounded),
                    label: Text(sleepTextFor(context, 'Edit', 'تعديل')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: sleepBlue,
                      side: BorderSide(color: sleepBlue),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _delete(context),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(sleepTextFor(context, 'Delete', 'حذف')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: appPalette.red,
                      side: BorderSide(color: appPalette.red),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FormDateTile extends StatelessWidget {
  const _FormDateTile({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: SleepCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: <Widget>[
          const SleepIconTile(icon: Icons.calendar_month_rounded, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  sleepTextFor(context, 'Wake-up Date', 'تاريخ الاستيقاظ'),
                  style: TextStyle(
                    color: sleepText,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sleepLocalizedDate(context, date),
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.keyboard_arrow_down_rounded, color: sleepMuted),
        ],
      ),
    ),
  );
}

class _FormTimeTile extends StatelessWidget {
  const _FormTimeTile({
    required this.title,
    required this.time,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final TimeOfDay? time;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: SleepCard(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              SleepIconTile(icon: icon, size: 35),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            time?.format(context) ??
                sleepTextFor(context, 'Select time', 'اختر الوقت'),
            style: TextStyle(
              color: time == null ? sleepMuted : sleepText,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    ),
  );
}

class _QualityPicker extends StatelessWidget {
  const _QualityPicker({required this.selected, required this.onChanged});

  final SleepQuality selected;
  final ValueChanged<SleepQuality> onChanged;

  @override
  Widget build(BuildContext context) => SleepCard(
    padding: const EdgeInsets.all(12),
    child: GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 9,
      crossAxisSpacing: 9,
      childAspectRatio: 2.8,
      children: SleepQuality.values.map((quality) {
        final isSelected = selected == quality;
        final color = sleepQualityColor(quality);
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onChanged(quality),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: isSelected ? sleepPaleBlue : appPalette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? sleepBlue : sleepBorder,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(sleepQualityIcon(quality), color: color, size: 21),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    sleepQualityText(context, quality),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? sleepBlue : sleepText,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle_rounded, color: sleepBlue, size: 17),
              ],
            ),
          ),
        );
      }).toList(),
    ),
  );
}

class _HistoryRecordCard extends StatelessWidget {
  const _HistoryRecordCard({required this.record, required this.onTap});

  final SleepRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(19),
    onTap: onTap,
    child: SleepCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: Row(
        children: <Widget>[
          const SleepIconTile(icon: Icons.nights_stay_rounded, size: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  sleepLocalizedDate(context, record.wakeUpAt),
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sleepLocalizedDurationShort(context, record.durationMinutes),
                  style: TextStyle(
                    color: sleepText,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 9,
                  runSpacing: 4,
                  children: <Widget>[
                    _TinyTime(
                      icon: Icons.bedtime_rounded,
                      value: sleepLocalizedTime(context, record.startAt),
                    ),
                    _TinyTime(
                      icon: Icons.alarm_rounded,
                      value: sleepLocalizedTime(context, record.wakeUpAt),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              SleepQualityBadge(quality: record.quality),
              const SizedBox(height: 7),
              Icon(Icons.chevron_right_rounded, color: sleepMuted),
            ],
          ),
        ],
      ),
    ),
  );
}

class _TinyTime extends StatelessWidget {
  const _TinyTime({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Icon(icon, size: 14, color: sleepMuted),
      const SizedBox(width: 4),
      Text(
        value,
        style: TextStyle(
          color: sleepMuted,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      children: <Widget>[
        SleepIconTile(icon: icon, size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: sleepText,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: sleepText,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

class _SleepErrorState extends StatelessWidget {
  const _SleepErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.cloud_off_rounded, color: sleepMuted, size: 38),
          const SizedBox(height: 10),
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
    ),
  );
}
