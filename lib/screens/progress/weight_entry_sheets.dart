part of 'weight_tracking_screen.dart';

class _WeightEntrySheet extends StatefulWidget {
  const _WeightEntrySheet({required this.repository, this.entry});

  final WeightRepository repository;
  final WeightEntry? entry;

  @override
  State<_WeightEntrySheet> createState() => _WeightEntrySheetState();
}

class _WeightEntrySheetState extends State<_WeightEntrySheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.entry == null ? '' : appWeightValue(widget.entry!.weightKg),
  );
  late DateTime _date = widget.entry?.recordedAt ?? DateTime.now();
  bool _saving = false;
  String? _error;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked == null) return;
    if (!mounted) return;
    setState(() => _date = picked);
  }

  Future<void> _save() async {
    // The field asks in the unit the user picked and the record is stored in
    // kilograms, so the typed value is converted before it is checked.
    final UnitPreferences units = UnitPreferences.current;
    final double? value = appWeightFromInput(_controller.text);
    if (value == null || value < weightMinKg || value > weightMaxKg) {
      setState(() {
        _error = trArgs(
          context,
          units.metric
              ? 'progressWeightRangeError'
              : 'progressWeightRangeErrorLb',
          units.metric
              ? <String>['${weightMinKg.toInt()}', '${weightMaxKg.toInt()}']
              : <String>[
                  '${units.fromKilograms(weightMinKg).round()}',
                  '${units.fromKilograms(weightMaxKg).round()}',
                ],
        );
      });
      return;
    }
    final today = DateTime.now();
    if (weightDateOnly(_date).isAfter(weightDateOnly(today))) {
      setState(() {
        _error = tr(context, 'theDateCannotBeInTheFuture');
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (widget.entry == null) {
        await widget.repository.addEntry(weightKg: value, recordedAt: _date);
      } else {
        await widget.repository.updateEntry(
          widget.entry!.copyWith(weightKg: value, recordedAt: _date),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      AppLog.warn('lib/screens/progress/weight_tracking_screen.dart', error);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr(context, 'couldNotSaveThisMeasurementTryAgain');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: appPalette.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 18),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: appPalette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.entry == null
                    ? tr(context, 'addWeight')
                    : tr(context, 'editWeight'),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tr(
                  context,
                  appWeightSentenceKey('weightInKg', 'weightInLb'),
                ),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: InputDecoration(
                  hintText: appWeightValue(86.4),
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _pickDate,
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: appPalette.fieldFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 17,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        tr(context, 'measurementDate'),
                        style: TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 13,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        weightFormatDate(_date, isArabic: _isArabic),
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: Text(tr(context, 'cancel')),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: appPalette.surface,
                                ),
                              )
                            : Text(tr(context, 'save')),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeightTargetSheet extends StatefulWidget {
  const _WeightTargetSheet({
    required this.repository,
    required this.currentTargetKg,
  });

  final WeightRepository repository;
  final double? currentTargetKg;

  @override
  State<_WeightTargetSheet> createState() => _WeightTargetSheetState();
}

class _WeightTargetSheetState extends State<_WeightTargetSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.currentTargetKg == null
        ? ''
        : appWeightValue(widget.currentTargetKg!),
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save({bool clear = false}) async {
    if (clear) {
      await widget.repository.setTargetWeightKg(null);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      return;
    }
    // The field asks in the unit the user picked and the record is stored in
    // kilograms, so the typed value is converted before it is checked.
    final UnitPreferences units = UnitPreferences.current;
    final double? value = appWeightFromInput(_controller.text);
    if (value == null || value < weightMinKg || value > weightMaxKg) {
      setState(() {
        _error = trArgs(
          context,
          units.metric
              ? 'progressWeightRangeError'
              : 'progressWeightRangeErrorLb',
          units.metric
              ? <String>['${weightMinKg.toInt()}', '${weightMaxKg.toInt()}']
              : <String>[
                  '${units.fromKilograms(weightMinKg).round()}',
                  '${units.fromKilograms(weightMaxKg).round()}',
                ],
        );
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.setTargetWeightKg(value);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      AppLog.warn('lib/screens/progress/weight_tracking_screen.dart', error);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr(context, 'couldNotSaveTheTargetTryAgain');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: appPalette.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 18),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: appPalette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tr(context, 'targetWeight2'),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  context,
                  'progressIsMeasuredFromYourStartingWeightTowardThisNumber',
                ),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tr(
                  context,
                  appWeightSentenceKey('targetInKg', 'targetInLb'),
                ),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: InputDecoration(
                  hintText: appWeightValue(80.0),
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _saving ? null : () => _save(),
                  child: _saving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: appPalette.surface,
                          ),
                        )
                      : Text(tr(context, 'saveTarget2')),
                ),
              ),
              if (widget.currentTargetKg != null) ...<Widget>[
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _saving ? null : () => _save(clear: true),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(tr(context, 'removeTarget')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One point on the weight line.
