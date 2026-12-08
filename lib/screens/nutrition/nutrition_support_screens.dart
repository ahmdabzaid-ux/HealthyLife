import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/nutrition_models.dart';
import '../../services/nutrition_repository.dart';
import 'nutrition_ui.dart';
import '../common/app_format.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

void _nutritionMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<DateTime?> _pickNutritionDate(BuildContext context, DateTime initial) =>
    showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: nutritionDateOnly(DateTime.now()),
      builder: (context, child) => Theme(data: nutritionTheme(), child: child!),
    );

class NutritionAddFoodScreen extends StatefulWidget {
  const NutritionAddFoodScreen({
    super.key,
    required this.repository,
    required this.date,
    required this.mealId,
  });
  final NutritionRepository repository;
  final DateTime date;
  final String mealId;

  @override
  State<NutritionAddFoodScreen> createState() => _NutritionAddFoodScreenState();
}

class _NutritionAddFoodScreenState extends State<NutritionAddFoodScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _tab = 0;
  bool _loading = true;
  String? _error;
  List<FoodItem> _results = <FoodItem>[];
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// One load per pause in typing instead of one per keystroke.
  void _scheduleSearch() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) _loadResults();
    });
  }

  Future<void> _loadResults() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      List<FoodItem> result;
      if (_tab == 1) {
        result = await widget.repository.getRecentFoods();
      } else if (_tab == 2) {
        result = await widget.repository.getFavoriteFoods();
      } else if (_tab == 3) {
        result = await widget.repository.getCustomFoods();
      } else {
        result = await widget.repository.searchFoods(_searchController.text);
      }
      final query = _searchController.text.trim().toLowerCase();
      if (query.isNotEmpty && _tab != 0) {
        result = result
            .where(
              (food) =>
                  food.name.toLowerCase().contains(query) ||
                  (food.localizedName?.toLowerCase().contains(query) ?? false),
            )
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _results = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _openFood(FoodItem food) async {
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => NutritionFoodDetailsScreen(
          repository: widget.repository,
          food: food,
          date: widget.date,
          mealId: widget.mealId,
        ),
      ),
    );
    if (!mounted) return;
    if (result is String) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nutritionTextFor(context, 'Food added', 'تمت إضافة الطعام'),
          ),
          action: SnackBarAction(
            label: nutritionTextFor(context, 'Undo', 'تراجع'),
            onPressed: () async {
              await widget.repository.deleteEntry(result);
              if (mounted) await _loadResults();
            },
          ),
        ),
      );
    }
    await _loadResults();
  }

  Future<void> _quickAdd(FoodItem food) async {
    try {
      final servings = food.effectiveServings;
      final last = await widget.repository.getLastUsedSelection(food.id);
      final serving = servings.firstWhere(
        (item) => item.id == last?.servingId,
        orElse: () => servings.first,
      );
      final quantity = last?.quantity ?? 1;
      final entry = await widget.repository.addFoodEntry(
        food: food,
        serving: serving,
        quantity: quantity,
        mealId: widget.mealId,
        date: widget.date,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nutritionTextFor(
              context,
              'Added to ${nutritionFormatMeal(widget.mealId, context)}',
              'تمت الإضافة إلى ${nutritionFormatMeal(widget.mealId, context)}',
            ),
          ),
          action: SnackBarAction(
            label: nutritionTextFor(context, 'Undo', 'تراجع'),
            onPressed: () async {
              await widget.repository.deleteEntry(entry.id);
              if (mounted) await _loadResults();
            },
          ),
        ),
      );
      await _loadResults();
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
            'Could not add this food. Try again.',
            'تعذرت إضافة هذا الطعام. حاول مرة أخرى.',
          ),
        );
      }
    }
  }

  Future<void> _createCustomFood() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            NutritionCustomFoodScreen(repository: widget.repository),
      ),
    );
    await _loadResults();
  }

  Future<void> _openQuickCalories() async {
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => NutritionQuickCaloriesScreen(
          repository: widget.repository,
          date: widget.date,
          mealId: widget.mealId,
        ),
      ),
    );
    if (!mounted) return;
    if (result is String) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nutritionTextFor(context, 'Calories added', 'تمت إضافة السعرات'),
          ),
          action: SnackBarAction(
            label: nutritionTextFor(context, 'Undo', 'تراجع'),
            onPressed: () async {
              await widget.repository.deleteEntry(result);
              if (mounted) await _loadResults();
            },
          ),
        ),
      );
    }
    await _loadResults();
  }

  Future<void> _editCustomFood(FoodItem food) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NutritionCustomFoodScreen(
          repository: widget.repository,
          initialFood: food,
        ),
      ),
    );
    await _loadResults();
  }

  Future<void> _deleteCustomFood(FoodItem food) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          nutritionTextFor(
            context,
            'Delete custom food?',
            'حذف الطعام المخصص؟',
          ),
        ),
        content: Text(
          food.nameFor(Localizations.localeOf(context).languageCode),
        ),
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
      await widget.repository.deleteCustomFood(food.id);
      await _loadResults();
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(context, 'Add Food', 'إضافة طعام'),
        subtitle:
            '${nutritionTextFor(context, 'Add to', 'إضافة إلى')} ${nutritionFormatMeal(widget.mealId, context)} · ${nutritionFormatDate(context, widget.date)}',
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => _scheduleSearch(),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: nutritionTextFor(
                    context,
                    'Search foods',
                    'ابحث عن الطعام',
                  ),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: nutritionTextFor(
                      context,
                      'Clear search',
                      'مسح البحث',
                    ),
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _searchController.clear();
                      _loadResults();
                    },
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children:
                    <String>[
                          nutritionTextFor(context, 'All', 'الكل'),
                          nutritionTextFor(context, 'Recent', 'الأخيرة'),
                          nutritionTextFor(context, 'Favorites', 'المفضلة'),
                          nutritionTextFor(context, 'My Foods', 'أطعمتِي'),
                        ]
                        .asMap()
                        .entries
                        .map(
                          (entry) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              label: Text(entry.value),
                              selected: _tab == entry.key,
                              onSelected: (_) {
                                setState(() => _tab = entry.key);
                                _loadResults();
                              },
                              selectedColor: nutritionPaleBlue,
                              labelStyle: TextStyle(
                                color: _tab == entry.key
                                    ? nutritionBlue
                                    : nutritionText,
                                fontWeight: FontWeight.w700,
                              ),
                              side: BorderSide(
                                color: _tab == entry.key
                                    ? nutritionBlue.withValues(alpha: 0.35)
                                    : nutritionBorder,
                              ),
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? NutritionErrorState(
                      message: nutritionTextFor(
                        context,
                        'Could not load foods.',
                        'تعذر تحميل الأطعمة. حاول مرة أخرى.',
                      ),
                      onRetry: _loadResults,
                    )
                  : _results.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: <Widget>[
                        NutritionEmptyState(
                          title: nutritionTextFor(
                            context,
                            _tab == 1
                                ? 'No recent foods'
                                : _tab == 2
                                ? 'No favorites yet'
                                : 'No foods found',
                            _tab == 1
                                ? 'لا توجد أطعمة حديثة'
                                : _tab == 2
                                ? 'لا توجد أطعمة مفضلة بعد'
                                : 'لم يتم العثور على أطعمة',
                          ),
                          message: nutritionTextFor(
                            context,
                            'Foods will appear here when the food database is connected or you create a custom food. No sample foods are inserted.',
                            'ستظهر الأطعمة هنا عند ربط قاعدة البيانات أو إنشاء طعام مخصص. لا تتم إضافة أطعمة تجريبية.',
                          ),
                          actionLabel: nutritionTextFor(
                            context,
                            'Create Custom Food',
                            'إنشاء طعام مخصص',
                          ),
                          onAction: _createCustomFood,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _openQuickCalories,
                          icon: const Icon(Icons.bolt_rounded),
                          label: Text(
                            nutritionTextFor(
                              context,
                              'Quick Add Calories',
                              'إضافة سعرات سريعًا',
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _results.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, indent: 70),
                      itemBuilder: (context, index) {
                        final food = _results[index];
                        final kcal = food.nutrientsPer100g.caloriesKcal;
                        return NutritionCard(
                          padding: EdgeInsets.zero,
                          child: NutritionFoodRow(
                            food: food,
                            subtitle: kcal == null
                                ? nutritionTextFor(
                                    context,
                                    '100 g · calories unavailable',
                                    '100 جم · السعرات غير متاحة',
                                  )
                                : nutritionFoodFactsLabel(context, food),
                            onTap: () => _openFood(food),
                            onAdd: () => _quickAdd(food),
                            trailing: _tab == 3
                                ? PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _editCustomFood(food);
                                      }
                                      if (value == 'delete') {
                                        _deleteCustomFood(food);
                                      }
                                    },
                                    itemBuilder: (_) =>
                                        <PopupMenuEntry<String>>[
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text(
                                              nutritionTextFor(
                                                context,
                                                'Edit food',
                                                'تعديل الطعام',
                                              ),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              nutritionTextFor(
                                                context,
                                                'Delete food',
                                                'حذف الطعام',
                                              ),
                                            ),
                                          ),
                                        ],
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _createCustomFood,
                      icon: const Icon(Icons.add_box_outlined),
                      label: Text(
                        nutritionTextFor(context, 'Custom Food', 'طعام مخصص'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openQuickCalories,
                      icon: const Icon(Icons.bolt_rounded),
                      label: Text(
                        nutritionTextFor(
                          context,
                          'Quick Calories',
                          'سعرات سريعة',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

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

class NutritionSettingsScreen extends StatelessWidget {
  const NutritionSettingsScreen({
    super.key,
    required this.repository,
    required this.date,
  });
  final NutritionRepository repository;
  final DateTime date;

  Future<void> _export(BuildContext context) async {
    try {
      final data = await repository.exportNutritionData();
      await Clipboard.setData(ClipboardData(text: data));
      if (context.mounted) {
        _nutritionMessage(
          context,
          nutritionTextFor(
            context,
            'Nutrition data JSON copied to clipboard.',
            'تم نسخ بيانات التغذية بصيغة JSON.',
          ),
        );
      }
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (context.mounted) {
        _nutritionMessage(
          context,
          nutritionTextFor(
            context,
            'Could not export Nutrition data. Try again.',
            'تعذر تصدير بيانات التغذية. حاول مرة أخرى.',
          ),
        );
      }
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          nutritionTextFor(
            context,
            'Delete all Nutrition data?',
            'حذف كل بيانات التغذية؟',
          ),
        ),
        content: Text(
          nutritionTextFor(
            context,
            'This permanently clears Nutrition records stored locally for this prototype. It does not delete backend data.',
            'سيحذف هذا سجلات التغذية المحفوظة محليًا في النموذج التجريبي. لن يحذف بيانات الخادم.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(nutritionTextFor(context, 'Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: appPalette.red),
            child: Text(nutritionTextFor(context, 'Delete all', 'حذف الكل')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await repository.deleteAllNutritionData();
    if (context.mounted) {
      _nutritionMessage(
        context,
        nutritionTextFor(
          context,
          'Local Nutrition data deleted.',
          'تم حذف بيانات التغذية المحلية.',
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(
          context,
          'Nutrition Settings',
          'إعدادات التغذية',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          NutritionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: Icon(Icons.flag_outlined, color: nutritionBlue),
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Calorie & Macro Goals',
                      'أهداف السعرات والماكروز',
                    ),
                  ),
                  subtitle: Text(
                    nutritionTextFor(
                      context,
                      'Manage targets and target history',
                      'إدارة الأهداف وتاريخها',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => NutritionGoalsScreen(
                        repository: repository,
                        date: date,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.bookmark_outline_rounded,
                    color: nutritionBlue,
                  ),
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Saved Meals & Recipes',
                      'الوجبات والوصفات المحفوظة',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => NutritionSavedMealsScreen(
                        repository: repository,
                        date: date,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.calendar_view_week_rounded,
                    color: nutritionBlue,
                  ),
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Weekly Summary',
                      'الملخص الأسبوعي',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => NutritionWeeklySummaryScreen(
                        repository: repository,
                        endDate: date,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.file_download_outlined,
                    color: nutritionBlue,
                  ),
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Export Nutrition Data',
                      'تصدير بيانات التغذية',
                    ),
                  ),
                  subtitle: Text(
                    nutritionTextFor(
                      context,
                      'Copy a JSON export to the clipboard',
                      'نسخ ملف JSON إلى الحافظة',
                    ),
                  ),
                  onTap: () => _export(context),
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
                    'Data Source Status',
                    'حالة مصدر البيانات',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  nutritionTextFor(
                    context,
                    'This build uses local storage for logs and custom foods. The food database/API is not connected yet; no sample foods are inserted.',
                    'هذا الإصدار يحفظ السجلات والأطعمة المخصصة محليًا. قاعدة بيانات الأطعمة وواجهة API غير متصلتين بعد، ولا تتم إضافة أطعمة تجريبية.',
                  ),
                  style: TextStyle(color: nutritionMuted, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _deleteAll(context),
            icon: Icon(Icons.delete_forever_outlined, color: appPalette.red),
            label: Text(
              nutritionTextFor(
                context,
                'Delete All Local Nutrition Data',
                'حذف كل بيانات التغذية المحلية',
              ),
              style: TextStyle(color: appPalette.red),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The photo taken from "صوّر أكلك", shown above the manual entry fields. It is
/// stored with the entry as a reference; the calories are typed by the user.
class _NutritionPhotoReference extends StatelessWidget {
  const _NutritionPhotoReference({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) => NutritionCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Image.file(
            File(path),
            height: 170,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              height: 170,
              color: nutritionPaleBlue,
              child: Icon(Icons.image_rounded, color: nutritionBlue, size: 34),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.info_outline_rounded, color: nutritionMuted, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  nutritionTextFor(
                    context,
                    'The photo is saved with this entry as a reference. Type the name and the calories yourself.',
                    'تُحفظ الصورة مع الوجبة كمرجع. اكتب اسم الطعام والسعرات بنفسك.',
                  ),
                  style: TextStyle(
                    color: nutritionMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
