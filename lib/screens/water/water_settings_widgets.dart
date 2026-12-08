part of 'water_support_screens.dart';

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
