part of 'nutrition_support_screens.dart';

class NutritionWeeklySummaryScreen extends StatefulWidget {
  const NutritionWeeklySummaryScreen({
    super.key,
    required this.repository,
    required this.endDate,
  });
  final NutritionRepository repository;
  final DateTime endDate;

  @override
  State<NutritionWeeklySummaryScreen> createState() =>
      _NutritionWeeklySummaryScreenState();
}

class _NutritionWeeklySummaryScreenState
    extends State<NutritionWeeklySummaryScreen> {
  bool _loading = true;
  bool _failed = false;
  List<List<NutritionLogEntry>> _days = <List<NutritionLogEntry>>[];
  NutritionTargets? _targets;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Calendar day [indexFromOldest] of the week, counted from the end date.
  /// Built from year/month/day so a DST change cannot shift the window.
  DateTime _dayAt(int indexFromOldest) => DateTime(
    widget.endDate.year,
    widget.endDate.month,
    widget.endDate.day - (6 - indexFromOldest),
  );

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      final end = DateTime(
        widget.endDate.year,
        widget.endDate.month,
        widget.endDate.day + 1,
      );
      final start = DateTime(end.year, end.month, end.day - 7);
      final entries = await widget.repository.getEntriesBetween(start, end);
      final days = <List<NutritionLogEntry>>[];
      for (var i = 0; i < 7; i++) {
        final date = _dayAt(i);
        days.add(
          entries
              .where(
                (entry) =>
                    nutritionDateKey(entry.date) == nutritionDateKey(date),
              )
              .toList(),
        );
      }
      final targets = await widget.repository.getTargetsForDate(_dayAt(6));
      if (!mounted) return;
      setState(() {
        _days = days;
        _targets = targets;
        _loading = false;
      });
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  double _calories(List<NutritionLogEntry> entries) => entries
      .map((entry) => entry.nutrientsSnapshot.caloriesKcal)
      .whereType<double>()
      .fold<double>(0, (a, b) => a + b);

  double? _macroAverage(double? Function(NutritionValues) pick) {
    final completeDays = _days
        .where(
          (day) =>
              day.isNotEmpty &&
              day.every((entry) => pick(entry.nutrientsSnapshot) != null),
        )
        .toList();
    if (completeDays.isEmpty) return null;
    final totals = completeDays.map(
      (day) => day
          .map((entry) => pick(entry.nutrientsSnapshot)!)
          .fold<double>(0, (a, b) => a + b),
    );
    return totals.fold<double>(0, (a, b) => a + b) / completeDays.length;
  }

  int _completeMacroDays(double? Function(NutritionValues) pick) => _days
      .where(
        (day) =>
            day.isNotEmpty &&
            day.every((entry) => pick(entry.nutrientsSnapshot) != null),
      )
      .length;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final loggedDays = _days.where((day) => day.isNotEmpty).length;
    final totals = _days.where((day) => day.isNotEmpty).map(_calories).toList();
    final average = totals.isEmpty
        ? 0.0
        : totals.fold<double>(0, (a, b) => a + b) / totals.length;
    final maxValue = <double>[
      (_targets?.caloriesKcal ?? 0),
      ...totals,
    ].fold<double>(1, (a, b) => b > a ? b : a);
    return Theme(
      data: nutritionTheme(),
      child: Scaffold(
        appBar: AppPageHeader(
          title: nutritionTextFor(context, 'Weekly Summary', 'الملخص الأسبوعي'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _failed
            ? Center(
                child: NutritionErrorState(
                  message: nutritionTextFor(
                    context,
                    'Could not load this week.',
                    'تعذر تحميل هذا الأسبوع. حاول مرة أخرى.',
                  ),
                  onRetry: _load,
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  NutritionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${nutritionFormatDate(context, _dayAt(0))} – ${nutritionFormatDate(context, _dayAt(6))}',
                          style: TextStyle(color: nutritionMuted, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _summaryValue(
                                nutritionTextFor(
                                  context,
                                  'Daily average',
                                  'المتوسط اليومي',
                                ),
                                nutritionAmount(context, average, 'kcal'),
                              ),
                            ),
                            Expanded(
                              child: _summaryValue(
                                nutritionTextFor(
                                  context,
                                  'Days logged',
                                  'أيام مسجلة',
                                ),
                                nutritionFraction(context, loggedDays, 7),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          nutritionTextFor(
                            context,
                            'Average uses days with recorded entries only. A day without records is not treated as confirmed zero intake.',
                            'المتوسط يحسب الأيام التي بها سجلات فقط. اليوم الفارغ لا يُعتبر يومًا مؤكدًا باستهلاك صفر.',
                          ),
                          style: TextStyle(color: nutritionMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  NutritionSectionTitle(
                    nutritionTextFor(
                      context,
                      'Calories by day',
                      'السعرات حسب اليوم',
                    ),
                  ),
                  NutritionCard(
                    child: SizedBox(
                      height: 220,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List<Widget>.generate(7, (index) {
                          final date = _dayAt(index);
                          final calories = _calories(_days[index]);
                          final ratio = calories / maxValue;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: <Widget>[
                                  Text(
                                    _days[index].isEmpty
                                        ? '—'
                                        : nutritionNumber(calories),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: nutritionMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    height: 145 * ratio.clamp(0.02, 1.0),
                                    decoration: BoxDecoration(
                                      color: _days[index].isEmpty
                                          ? nutritionBorder
                                          : nutritionBlue.withValues(
                                              alpha: 0.75,
                                            ),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    nutritionWeekdayLetter(context, date),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: nutritionText,
                                    ),
                                  ),
                                  Text(
                                    date.day.toString(),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: nutritionMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  NutritionSectionTitle(
                    nutritionTextFor(
                      context,
                      'Average Macros',
                      'متوسط الماكروز',
                    ),
                  ),
                  NutritionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _summaryValue(
                                nutritionTextFor(context, 'Protein', 'بروتين'),
                                nutritionAmount(
                                  context,
                                  _macroAverage((value) => value.proteinG),
                                  'g',
                                  decimals: 1,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _summaryValue(
                                nutritionTextFor(
                                  context,
                                  'Carbs',
                                  'كربوهيدرات',
                                ),
                                nutritionAmount(
                                  context,
                                  _macroAverage((value) => value.carbsG),
                                  'g',
                                  decimals: 1,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _summaryValue(
                                nutritionTextFor(context, 'Fat', 'دهون'),
                                nutritionAmount(
                                  context,
                                  _macroAverage((value) => value.fatG),
                                  'g',
                                  decimals: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          nutritionTextFor(
                            context,
                            'A macro average includes only logged days where every entry has that nutrient. Complete days: protein ${_completeMacroDays((value) => value.proteinG)}/7, carbs ${_completeMacroDays((value) => value.carbsG)}/7, fat ${_completeMacroDays((value) => value.fatG)}/7.',
                            'يُحسب متوسط الماكرو من الأيام المسجلة التي تتوفر فيها القيمة لكل عنصر. الأيام المكتملة: البروتين ${nutritionRatio(context, _completeMacroDays((value) => value.proteinG), 7)}، الكربوهيدرات ${nutritionRatio(context, _completeMacroDays((value) => value.carbsG), 7)}، الدهون ${nutritionRatio(context, _completeMacroDays((value) => value.fatG), 7)}.',
                          ),
                          style: TextStyle(
                            color: nutritionMuted,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  NutritionSectionTitle(
                    nutritionTextFor(
                      context,
                      'Daily records',
                      'السجلات اليومية',
                    ),
                  ),
                  NutritionCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: _days.asMap().entries.map((pair) {
                        final date = _dayAt(pair.key);
                        final entries = pair.value;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: nutritionPaleBlue,
                            foregroundColor: nutritionBlue,
                            child: Text('${date.day}'),
                          ),
                          title: Text(
                            nutritionFormatDate(context, date),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: nutritionText,
                            ),
                          ),
                          subtitle: Text(
                            entries.isEmpty
                                ? nutritionTextFor(
                                    context,
                                    'No entries recorded',
                                    'لا توجد سجلات',
                                  )
                                : '${nutritionCountText(context, entries.length, nutritionEntriesNoun)}${entries.any((item) => item.nutrientsSnapshot.proteinG == null || item.nutrientsSnapshot.carbsG == null || item.nutrientsSnapshot.fatG == null) ? ' · ${nutritionTextFor(context, 'partial nutrients', 'بيانات غذائية جزئية')}' : ''}',
                          ),
                          trailing: Text(
                            entries.isEmpty
                                ? '—'
                                : nutritionAmount(
                                    context,
                                    _calories(entries),
                                    'kcal',
                                  ),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _summaryValue(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(label, style: TextStyle(color: nutritionMuted, fontSize: 13)),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          color: nutritionText,
          fontWeight: FontWeight.w900,
          fontSize: 19,
        ),
      ),
    ],
  );
}

class NutritionCopyEntriesScreen extends StatefulWidget {
  const NutritionCopyEntriesScreen({
    super.key,
    required this.repository,
    required this.sourceDate,
    this.sourceMealId,
  });
  final NutritionRepository repository;
  final DateTime sourceDate;
  final String? sourceMealId;

  @override
  State<NutritionCopyEntriesScreen> createState() =>
      _NutritionCopyEntriesScreenState();
}

class _NutritionCopyEntriesScreenState
    extends State<NutritionCopyEntriesScreen> {
  late DateTime _sourceDate;
  late DateTime _destinationDate;
  late String _sourceMeal;
  String _destinationMeal = 'breakfast';
  bool _copyDay = false;
  bool _loading = false;
  final Set<String> _selectedMeals = <String>{...nutritionMealIds};

  @override
  void initState() {
    super.initState();
    _sourceDate = nutritionDateOnly(widget.sourceDate);
    // The home screen cannot open a future day, so copying into one would hide
    // the new entries. Keep the destination on or before today.
    final today = nutritionDateOnly(DateTime.now());
    final next = DateTime(
      _sourceDate.year,
      _sourceDate.month,
      _sourceDate.day + 1,
    );
    _destinationDate = next.isAfter(today)
        ? DateTime(_sourceDate.year, _sourceDate.month, _sourceDate.day - 1)
        : next;
    _sourceMeal = widget.sourceMealId ?? 'breakfast';
    _copyDay = widget.sourceMealId == null;
  }

  Future<void> _changeDate(bool source) async {
    final current = source ? _sourceDate : _destinationDate;
    final picked = await _pickNutritionDate(context, current);
    if (picked == null || !mounted) return;
    setState(() {
      if (source) {
        _sourceDate = picked;
      } else {
        _destinationDate = picked;
      }
    });
  }

  Future<void> _copy() async {
    if (nutritionDateKey(_sourceDate) == nutritionDateKey(_destinationDate)) {
      _nutritionMessage(
        context,
        nutritionTextFor(
          context,
          'Choose a different destination date.',
          'اختر تاريخًا مختلفًا للوجهة.',
        ),
      );
      return;
    }
    if (_destinationDate.isAfter(nutritionDateOnly(DateTime.now()))) {
      _nutritionMessage(
        context,
        nutritionTextFor(
          context,
          'The destination date cannot be in the future.',
          'لا يمكن أن يكون تاريخ الوجهة في المستقبل.',
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final count = _copyDay
          ? await widget.repository.copyDay(
              sourceDate: _sourceDate,
              destinationDate: _destinationDate,
              mealIds: _selectedMeals,
            )
          : await widget.repository.copyMeal(
              sourceDate: _sourceDate,
              sourceMealId: _sourceMeal,
              destinationDate: _destinationDate,
              destinationMealId: _destinationMeal,
            );
      if (!mounted) return;
      _nutritionMessage(
        context,
        count == 0
            ? nutritionTextFor(
                context,
                'No entries were available to copy.',
                'لا توجد سجلات لنسخها.',
              )
            : '${nutritionCountText(context, count, nutritionEntriesNoun)} ${nutritionTextFor(context, 'copied.', 'تم نسخها.')}',
      );
      if (count > 0) Navigator.of(context).pop();
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (mounted) {
        _nutritionMessage(
          context,
          nutritionTextFor(
            context,
            'Could not copy the entries. Try again.',
            'تعذر نسخ السجلات. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _dateButton(String label, DateTime date, VoidCallback onTap) =>
      ListTile(
        onTap: onTap,
        contentPadding: EdgeInsets.zero,
        title: Text(
          label,
          style: TextStyle(color: nutritionMuted, fontSize: 13),
        ),
        subtitle: Text(
          nutritionFormatDate(context, date),
          style: TextStyle(
            color: nutritionText,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        trailing: Icon(Icons.calendar_month_rounded, color: nutritionBlue),
      );

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(context, 'Copy Food Log', 'نسخ سجل التغذية'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          NutritionCard(
            child: Column(
              children: <Widget>[
                _dateButton(
                  nutritionTextFor(context, 'From date', 'من تاريخ'),
                  _sourceDate,
                  () => _changeDate(true),
                ),
                const Divider(),
                _dateButton(
                  nutritionTextFor(context, 'To date', 'إلى تاريخ'),
                  _destinationDate,
                  () => _changeDate(false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NutritionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Copy the whole day',
                      'نسخ اليوم بالكامل',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  value: _copyDay,
                  onChanged: (value) => setState(() => _copyDay = value),
                ),
                if (_copyDay) ...<Widget>[
                  Text(
                    nutritionTextFor(
                      context,
                      'Select meals to copy',
                      'حدد الوجبات المراد نسخها',
                    ),
                    style: TextStyle(color: nutritionMuted),
                  ),
                  ...nutritionMealIds.map(
                    (id) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(nutritionFormatMeal(id, context)),
                      value: _selectedMeals.contains(id),
                      onChanged: (value) => setState(() {
                        if (value == true) {
                          _selectedMeals.add(id);
                        } else {
                          _selectedMeals.remove(id);
                        }
                      }),
                    ),
                  ),
                ] else ...<Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: _sourceMeal,
                    decoration: InputDecoration(
                      labelText: nutritionTextFor(
                        context,
                        'Meal to copy',
                        'الوجبة المراد نسخها',
                      ),
                    ),
                    items: nutritionMealIds
                        .map(
                          (id) => DropdownMenuItem(
                            value: id,
                            child: Text(nutritionFormatMeal(id, context)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _sourceMeal = value);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _destinationMeal,
                    decoration: InputDecoration(
                      labelText: nutritionTextFor(
                        context,
                        'Destination meal',
                        'الوجبة المستهدفة',
                      ),
                    ),
                    items: nutritionMealIds
                        .map(
                          (id) => DropdownMenuItem(
                            value: id,
                            child: Text(nutritionFormatMeal(id, context)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _destinationMeal = value);
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          NutritionPrimaryButton(
            onPressed: _loading ? null : _copy,
            icon: Icons.copy_rounded,
            label: _loading
                ? nutritionTextFor(context, 'Copying…', 'جارٍ النسخ…')
                : nutritionTextFor(context, 'Copy Entries', 'نسخ السجلات'),
          ),
        ],
      ),
    ),
  );
}

class NutritionSavedMealsScreen extends StatefulWidget {
  const NutritionSavedMealsScreen({
    super.key,
    required this.repository,
    required this.date,
  });
  final NutritionRepository repository;
  final DateTime date;

  @override
  State<NutritionSavedMealsScreen> createState() =>
      _NutritionSavedMealsScreenState();
}

class _NutritionSavedMealsScreenState extends State<NutritionSavedMealsScreen> {
  bool _loading = true;
  bool _failed = false;
  List<SavedNutritionMeal> _meals = <SavedNutritionMeal>[];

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
      final meals = await widget.repository.getSavedMeals();
      if (mounted) {
        setState(() {
          _meals = meals;
          _loading = false;
        });
      }
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  Future<void> _log(SavedNutritionMeal meal) async {
    String mealId = 'breakfast';
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
            nutritionTextFor(
              dialogContext,
              'Add saved meal to',
              'إضافة الوجبة المحفوظة إلى',
            ),
          ),
          content: DropdownButtonFormField<String>(
            initialValue: mealId,
            items: nutritionMealIds
                .map(
                  (id) => DropdownMenuItem(
                    value: id,
                    child: Text(nutritionFormatMeal(id, dialogContext)),
                  ),
                )
                .toList(),
            // Without setDialogState the dropdown showed the old meal even after a pick.
            onChanged: (value) {
              if (value != null) setDialogState(() => mealId = value);
            },
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(nutritionTextFor(dialogContext, 'Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, mealId),
              child: Text(nutritionTextFor(dialogContext, 'Add', 'إضافة')),
            ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    try {
      await widget.repository.logSavedMeal(
        savedMealId: meal.id,
        date: widget.date,
        mealId: selected,
      );
      if (mounted) {
        _nutritionMessage(
          context,
          nutritionTextFor(
            context,
            'Saved meal added.',
            'تمت إضافة الوجبة المحفوظة.',
          ),
        );
      }
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (mounted) {
        _nutritionMessage(
          context,
          nutritionTextFor(
            context,
            'Could not add this saved meal. Try again.',
            'تعذرت إضافة الوجبة المحفوظة. حاول مرة أخرى.',
          ),
        );
      }
    }
  }

  Future<void> _createFromToday() async {
    String mealId = 'breakfast';
    var autoName = true;
    String defaultName(String id) => nutritionTextFor(
      context,
      'My ${nutritionFormatMeal(id, context)}',
      'وجبة ${nutritionFormatMeal(id, context)}',
    );
    final nameController = TextEditingController(text: defaultName(mealId));
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
            nutritionTextFor(
              dialogContext,
              'Save a logged meal',
              'حفظ وجبة مسجلة',
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: nameController,
                onChanged: (_) => autoName = false,
                decoration: InputDecoration(
                  labelText: nutritionTextFor(
                    dialogContext,
                    'Template name',
                    'اسم القالب',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: mealId,
                items: nutritionMealIds
                    .map(
                      (id) => DropdownMenuItem(
                        value: id,
                        child: Text(nutritionFormatMeal(id, dialogContext)),
                      ),
                    )
                    .toList(),
                // Keep the default name in step with the chosen meal until the user edits it.
                onChanged: (value) {
                  if (value == null) return;
                  setDialogState(() {
                    mealId = value;
                    if (autoName) nameController.text = defaultName(value);
                  });
                },
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(nutritionTextFor(dialogContext, 'Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, <String, String>{
                'name': nameController.text.trim(),
                'meal': mealId,
              }),
              child: Text(nutritionTextFor(dialogContext, 'Save', 'حفظ')),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    if (result == null || result['name']!.isEmpty) return;
    try {
      await widget.repository.saveMealTemplate(
        name: result['name']!,
        sourceDate: widget.date,
        sourceMealId: result['meal']!,
      );
      await _load();
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (mounted) {
        _nutritionMessage(
          context,
          nutritionTextFor(
            context,
            'That meal has no entries to save.',
            'لا توجد سجلات في هذه الوجبة لحفظها.',
          ),
        );
      }
    }
  }

  Future<void> _delete(SavedNutritionMeal meal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          nutritionTextFor(
            context,
            'Delete saved item?',
            'حذف العنصر المحفوظ؟',
          ),
        ),
        content: Text(meal.name),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(nutritionTextFor(context, 'Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(nutritionTextFor(context, 'Delete', 'حذف')),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await widget.repository.deleteSavedMeal(meal.id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(
          context,
          'Saved Meals & Recipes',
          'الوجبات والوصفات المحفوظة',
        ),
        actions: <Widget>[
          IconButton(
            onPressed: _createFromToday,
            tooltip: nutritionTextFor(
              context,
              'Save a logged meal',
              'حفظ وجبة مسجلة',
            ),
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
          ? Center(
              child: NutritionErrorState(
                message: nutritionTextFor(
                  context,
                  'Could not load your saved meals.',
                  'تعذر تحميل الوجبات المحفوظة. حاول مرة أخرى.',
                ),
                onRetry: _load,
              ),
            )
          : _meals.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                NutritionEmptyState(
                  title: nutritionTextFor(
                    context,
                    'No saved meals yet',
                    'لا توجد وجبات محفوظة',
                  ),
                  message: nutritionTextFor(
                    context,
                    'Save a logged meal as a reusable template, or build a recipe from foods available to your account.',
                    'احفظ وجبة مسجلة كقالب، أو أنشئ وصفة من الأطعمة المتاحة لحسابك.',
                  ),
                ),
                NutritionPrimaryButton(
                  onPressed: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => NutritionRecipeBuilderScreen(
                          repository: widget.repository,
                        ),
                      ),
                    );
                    await _load();
                  },
                  icon: Icons.menu_book_rounded,
                  label: nutritionTextFor(
                    context,
                    'Build Recipe',
                    'إنشاء وصفة',
                  ),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                NutritionPrimaryButton(
                  onPressed: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => NutritionRecipeBuilderScreen(
                          repository: widget.repository,
                        ),
                      ),
                    );
                    await _load();
                  },
                  icon: Icons.menu_book_rounded,
                  label: nutritionTextFor(
                    context,
                    'Build Recipe',
                    'إنشاء وصفة',
                  ),
                ),
                const SizedBox(height: 12),
                ..._meals.map(
                  (meal) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: NutritionCard(
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: nutritionPaleBlue,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              meal.isRecipe
                                  ? Icons.menu_book_rounded
                                  : Icons.restaurant_menu_rounded,
                              color: nutritionBlue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  meal.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: nutritionText,
                                  ),
                                ),
                                Text(
                                  nutritionCountText(
                                    context,
                                    meal.items.length,
                                    nutritionItemsNoun,
                                  ),
                                  style: TextStyle(
                                    color: nutritionMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: nutritionTextFor(
                              context,
                              'Add this food',
                              'إضافة هذا الطعام',
                            ),
                            onPressed: () => _log(meal),
                            icon: Icon(
                              Icons.add_circle_rounded,
                              color: nutritionBlue,
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'delete') _delete(meal);
                            },
                            itemBuilder: (_) => <PopupMenuEntry<String>>[
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  nutritionTextFor(context, 'Delete', 'حذف'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    ),
  );
}

class NutritionRecipeBuilderScreen extends StatefulWidget {
  const NutritionRecipeBuilderScreen({super.key, required this.repository});
  final NutritionRepository repository;

  @override
  State<NutritionRecipeBuilderScreen> createState() =>
      _NutritionRecipeBuilderScreenState();
}

class _NutritionRecipeBuilderScreenState
    extends State<NutritionRecipeBuilderScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _search = TextEditingController();
  List<FoodItem> _results = <FoodItem>[];
  final List<SavedNutritionMealItem> _items = <SavedNutritionMealItem>[];
  bool _loading = false;
  bool _failed = false;
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _name.dispose();
    _search.dispose();
    super.dispose();
  }

  void _searchFoods(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 250),
      () => _runSearch(query),
    );
  }

  Future<void> _runSearch(String query) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final results = await widget.repository.searchFoods(query);
      if (mounted) {
        setState(() {
          _results = results;
          _loading = false;
        });
      }
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (mounted) {
        setState(() {
          _results = <FoodItem>[];
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  Future<void> _addItem(FoodItem food) async {
    final servings = food.effectiveServings;
    FoodServingOption serving = servings.first;
    double quantity = 1;
    final quantityController = TextEditingController(text: '1');
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            food.nameFor(Localizations.localeOf(context).languageCode),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                initialValue: serving.id,
                items: servings
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.id,
                        child: Text(item.label),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id != null) {
                    setDialogState(
                      () => serving = servings.firstWhere(
                        (item) => item.id == id,
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: nutritionTextFor(context, 'Quantity', 'الكمية'),
                ),
                onChanged: (value) => quantity = appParseNumber(value) ?? 1,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(nutritionTextFor(context, 'Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                nutritionTextFor(context, 'Add Ingredient', 'إضافة مكون'),
              ),
            ),
          ],
        ),
      ),
    );
    final quantityText = quantityController.text;
    quantityController.dispose();
    if (accepted != true) return;
    final qty = appParseNumber(quantityText) ?? quantity;
    final nutrients = NutritionValues.fromPer100g(
      food.nutrientsPer100g,
      serving.grams,
      NutritionValues.clampQuantity(qty),
    );
    setState(
      () => _items.add(
        SavedNutritionMealItem(
          foodId: food.id,
          foodName: food.nameFor(Localizations.localeOf(context).languageCode),
          servingLabel: nutritionServingLabel(context, serving.label),
          servingGrams: serving.grams,
          quantity: NutritionValues.clampQuantity(qty),
          nutrients: nutrients,
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _items.isEmpty) {
      _nutritionMessage(
        context,
        nutritionTextFor(
          context,
          'Add a recipe name and at least one ingredient.',
          'أدخل اسم الوصفة ومكونًا واحدًا على الأقل.',
        ),
      );
      return;
    }
    try {
      await widget.repository.createSavedMeal(
        name: _name.text.trim(),
        items: _items,
        isRecipe: true,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (mounted) {
        _nutritionMessage(
          context,
          nutritionTextFor(
            context,
            'Could not save the recipe. Try again.',
            'تعذر حفظ الوصفة. حاول مرة أخرى.',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(context, 'Recipe Builder', 'إنشاء وصفة'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: nutritionTextFor(context, 'Recipe name', 'اسم الوصفة'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            decoration: InputDecoration(
              labelText: nutritionTextFor(
                context,
                'Find ingredients',
                'البحث عن المكونات',
              ),
              prefixIcon: const Icon(Icons.search_rounded),
            ),
            onChanged: _searchFoods,
          ),
          const SizedBox(height: 10),
          if (_loading) const LinearProgressIndicator(),
          if (_failed)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                nutritionTextFor(
                  context,
                  'Could not search foods. Type again to retry.',
                  'تعذر البحث في الأطعمة. اكتب مرة أخرى للمحاولة.',
                ),
                style: TextStyle(color: nutritionMuted),
              ),
            ),
          if (_results.isEmpty && _search.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                nutritionTextFor(
                  context,
                  'No matching foods. Connect the food source or create a Custom Food first.',
                  'لا توجد أطعمة مطابقة. اربط مصدر الأطعمة أو أنشئ طعامًا مخصصًا أولًا.',
                ),
                style: TextStyle(color: nutritionMuted),
              ),
            ),
          ..._results.map(
            (food) => Card(
              color: appPalette.onPrimary,
              child: ListTile(
                title: Text(
                  food.nameFor(Localizations.localeOf(context).languageCode),
                ),
                subtitle: Text(nutritionFoodFactsLabel(context, food)),
                trailing: IconButton(
                  tooltip: nutritionTextFor(
                    context,
                    'Add to recipe',
                    'إضافة إلى الوصفة',
                  ),
                  icon: Icon(Icons.add_circle_rounded, color: nutritionBlue),
                  onPressed: () => _addItem(food),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          NutritionSectionTitle(
            nutritionTextFor(context, 'Ingredients', 'المكونات'),
            actionLabel: '${_items.length}',
            onAction: null,
          ),
          if (_items.isEmpty)
            Text(
              nutritionTextFor(
                context,
                'Search for foods and add ingredients.',
                'ابحث عن الأطعمة وأضف المكونات.',
              ),
              style: TextStyle(color: nutritionMuted),
            ),
          ..._items.asMap().entries.map(
            (pair) => ListTile(
              title: Text(pair.value.foodName),
              subtitle: Text(
                '${pair.value.servingLabel} × ${nutritionNumber(pair.value.quantity)}',
              ),
              trailing: IconButton(
                tooltip: nutritionTextFor(
                  context,
                  'Remove ingredient',
                  'حذف المكوّن',
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => setState(() => _items.removeAt(pair.key)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          NutritionPrimaryButton(
            onPressed: _save,
            icon: Icons.save_rounded,
            label: nutritionTextFor(context, 'Save Recipe', 'حفظ الوصفة'),
          ),
        ],
      ),
    ),
  );
}
