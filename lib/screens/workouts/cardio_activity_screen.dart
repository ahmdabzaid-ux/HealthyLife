import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/cardio_session.dart';
import '../../models/weight_entry.dart';
import '../../models/workout_models.dart';
import '../../services/cardio_session_repository.dart';
import '../../services/local_cardio_session_repository.dart';
import '../../services/local_weight_repository.dart';
import '../../services/weight_repository.dart';
import 'cardio_math.dart';
import 'cardio_ui.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

/// One cardio activity: what it is, and the form that logs a session of it.
class CardioActivityScreen extends StatefulWidget {
  const CardioActivityScreen({
    super.key,
    required this.activity,
    this.session,
    this.cardioRepository,
    this.weightRepository,
    this.today,
  });

  final CardioActivity activity;

  /// The session being edited, or null when logging a new one.
  final CardioSession? session;

  final CardioSessionRepository? cardioRepository;
  final WeightRepository? weightRepository;
  final DateTime? today;

  @override
  State<CardioActivityScreen> createState() => _CardioActivityScreenState();
}

class _CardioActivityScreenState extends State<CardioActivityScreen> {
  late final CardioSessionRepository _cardio;
  late final WeightRepository _weights;
  final TextEditingController _distance = TextEditingController();

  int _minutes = cardioDefaultSessionMinutes;
  late DateTime _day;
  double? _weightKg;
  List<CardioSession> _all = <CardioSession>[];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  DateTime get _today {
    final now = widget.today ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _isEditing => widget.session != null;

  @override
  void initState() {
    super.initState();
    _cardio = widget.cardioRepository ?? LocalCardioSessionRepository();
    _weights = widget.weightRepository ?? LocalWeightRepository();
    final existing = widget.session;
    if (existing != null) {
      _minutes = existing.minutes;
      _day = DateTime(
        existing.recordedAt.year,
        existing.recordedAt.month,
        existing.recordedAt.day,
      );
      if (existing.distanceKm != null) {
        _distance.text = existing.distanceKm!.toStringAsFixed(
          existing.distanceKm! % 1 == 0 ? 0 : 1,
        );
      }
    } else {
      _day = _today;
    }
    _load();
  }

  @override
  void dispose() {
    _distance.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sessions = await _cardio.getSessions();
    List<WeightEntry> entries = <WeightEntry>[];
    try {
      entries = await _weights.getEntries();
    } catch (error) {
      AppLog.warn('lib/screens/workouts/cardio_activity_screen.dart', error);
      entries = <WeightEntry>[];
    }
    if (!mounted) return;
    setState(() {
      _all = sessions;
      _weightKg = entries.isEmpty ? null : entries.first.weightKg;
      _loading = false;
    });
  }

  int? get _calories => cardioCalories(
    met: widget.activity.met,
    weightKg: _weightKg,
    minutes: _minutes,
  );

  bool get _overCap => cardioWouldExceedCap(
    _all,
    _day,
    _minutes,
    replacing: widget.session,
  );

  int get _remaining => cardioRemainingMinutes(
    _all.where((session) => session.id != widget.session?.id).toList(),
    _day,
  );

  void _setMinutes(int minutes) {
    final clamped = minutes.clamp(
      cardioMinSessionMinutes,
      cardioMaxSessionMinutes,
    );
    setState(() {
      _minutes = clamped;
      _error = null;
    });
  }

  double? get _distanceKm {
    final raw = _distance.text.trim();
    if (raw.isEmpty) return null;
    final value = double.tryParse(raw.replaceAll(',', '.'));
    if (value == null || value <= 0) return null;
    return value;
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: _today.subtract(const Duration(days: 365)),
      lastDate: _today,
    );
    if (picked == null) return;
    setState(() {
      _day = DateTime(picked.year, picked.month, picked.day);
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_overCap) {
      setState(() {
        _error = workoutText(
          context,
          'That would pass the 300 minute daily limit. '
              '$_remaining minutes are left on this day.',
          'بهذه الطريقة ستتجاوز حد 300 دقيقة في اليوم. '
              'المتبقي في هذا اليوم $_remaining دقيقة.',
        );
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final existing = widget.session;
    final session = CardioSession(
      id: existing?.id ?? 'cardio-${DateTime.now().microsecondsSinceEpoch}',
      activityId: widget.activity.id,
      activityTitleEn: widget.activity.titleEn,
      activityTitleAr: widget.activity.titleAr,
      minutes: _minutes,
      recordedAt: _day,
      met: widget.activity.met,
      distanceKm: _distanceKm,
      calories: _calories,
      weightKg: _weightKg,
    );
    await _cardio.saveSession(session);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final activity = widget.activity;
    final isArabic = workoutIsArabic(context);
    final calories = _calories;

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: cardioActivityTitle(context, activity),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: appPalette.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: WorkoutColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: WorkoutColors.paleBlue,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              activity.icon,
                              color: WorkoutColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  cardioActivityTitle(context, activity),
                                  style: TextStyle(
                                    color: WorkoutColors.text,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  cardioActivityDescription(context, activity),
                                  style: TextStyle(
                                    color: WorkoutColors.muted,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          CardioTag(
                            label: cardioCategoryLabel(context, activity.category),
                            icon: switch (activity.category) {
                              CardioCategory.indoor => Icons.home_rounded,
                              CardioCategory.outdoor => Icons.park_rounded,
                              CardioCategory.bodyweight =>
                                Icons.accessibility_new_rounded,
                            },
                          ),
                          CardioTag(
                            label: cardioIntensityLabel(
                              context,
                              activity.intensity,
                            ),
                            color: cardioIntensityText(activity.intensity),
                            background: cardioIntensityFill(activity.intensity),
                          ),
                          CardioTag(
                            label: cardioLevelLabel(context, activity.level),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _metaRow(
                        Icons.flag_outlined,
                        workoutText(context, 'Goal', 'الهدف'),
                        cardioActivityGoal(context, activity),
                      ),
                      const SizedBox(height: 7),
                      _metaRow(
                        Icons.timer_outlined,
                        workoutText(context, 'Suggested', 'المدة المقترحة'),
                        cardioDurationRange(context, activity),
                      ),
                      const SizedBox(height: 7),
                      _metaRow(
                        Icons.speed_rounded,
                        workoutText(context, 'MET', 'معامل الجهد'),
                        workoutNumericRange(
                          '${activity.met.toStringAsFixed(1)} '
                          '\u00b7 Compendium ${activity.metCode}',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                WorkoutSectionTitle(
                  title: workoutText(
                    context,
                    _isEditing ? 'Edit session' : 'Log a session',
                    _isEditing ? 'تعديل الجلسة' : 'سجّل جلسة',
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: appPalette.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: WorkoutColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _fieldLabel(
                        workoutText(context, 'Duration', 'المدة'),
                      ),
                      const SizedBox(height: 8),
                      _minutesStepper(isArabic),
                      const SizedBox(height: 14),
                      _fieldLabel(
                        workoutText(context, 'Distance (optional)', 'المسافة (اختياري)'),
                      ),
                      const SizedBox(height: 8),
                      _distanceField(isArabic),
                      const SizedBox(height: 14),
                      _fieldLabel(workoutText(context, 'Day', 'اليوم')),
                      const SizedBox(height: 8),
                      _dayRow(),
                      const SizedBox(height: 16),
                      _caloriesPreview(calories, isArabic),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: cardioHighText,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: _saving ? null : _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: appPalette.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            workoutText(
                              context,
                              _isEditing ? 'Save changes' : 'Save session',
                              _isEditing ? 'حفظ التعديل' : 'حفظ الجلسة',
                            ),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        workoutText(
                          context,
                          'The calories are an estimate from the activity MET '
                              'and your last recorded weight. Nothing is sent '
                              'to a server.',
                          'السعرات تقديرية من معامل الجهد ومن آخر وزن سجلته. '
                              'لا يُرسَل أي شيء إلى أي خادم.',
                        ),
                        style: TextStyle(
                          color: WorkoutColors.muted,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _metaRow(IconData icon, String label, String value) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: WorkoutColors.muted),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(color: WorkoutColors.muted, fontSize: 13),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WorkoutColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: WorkoutColors.text,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _minutesStepper(bool isArabic) {
    return Row(
      children: <Widget>[
        _stepButton(
          icon: Icons.remove_rounded,
          tooltip: workoutText(context, 'Less', 'أقل'),
          onTap: _minutes <= cardioMinSessionMinutes
              ? null
              : () => _setMinutes(_minutes - 5),
        ),
        Expanded(
          child: Column(
            children: <Widget>[
              Text(
                workoutMinutesLabel(context, _minutes),
                style: TextStyle(
                  color: WorkoutColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                workoutText(
                  context,
                  '5 to 300 minutes',
                  'من 5 لـ 300 دقيقة',
                ),
                style: TextStyle(
                  color: WorkoutColors.muted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        _stepButton(
          icon: Icons.add_rounded,
          tooltip: workoutText(context, 'More', 'أكثر'),
          onTap: _minutes >= cardioMaxSessionMinutes
              ? null
              : () => _setMinutes(_minutes + 5),
        ),
      ],
    );
  }

  Widget _stepButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor: onTap == null
              ? appPalette.track
              : WorkoutColors.paleBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(
          icon,
          size: 20,
          color: onTap == null ? WorkoutColors.border : WorkoutColors.primary,
        ),
      ),
    );
  }

  Widget _distanceField(bool isArabic) {
    return TextField(
      controller: _distance,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
      ],
      style: TextStyle(color: WorkoutColors.text, fontSize: 13),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: appPalette.background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        hintText: workoutText(context, 'e.g. 3.5 km', 'مثال 3.5 كم'),
        hintStyle: TextStyle(color: WorkoutColors.muted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: WorkoutColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: WorkoutColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: WorkoutColors.primary),
        ),
      ),
    );
  }

  Widget _dayRow() {
    return Material(
      color: appPalette.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _pickDay,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: WorkoutColors.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.calendar_today_rounded,
                size: 15,
                color: WorkoutColors.muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  workoutLocalizedDate(context, _day),
                  style: TextStyle(
                    color: WorkoutColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                workoutText(context, 'Change', 'تغيير'),
                style: TextStyle(
                  color: WorkoutColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _caloriesPreview(int? calories, bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: calories == null ? appPalette.background : cardioSuccessFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.local_fire_department_rounded,
            size: 20,
            color: calories == null ? WorkoutColors.muted : cardioSuccess,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  calories == null
                      ? '\u2014'
                      : workoutText(
                          context,
                          '$calories kcal',
                          '$calories سعرة',
                        ),
                  style: TextStyle(
                    color: calories == null
                        ? WorkoutColors.muted
                        : cardioSuccess,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  calories == null
                      ? workoutText(
                          context,
                          'Log your weight to work out the calories.',
                          'سجّل وزنك لنحسب السعرات.',
                        )
                      : workoutText(
                          context,
                          'Estimated from ${_weightKg!.toStringAsFixed(1)} kg',
                          'تقديري على أساس ${_weightKg!.toStringAsFixed(1)} كجم',
                        ),
                  style: TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
