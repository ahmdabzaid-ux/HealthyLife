part of 'nutrition_support_screens.dart';

class NutritionFoodDetailsScreen extends StatefulWidget {
  const NutritionFoodDetailsScreen({
    super.key,
    required this.repository,
    required this.food,
    required this.date,
    required this.mealId,
    this.entry,
  });
  final NutritionRepository repository;
  final FoodItem food;
  final DateTime date;
  final String mealId;
  final NutritionLogEntry? entry;

  @override
  State<NutritionFoodDetailsScreen> createState() =>
      _NutritionFoodDetailsScreenState();
}

class _NutritionFoodDetailsScreenState
    extends State<NutritionFoodDetailsScreen> {
  late FoodServingOption _serving;
  double _quantity = 1;
  late String _mealId;
  bool _favorite = false;
  bool _saving = false;

  List<FoodServingOption> get _servings => widget.food.effectiveServings;
  NutritionValues get _preview => NutritionValues.fromPer100g(
    widget.food.nutrientsPer100g,
    _serving.grams,
    _quantity,
  );

  @override
  void initState() {
    super.initState();
    _mealId = widget.entry?.mealId ?? widget.mealId;
    _quantity = widget.entry?.quantity ?? 1;
    _serving = _servings.firstWhere(
      (item) => item.label == widget.entry?.servingLabelSnapshot,
      orElse: () => _servings.first,
    );
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    final favorites = await widget.repository.getFavoriteFoods();
    if (mounted) {
      setState(
        () => _favorite = favorites.any((item) => item.id == widget.food.id),
      );
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      await widget.repository.setFavorite(widget.food, !_favorite);
      if (mounted) setState(() => _favorite = !_favorite);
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
            'Could not update favorites. Try again.',
            'تعذر تحديث المفضلة. حاول مرة أخرى.',
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      if (widget.entry == null) {
        final entry = await widget.repository.addFoodEntry(
          food: widget.food,
          serving: _serving,
          quantity: _quantity,
          mealId: _mealId,
          date: widget.date,
        );
        if (mounted) Navigator.of(context).pop(entry.id);
      } else {
        final updated = widget.entry!.copyWith(
          foodId: widget.food.id,
          foodNameSnapshot: widget.food.nameFor(
            Localizations.localeOf(context).languageCode,
          ),
          mealId: _mealId,
          servingLabelSnapshot: _serving.label,
          servingGrams: _serving.grams,
          quantity: _quantity,
          nutrientsSnapshot: _preview,
          clearDeletedAt: true,
        );
        await widget.repository.updateEntry(updated);
        if (mounted) Navigator.of(context).pop(true);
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
            'Could not save this entry. Try again.',
            'تعذر حفظ هذا السجل. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final entry = widget.entry;
    if (entry == null) return;
    try {
      await widget.repository.deleteEntry(entry.id);
      if (mounted) Navigator.of(context).pop('deleted:${entry.id}');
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
            'Could not remove this entry. Try again.',
            'تعذر حذف هذا السجل. حاول مرة أخرى.',
          ),
        );
      }
    }
  }

  Widget _nutrientFact(String label, double? value, String unit) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Text(label, style: TextStyle(color: nutritionText)),
        ),
        Text(
          value == null
              ? '—'
              : '${nutritionNumber(value, decimals: 1)} ${nutritionUnit(context, unit)}',
          style: TextStyle(color: nutritionText, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: widget.entry == null
            ? nutritionTextFor(context, 'Food Details', 'تفاصيل الطعام')
            : nutritionTextFor(context, 'Edit Entry', 'تعديل السجل'),
        actions: <Widget>[
          IconButton(
            onPressed: _toggleFavorite,
            tooltip: nutritionTextFor(
              context,
              'Toggle favorite',
              'تغيير المفضلة',
            ),
            icon: Icon(
              _favorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _favorite ? appPalette.purple : nutritionText,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            NutritionCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if ((widget.food.imageUrl ?? '').trim().isNotEmpty)
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                      child: SizedBox(
                        height: 180,
                        child: Image.network(
                          widget.food.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => SizedBox(
                            height: 180,
                            child: Center(
                              child: Icon(
                                Icons.restaurant_rounded,
                                size: 48,
                                color: nutritionMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.food.nameFor(
                            Localizations.localeOf(context).languageCode,
                          ),
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: nutritionText,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${nutritionAmount(context, _preview.caloriesKcal, 'kcal')} · ${nutritionServingWithQuantity(context, nutritionServingLabel(context, _serving.label), nutritionNumber(_quantity, decimals: 2))}',
                          style: TextStyle(color: nutritionMuted),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: <Widget>[
                            _factPill(
                              context,
                              'Calories',
                              'السعرات',
                              _preview.caloriesKcal == null
                                  ? '—'
                                  : nutritionNumber(_preview.caloriesKcal),
                              'kcal',
                            ),
                            _factPill(
                              context,
                              'Protein',
                              'بروتين',
                              _preview.proteinG == null
                                  ? '—'
                                  : nutritionNumber(
                                      _preview.proteinG,
                                      decimals: 1,
                                    ),
                              'g',
                            ),
                            _factPill(
                              context,
                              'Carbs',
                              'كربوهيدرات',
                              _preview.carbsG == null
                                  ? '—'
                                  : nutritionNumber(
                                      _preview.carbsG,
                                      decimals: 1,
                                    ),
                              'g',
                            ),
                            _factPill(
                              context,
                              'Fat',
                              'دهون',
                              _preview.fatG == null
                                  ? '—'
                                  : nutritionNumber(_preview.fatG, decimals: 1),
                              'g',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            NutritionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    nutritionTextFor(context, 'Serving Size', 'حجم الحصة'),
                    style: TextStyle(
                      color: nutritionText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _serving.id,
                    items: _servings
                        .map(
                          (serving) => DropdownMenuItem<String>(
                            value: serving.id,
                            child: Text(
                              '${nutritionServingLabel(context, serving.label)} (${nutritionNumber(serving.grams)} ${nutritionUnit(context, 'g')})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      if (id == null) return;
                      setState(
                        () => _serving = _servings.firstWhere(
                          (item) => item.id == id,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Text(
                    nutritionTextFor(context, 'Quantity', 'الكمية'),
                    style: TextStyle(
                      color: nutritionText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      IconButton.filledTonal(
                        tooltip: nutritionTextFor(
                          context,
                          'Decrease amount',
                          'تقليل الكمية',
                        ),
                        onPressed: _quantity > 0.25
                            ? () => setState(
                                () => _quantity = double.parse(
                                  (_quantity - 0.25).toStringAsFixed(2),
                                ),
                              )
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            nutritionNumber(_quantity, decimals: 2),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: nutritionTextFor(
                          context,
                          'Increase amount',
                          'زيادة الكمية',
                        ),
                        onPressed: () => setState(
                          () => _quantity = double.parse(
                            (_quantity + 0.25).toStringAsFixed(2),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _mealId,
                    decoration: InputDecoration(
                      labelText: nutritionTextFor(context, 'Meal', 'الوجبة'),
                    ),
                    items: nutritionMealIds
                        .map(
                          (id) => DropdownMenuItem<String>(
                            value: id,
                            child: Text(nutritionFormatMeal(id, context)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _mealId = value);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 8),
              title: Text(
                nutritionTextFor(
                  context,
                  'Nutrition Facts',
                  'المعلومات الغذائية',
                ),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: nutritionText,
                ),
              ),
              childrenPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              children: <Widget>[
                _nutrientFact(
                  nutritionTextFor(context, 'Fiber', 'ألياف'),
                  _preview.fiberG,
                  'g',
                ),
                _nutrientFact(
                  nutritionTextFor(context, 'Sugar', 'سكر'),
                  _preview.sugarG,
                  'g',
                ),
                _nutrientFact(
                  nutritionTextFor(context, 'Saturated fat', 'دهون مشبعة'),
                  _preview.saturatedFatG,
                  'g',
                ),
                _nutrientFact(
                  nutritionTextFor(context, 'Sodium', 'صوديوم'),
                  _preview.sodiumMg,
                  'mg',
                ),
                Text(
                  nutritionTextFor(
                    context,
                    'Values are calculated from the available food record. Missing values are not assumed to be zero.',
                    'القيم محسوبة من بيانات الطعام المتاحة. القيم غير المتوفرة لا تُعتبر صفرًا.',
                  ),
                  style: TextStyle(color: nutritionMuted, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (widget.entry != null)
              OutlinedButton.icon(
                onPressed: _saving ? null : _delete,
                icon: Icon(Icons.delete_outline_rounded, color: appPalette.red),
                label: Text(
                  nutritionTextFor(context, 'Remove Entry', 'حذف السجل'),
                  style: TextStyle(color: appPalette.red),
                ),
              ),
            NutritionPrimaryButton(
              onPressed: _saving ? null : _save,
              icon: widget.entry == null
                  ? Icons.add_rounded
                  : Icons.save_rounded,
              label: _saving
                  ? nutritionTextFor(context, 'Saving…', 'جارٍ الحفظ…')
                  : widget.entry == null
                  ? nutritionTextFor(
                      context,
                      'Add to ${nutritionFormatMeal(_mealId, context)}',
                      'إضافة إلى ${nutritionFormatMeal(_mealId, context)}',
                    )
                  : nutritionTextFor(context, 'Save Changes', 'حفظ التعديلات'),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _factPill(
    BuildContext context,
    String enLabel,
    String arLabel,
    String value,
    String unit,
  ) => Expanded(
    child: Container(
      margin: const EdgeInsetsDirectional.only(end: 5),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: nutritionPaleBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              color: nutritionText,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            nutritionUnit(context, unit),
            style: TextStyle(fontSize: 13, color: nutritionMuted),
          ),
          Text(
            nutritionTextFor(context, enLabel, arLabel),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: nutritionMuted),
          ),
        ],
      ),
    ),
  );
}

class NutritionMacroDetailsScreen extends StatefulWidget {
  const NutritionMacroDetailsScreen({
    super.key,
    required this.repository,
    required this.date,
  });
  final NutritionRepository repository;
  final DateTime date;

  @override
  State<NutritionMacroDetailsScreen> createState() =>
      _NutritionMacroDetailsScreenState();
}

class _NutritionMacroDetailsScreenState
    extends State<NutritionMacroDetailsScreen> {
  bool _loading = true;
  bool _failed = false;
  List<NutritionLogEntry> _entries = <NutritionLogEntry>[];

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
      final entries = await widget.repository.getEntriesForDate(widget.date);
      if (mounted) {
        setState(() {
          _entries = entries;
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

  double? _knownTotal(double? Function(NutritionValues) pick) {
    final values = _entries
        .map((entry) => pick(entry.nutrientsSnapshot))
        .whereType<double>()
        .toList();
    if (values.isEmpty) return null;
    return values.fold<double>(0, (a, b) => a + b);
  }

  int _missing(double? Function(NutritionValues) pick) =>
      _entries.where((entry) => pick(entry.nutrientsSnapshot) == null).length;

  Widget _nutrientRow(
    String label,
    double? Function(NutritionValues) pick,
    String unit,
  ) {
    final total = _knownTotal(pick);
    final missing = _missing(pick);
    final value = total == null
        ? '—'
        : '${nutritionNumber(total, decimals: 1)} ${nutritionUnit(context, unit)}${missing > 0 ? ' · ${nutritionTextFor(context, 'partial', 'جزئي')}' : ''}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        label,
        style: TextStyle(color: nutritionText, fontWeight: FontWeight.w700),
      ),
      subtitle: missing > 0
          ? Text(
              '$missing ${nutritionTextFor(context, 'entries missing this value', 'سجلات تفتقد هذه القيمة')}',
              style: TextStyle(color: nutritionMuted, fontSize: 13),
            )
          : null,
      trailing: Text(
        value,
        style: TextStyle(color: nutritionText, fontWeight: FontWeight.w800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(
          context,
          'Macro Details',
          'تفاصيل العناصر الغذائية',
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
          ? Center(
              child: NutritionErrorState(
                message: nutritionTextFor(
                  context,
                  'Could not load this day.',
                  'تعذر تحميل هذا اليوم. حاول مرة أخرى.',
                ),
                onRetry: _load,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(
                  nutritionFormatDate(context, widget.date),
                  style: TextStyle(color: nutritionMuted, fontSize: 13),
                ),
                const SizedBox(height: 10),
                NutritionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        nutritionTextFor(
                          context,
                          'Macronutrients',
                          'العناصر الغذائية الرئيسية',
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _nutrientRow(
                        nutritionTextFor(context, 'Protein', 'بروتين'),
                        (value) => value.proteinG,
                        'g',
                      ),
                      const Divider(height: 1),
                      _nutrientRow(
                        nutritionTextFor(
                          context,
                          'Carbohydrates',
                          'كربوهيدرات',
                        ),
                        (value) => value.carbsG,
                        'g',
                      ),
                      const Divider(height: 1),
                      _nutrientRow(
                        nutritionTextFor(context, 'Fat', 'دهون'),
                        (value) => value.fatG,
                        'g',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                NutritionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        nutritionTextFor(
                          context,
                          'Additional nutrients',
                          'عناصر غذائية إضافية',
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _nutrientRow(
                        nutritionTextFor(context, 'Fiber', 'الألياف'),
                        (value) => value.fiberG,
                        'g',
                      ),
                      const Divider(height: 1),
                      _nutrientRow(
                        nutritionTextFor(context, 'Sugar', 'السكر'),
                        (value) => value.sugarG,
                        'g',
                      ),
                      const Divider(height: 1),
                      _nutrientRow(
                        nutritionTextFor(
                          context,
                          'Saturated fat',
                          'الدهون المشبعة',
                        ),
                        (value) => value.saturatedFatG,
                        'g',
                      ),
                      const Divider(height: 1),
                      _nutrientRow(
                        nutritionTextFor(context, 'Sodium', 'الصوديوم'),
                        (value) => value.sodiumMg,
                        'mg',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        nutritionTextFor(
                          context,
                          'Unavailable values remain unknown, not zero. Totals can be partial when some food records lack a nutrient.',
                          'القيم غير المتوفرة تظل مجهولة وليست صفرًا. قد تكون الإجماليات جزئية عندما تفتقد بعض السجلات عنصرًا غذائيًا.',
                        ),
                        style: TextStyle(color: nutritionMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    ),
  );
}
