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

part 'nutrition_food_details.dart';
part 'nutrition_goals_screens.dart';
part 'nutrition_reports_screens.dart';
part 'nutrition_settings_screens.dart';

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
