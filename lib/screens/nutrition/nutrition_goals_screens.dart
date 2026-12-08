part of 'nutrition_support_screens.dart';

class NutritionGoalsScreen extends StatefulWidget {
  const NutritionGoalsScreen({
    super.key,
    required this.repository,
    required this.date,
  });
  final NutritionRepository repository;
  final DateTime date;

  @override
  State<NutritionGoalsScreen> createState() => _NutritionGoalsScreenState();
}

class _NutritionGoalsScreenState extends State<NutritionGoalsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  String _mode = 'grams';
  bool _loading = true;
  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _calories.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      final targets = await widget.repository.getTargetsForDate(widget.date);
      if (!mounted) return;
      setState(() {
        _mode = targets.macroTargetMode;
        // Only fill a field the user has not started typing in, so a slow load
        // cannot wipe what was already entered.
        if (_calories.text.isEmpty) {
          _calories.text = targets.caloriesKcal == null
              ? ''
              : nutritionFieldNumber(targets.caloriesKcal);
        }
        if (_protein.text.isEmpty) {
          _protein.text = _mode == 'percent'
              ? (targets.proteinPercent == null
                    ? ''
                    : nutritionFieldNumber(targets.proteinPercent, decimals: 1))
              : (targets.proteinG == null
                    ? ''
                    : nutritionFieldNumber(targets.proteinG));
        }
        if (_carbs.text.isEmpty) {
          _carbs.text = _mode == 'percent'
              ? (targets.carbsPercent == null
                    ? ''
                    : nutritionFieldNumber(targets.carbsPercent, decimals: 1))
              : (targets.carbsG == null
                    ? ''
                    : nutritionFieldNumber(targets.carbsG));
        }
        if (_fat.text.isEmpty) {
          _fat.text = _mode == 'percent'
              ? (targets.fatPercent == null
                    ? ''
                    : nutritionFieldNumber(targets.fatPercent, decimals: 1))
              : (targets.fatG == null
                    ? ''
                    : nutritionFieldNumber(targets.fatG));
        }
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

  double? _parse(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) return null;
    return appParseNumber(text);
  }

  String? _positiveOrEmpty(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = appParseNumber(value);
    if (parsed == null || parsed < 0) {
      return nutritionTextFor(
        context,
        'Enter a valid non-negative number.',
        'أدخل رقمًا صحيحًا غير سالب.',
      );
    }
    return null;
  }

  // A calorie goal of 0 is not a goal; the field accepts blank for "none".
  String? _calorieValidator(String? value) {
    final base = _positiveOrEmpty(value);
    if (base != null) return base;
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = appParseNumber(text);
    if (parsed != null && parsed <= 0) {
      return nutritionTextFor(
        context,
        'Enter a calorie goal above 0, or leave it blank for no goal.',
        'اكتب هدف سعرات أكبر من صفر، أو اتركه فارغاً إن لم تكن تريد هدفاً.',
      );
    }
    return null;
  }

  // Grams and percentages are two units for the same targets, so switching
  // converts what is already there instead of clearing it.
  String _toPercentText(double? grams, double? calories, int kcalPerGram) {
    if (grams == null || calories == null || calories <= 0) return '';
    return nutritionFieldNumber(
      grams * kcalPerGram / calories * 100,
      decimals: 1,
    );
  }

  String _toGramsText(double? percent, double? calories, int kcalPerGram) {
    if (percent == null || calories == null || calories <= 0) return '';
    return nutritionFieldNumber(
      calories * percent / 100 / kcalPerGram,
      decimals: 0,
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final calories = _parse(_calories);
    final a = _parse(_protein);
    final b = _parse(_carbs);
    final c = _parse(_fat);
    if (_mode == 'percent' && (a ?? 0) + (b ?? 0) + (c ?? 0) > 100.1) {
      _nutritionMessage(
        context,
        nutritionTextFor(
          context,
          'Macro percentages cannot total more than 100%.',
          'مجموع نسب الماكروز لا يمكن أن يتجاوز 100%.',
        ),
      );
      return;
    }
    if (_mode == 'percent' &&
        calories == null &&
        (a != null || b != null || c != null)) {
      _nutritionMessage(
        context,
        nutritionTextFor(
          context,
          'Set a calorie target before using percentage targets.',
          'حدد هدف السعرات قبل استخدام النسب المئوية.',
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.repository.saveTargets(
        NutritionTargets(
          effectiveFrom: nutritionDateOnly(widget.date),
          caloriesKcal: calories,
          proteinG: _mode == 'grams'
              ? a
              : (calories == null || a == null ? null : calories * a / 100 / 4),
          carbsG: _mode == 'grams'
              ? b
              : (calories == null || b == null ? null : calories * b / 100 / 4),
          fatG: _mode == 'grams'
              ? c
              : (calories == null || c == null ? null : calories * c / 100 / 9),
          macroTargetMode: _mode,
          proteinPercent: _mode == 'percent' ? a : null,
          carbsPercent: _mode == 'percent' ? b : null,
          fatPercent: _mode == 'percent' ? c : null,
        ),
      );
      if (mounted) {
        _nutritionMessage(
          context,
          nutritionTextFor(
            context,
            'Nutrition targets saved.',
            'تم حفظ أهداف التغذية.',
          ),
        );
        Navigator.of(context).pop();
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
            'Could not save your goals. Try again.',
            'تعذر حفظ الأهداف. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(context, 'Nutrition Goals', 'أهداف التغذية'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
          ? Center(
              child: NutritionErrorState(
                message: nutritionTextFor(
                  context,
                  'Could not load your goals.',
                  'تعذر تحميل الأهداف. حاول مرة أخرى.',
                ),
                onRetry: _load,
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  NutritionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          nutritionTextFor(
                            context,
                            'Daily Calorie Goal',
                            'هدف السعرات اليومي',
                          ),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _calories,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: _calorieValidator,
                          decoration: InputDecoration(
                            labelText: nutritionTextFor(
                              context,
                              'Calories (kcal)',
                              'السعرات (سعرة)',
                            ),
                            hintText: nutritionTextFor(
                              context,
                              'e.g. 2000',
                              'مثال 2000',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          nutritionTextFor(
                            context,
                            'Leave blank when you have not set a target. The app will not assign a universal default.',
                            'اترك الحقل فارغًا إذا لم تحدد هدفًا. لن يفرض التطبيق هدفًا موحدًا على الجميع.',
                          ),
                          style: TextStyle(color: nutritionMuted, fontSize: 13),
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
                            'Macronutrient Targets',
                            'أهداف العناصر الغذائية',
                          ),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<String>(
                          segments: <ButtonSegment<String>>[
                            ButtonSegment(
                              value: 'grams',
                              label: Text(
                                nutritionTextFor(context, 'Grams', 'جرامات'),
                              ),
                            ),
                            ButtonSegment(
                              value: 'percent',
                              label: Text(
                                nutritionTextFor(
                                  context,
                                  '% of calories',
                                  '٪ من السعرات',
                                ),
                              ),
                            ),
                          ],
                          selected: <String>{_mode},
                          onSelectionChanged: (set) {
                            final next = set.first;
                            if (next == _mode) return;
                            final calories = _parse(_calories);
                            if (next == 'percent' &&
                                (calories == null || calories <= 0)) {
                              _nutritionMessage(
                                context,
                                nutritionTextFor(
                                  context,
                                  'Set a calorie target first: percentages are a share of it.',
                                  'حدد هدف السعرات أولاً: النسب تُحسَب منه.',
                                ),
                              );
                              return;
                            }
                            setState(() {
                              if (next == 'percent') {
                                _protein.text = _toPercentText(
                                  _parse(_protein),
                                  calories,
                                  4,
                                );
                                _carbs.text = _toPercentText(
                                  _parse(_carbs),
                                  calories,
                                  4,
                                );
                                _fat.text = _toPercentText(
                                  _parse(_fat),
                                  calories,
                                  9,
                                );
                              } else {
                                _protein.text = _toGramsText(
                                  _parse(_protein),
                                  calories,
                                  4,
                                );
                                _carbs.text = _toGramsText(
                                  _parse(_carbs),
                                  calories,
                                  4,
                                );
                                _fat.text = _toGramsText(
                                  _parse(_fat),
                                  calories,
                                  9,
                                );
                              }
                              _mode = next;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        _targetField(
                          _protein,
                          _mode == 'grams'
                              ? nutritionTextFor(
                                  context,
                                  'Protein (g)',
                                  'بروتين (جم)',
                                )
                              : nutritionTextFor(
                                  context,
                                  'Protein (%)',
                                  'بروتين (٪)',
                                ),
                        ),
                        const SizedBox(height: 10),
                        _targetField(
                          _carbs,
                          _mode == 'grams'
                              ? nutritionTextFor(
                                  context,
                                  'Carbohydrates (g)',
                                  'كربوهيدرات (جم)',
                                )
                              : nutritionTextFor(
                                  context,
                                  'Carbohydrates (%)',
                                  'كربوهيدرات (٪)',
                                ),
                        ),
                        const SizedBox(height: 10),
                        _targetField(
                          _fat,
                          _mode == 'grams'
                              ? nutritionTextFor(
                                  context,
                                  'Fat (g)',
                                  'دهون (جم)',
                                )
                              : nutritionTextFor(
                                  context,
                                  'Fat (%)',
                                  'دهون (٪)',
                                ),
                        ),
                        if (_mode == 'percent')
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              nutritionTextFor(
                                context,
                                'Percent-based targets are converted to gram targets using stored calorie goal and standard energy factors.',
                                'تُحوّل النسب المئوية إلى جرامات اعتمادًا على هدف السعرات وعوامل الطاقة المعتادة.',
                              ),
                              style: TextStyle(
                                color: nutritionMuted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    nutritionTextFor(
                      context,
                      'Targets are saved with an effective date, so previous-day comparisons can use the target that applied then.',
                      'تُحفظ الأهداف بتاريخ سريان، حتى تستخدم المقارنات التاريخية الهدف الذي كان مطبقًا في ذلك اليوم.',
                    ),
                    style: TextStyle(color: nutritionMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  NutritionPrimaryButton(
                    onPressed: _saving ? null : _save,
                    icon: Icons.save_rounded,
                    label: _saving
                        ? nutritionTextFor(context, 'Saving…', 'جارٍ الحفظ…')
                        : nutritionTextFor(
                            context,
                            'Save Goals',
                            'حفظ الأهداف',
                          ),
                  ),
                ],
              ),
            ),
    ),
  );

  Widget _targetField(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (value) {
          final base = _positiveOrEmpty(value);
          if (base != null) return base;
          if (_mode == 'percent' && value != null && value.trim().isNotEmpty) {
            final number = appParseNumber(value) ?? -1;
            if (number > 100) {
              return nutritionTextFor(
                context,
                'Maximum is 100%.',
                'الحد الأقصى 100٪.',
              );
            }
          }
          return null;
        },
        decoration: InputDecoration(labelText: label),
      );
}

class NutritionCustomFoodScreen extends StatefulWidget {
  const NutritionCustomFoodScreen({
    super.key,
    required this.repository,
    this.initialFood,
  });
  final NutritionRepository repository;
  final FoodItem? initialFood;

  @override
  State<NutritionCustomFoodScreen> createState() =>
      _NutritionCustomFoodScreenState();
}

class _NutritionCustomFoodScreenState extends State<NutritionCustomFoodScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _localizedName;
  late final TextEditingController _imageUrl;
  late final TextEditingController _grams;
  late final TextEditingController _calories;
  late final TextEditingController _protein;
  late final TextEditingController _carbs;
  late final TextEditingController _fat;
  late final TextEditingController _fiber;
  late final TextEditingController _sugar;
  late final TextEditingController _sodium;
  late final TextEditingController _saturatedFat;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final food = widget.initialFood;
    _name = TextEditingController(text: food?.name ?? '');
    _localizedName = TextEditingController(text: food?.localizedName ?? '');
    _imageUrl = TextEditingController(text: food?.imageUrl ?? '');
    _grams = TextEditingController(text: '100');
    _calories = TextEditingController(
      text: _value(food?.nutrientsPer100g.caloriesKcal),
    );
    _protein = TextEditingController(
      text: _value(food?.nutrientsPer100g.proteinG),
    );
    _carbs = TextEditingController(text: _value(food?.nutrientsPer100g.carbsG));
    _fat = TextEditingController(text: _value(food?.nutrientsPer100g.fatG));
    _fiber = TextEditingController(text: _value(food?.nutrientsPer100g.fiberG));
    _sugar = TextEditingController(text: _value(food?.nutrientsPer100g.sugarG));
    _sodium = TextEditingController(
      text: _value(food?.nutrientsPer100g.sodiumMg),
    );
    _saturatedFat = TextEditingController(
      text: _value(food?.nutrientsPer100g.saturatedFatG),
    );
  }

  String _value(double? value) =>
      value == null ? '' : nutritionNumber(value, decimals: 2);
  double? _number(TextEditingController controller) =>
      controller.text.trim().isEmpty ? null : appParseNumber(controller.text);

  @override
  void dispose() {
    for (final controller in <TextEditingController>[
      _name,
      _localizedName,
      _imageUrl,
      _grams,
      _calories,
      _protein,
      _carbs,
      _fat,
      _fiber,
      _sugar,
      _sodium,
      _saturatedFat,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validateNumber(String? value, {bool required = false}) {
    if (value == null || value.trim().isEmpty) {
      return required ? nutritionTextFor(context, 'Required', 'مطلوب') : null;
    }
    final number = appParseNumber(value);
    if (number == null || number < 0) {
      return nutritionTextFor(
        context,
        'Enter a valid non-negative number.',
        'أدخل رقمًا صحيحًا غير سالب.',
      );
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final grams = _number(_grams) ?? 100;
    if (grams <= 0) {
      _nutritionMessage(
        context,
        nutritionTextFor(
          context,
          'Serving grams must be greater than zero.',
          'وزن الحصة يجب أن يكون أكبر من صفر.',
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final id = widget.initialFood?.id ?? '';
      final scaledTo100 = NutritionValues(
        caloriesKcal: _number(_calories) == null
            ? null
            : _number(_calories)! * 100 / grams,
        proteinG: _number(_protein) == null
            ? null
            : _number(_protein)! * 100 / grams,
        carbsG: _number(_carbs) == null ? null : _number(_carbs)! * 100 / grams,
        fatG: _number(_fat) == null ? null : _number(_fat)! * 100 / grams,
        fiberG: _number(_fiber) == null ? null : _number(_fiber)! * 100 / grams,
        sugarG: _number(_sugar) == null ? null : _number(_sugar)! * 100 / grams,
        sodiumMg: _number(_sodium) == null
            ? null
            : _number(_sodium)! * 100 / grams,
        saturatedFatG: _number(_saturatedFat) == null
            ? null
            : _number(_saturatedFat)! * 100 / grams,
      );
      final food = FoodItem(
        id: id,
        name: _name.text.trim(),
        localizedName: _localizedName.text.trim().isEmpty
            ? null
            : _localizedName.text.trim(),
        imageUrl: _imageUrl.text.trim().isEmpty ? null : _imageUrl.text.trim(),
        source: 'user_custom',
        isCustom: true,
        servings: <FoodServingOption>[
          FoodServingOption(
            id: 'custom_${grams.toStringAsFixed(2)}g',
            label: '${nutritionNumber(grams)} ${nutritionUnit(context, 'g')}',
            grams: grams,
          ),
        ],
        nutrientsPer100g: scaledTo100,
      );
      await widget.repository.saveCustomFood(food);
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
            'Could not save this food. Try again.',
            'تعذر حفظ هذا الطعام. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    String? hint,
  }) => TextFormField(
    controller: controller,
    validator: (value) => required && (value == null || value.trim().isEmpty)
        ? nutritionTextFor(context, 'Required', 'مطلوب')
        : null,
    decoration: InputDecoration(labelText: label, hintText: hint),
  );

  Widget _numberField(
    TextEditingController controller,
    String label, {
    bool required = false,
  }) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    validator: (value) => _validateNumber(value, required: required),
    decoration: InputDecoration(labelText: label),
  );

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: widget.initialFood == null
            ? nutritionTextFor(context, 'Create Custom Food', 'إنشاء طعام مخصص')
            : nutritionTextFor(context, 'Edit Custom Food', 'تعديل طعام مخصص'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            NutritionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    nutritionTextFor(
                      context,
                      'Food Information',
                      'بيانات الطعام',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _field(
                    _name,
                    nutritionTextFor(context, 'Food name', 'اسم الطعام'),
                    required: true,
                  ),
                  const SizedBox(height: 10),
                  _field(
                    _localizedName,
                    nutritionTextFor(
                      context,
                      'Localized name (optional)',
                      'الاسم المحلي (اختياري)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  _field(
                    _imageUrl,
                    nutritionTextFor(
                      context,
                      'Image URL (optional)',
                      'رابط الصورة (اختياري)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  _numberField(
                    _grams,
                    nutritionTextFor(
                      context,
                      'Serving size in grams',
                      'وزن الحصة بالجرام',
                    ),
                    required: true,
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
                      'Nutrition Facts for the serving above',
                      'المعلومات الغذائية للحصة المحددة',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _numberField(
                    _calories,
                    nutritionTextFor(
                      context,
                      'Calories (kcal)',
                      'السعرات (سعرة)',
                    ),
                    required: true,
                  ),
                  const SizedBox(height: 10),
                  _numberField(
                    _protein,
                    nutritionTextFor(context, 'Protein (g)', 'بروتين (جم)'),
                  ),
                  const SizedBox(height: 10),
                  _numberField(
                    _carbs,
                    nutritionTextFor(
                      context,
                      'Carbohydrates (g)',
                      'كربوهيدرات (جم)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  _numberField(
                    _fat,
                    nutritionTextFor(context, 'Fat (g)', 'دهون (جم)'),
                  ),
                  const Divider(height: 24),
                  _numberField(
                    _fiber,
                    nutritionTextFor(context, 'Fiber (g)', 'ألياف (جم)'),
                  ),
                  const SizedBox(height: 10),
                  _numberField(
                    _sugar,
                    nutritionTextFor(context, 'Sugar (g)', 'سكر (جم)'),
                  ),
                  const SizedBox(height: 10),
                  _numberField(
                    _saturatedFat,
                    nutritionTextFor(
                      context,
                      'Saturated fat (g)',
                      'دهون مشبعة (جم)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  _numberField(
                    _sodium,
                    nutritionTextFor(context, 'Sodium (mg)', 'صوديوم (مجم)'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    nutritionTextFor(
                      context,
                      'Optional values left blank remain unknown, not zero. The saved record is normalized to 100 g.',
                      'القيم الاختيارية المتروكة فارغة تظل غير معروفة وليست صفرًا. تُحفظ البيانات محسوبة لكل 100 جرام.',
                    ),
                    style: TextStyle(color: nutritionMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            NutritionPrimaryButton(
              onPressed: _saving ? null : _save,
              icon: Icons.save_rounded,
              label: _saving
                  ? nutritionTextFor(context, 'Saving…', 'جارٍ الحفظ…')
                  : nutritionTextFor(
                      context,
                      'Save Custom Food',
                      'حفظ الطعام المخصص',
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class NutritionQuickCaloriesScreen extends StatefulWidget {
  const NutritionQuickCaloriesScreen({
    super.key,
    required this.repository,
    required this.date,
    required this.mealId,
    this.entry,
    this.photoPath,
  });
  final NutritionRepository repository;
  final DateTime date;
  final String mealId;
  final NutritionLogEntry? entry;

  /// A photo of the meal, kept with the entry as a reference while the user
  /// types the food in.
  final String? photoPath;

  @override
  State<NutritionQuickCaloriesScreen> createState() =>
      _NutritionQuickCaloriesScreenState();
}

class _NutritionQuickCaloriesScreenState
    extends State<NutritionQuickCaloriesScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _calories;
  late final TextEditingController _note;
  late String _mealId;
  bool _saving = false;

  /// The photo taken now, or the one already stored on the entry being edited.
  String? get _photoPath => widget.photoPath ?? widget.entry?.photoPath;

  @override
  void initState() {
    super.initState();
    _calories = TextEditingController(
      text: widget.entry?.nutrientsSnapshot.caloriesKcal == null
          ? ''
          : nutritionNumber(widget.entry!.nutrientsSnapshot.caloriesKcal),
    );
    _note = TextEditingController(text: widget.entry?.note ?? '');
    _mealId = widget.entry?.mealId ?? widget.mealId;
  }

  @override
  void dispose() {
    _calories.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final calories = appParseNumber(_calories.text) ?? 0;
    setState(() => _saving = true);
    try {
      if (widget.entry == null) {
        final entry = await widget.repository.addQuickCalories(
          caloriesKcal: calories,
          mealId: _mealId,
          date: widget.date,
          note: _note.text.trim(),
          photoPath: _photoPath,
        );
        if (mounted) Navigator.of(context).pop(entry.id);
      } else {
        await widget.repository.updateEntry(
          widget.entry!.copyWith(
            mealId: _mealId,
            foodNameSnapshot: _note.text.trim().isEmpty
                ? 'Quick Add Calories'
                : _note.text.trim(),
            nutrientsSnapshot: NutritionValues(caloriesKcal: calories),
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
            clearNote: _note.text.trim().isEmpty,
            photoPath: _photoPath,
            clearDeletedAt: true,
          ),
        );
        if (mounted) Navigator.of(context).pop();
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
            'Could not save these calories. Try again.',
            'تعذر حفظ هذه السعرات. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(
          context,
          'Quick Add Calories',
          'إضافة سعرات سريعًا',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            if (_photoPath != null) ...<Widget>[
              _NutritionPhotoReference(path: _photoPath!),
              const SizedBox(height: 14),
            ],
            NutritionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    nutritionTextFor(
                      context,
                      'Log calories without selecting a food',
                      'سجّل السعرات دون اختيار طعام',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    nutritionTextFor(
                      context,
                      'Macros will remain unknown for this entry. No protein, carbs, or fat values will be invented.',
                      'ستظل الماكروز غير معروفة لهذا السجل، ولن يتم اختراع قيم للبروتين أو الكربوهيدرات أو الدهون.',
                    ),
                    style: TextStyle(color: nutritionMuted),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _calories,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      final number = appParseNumber(value);
                      return number == null || number <= 0
                          ? nutritionTextFor(
                              context,
                              'Enter calories greater than zero.',
                              'أدخل سعرات أكبر من صفر.',
                            )
                          : null;
                    },
                    decoration: InputDecoration(
                      labelText: nutritionTextFor(
                        context,
                        'Calories (kcal)',
                        'السعرات (سعرة)',
                      ),
                      hintText: nutritionTextFor(
                        context,
                        'e.g. 350',
                        'مثال 350',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _note,
                    decoration: InputDecoration(
                      labelText: nutritionTextFor(
                        context,
                        'Note (optional)',
                        'ملاحظة (اختيارية)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _mealId,
                    decoration: InputDecoration(
                      labelText: nutritionTextFor(context, 'Meal', 'الوجبة'),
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
                      if (value != null) setState(() => _mealId = value);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            NutritionPrimaryButton(
              onPressed: _saving ? null : _save,
              icon: Icons.bolt_rounded,
              label: _saving
                  ? nutritionTextFor(context, 'Saving…', 'جارٍ الحفظ…')
                  : nutritionTextFor(context, 'Save Calories', 'حفظ السعرات'),
            ),
          ],
        ),
      ),
    ),
  );
}
