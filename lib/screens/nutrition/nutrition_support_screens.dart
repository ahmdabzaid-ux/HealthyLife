import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/nutrition_models.dart';
import '../../services/nutrition_repository.dart';
import 'nutrition_ui.dart';
import '../common/app_format.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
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
          content: Text(tr(context, 'foodAdded')),
          action: SnackBarAction(
            label: tr(context, 'undo'),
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
            trArgs(
              context,
              'addedToNutritionformatmealWidgetMealidContext',
              <String>[(nutritionFormatMeal(widget.mealId, context))],
            ),
          ),
          action: SnackBarAction(
            label: tr(context, 'undo'),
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
        _nutritionMessage(context, tr(context, 'couldNotAddThisFoodTryAgain'));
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
          content: Text(tr(context, 'caloriesAdded')),
          action: SnackBarAction(
            label: tr(context, 'undo'),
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
        title: Text(tr(context, 'deleteCustomFood')),
        content: Text(
          food.nameFor(Localizations.localeOf(context).languageCode),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'delete')),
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
        title: tr(context, 'addFood'),
        subtitle:
            '${tr(context, 'addTo')} ${nutritionFormatMeal(widget.mealId, context)} · ${nutritionFormatDate(context, widget.date)}',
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
                  hintText: tr(context, 'searchFoods'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: tr(context, 'clearSearch'),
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
                          tr(context, 'all'),
                          tr(context, 'recent'),
                          tr(context, 'favorites'),
                          tr(context, 'myFoods'),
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
                      message: tr(context, 'couldNotLoadFoods'),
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
                          message: tr(
                            context,
                            'foodsWillAppearHereWhenTheFoodDatabaseIsConnectedOrYouCreateACustomFoodNoSampleFoodsAreInserted',
                          ),
                          actionLabel: tr(context, 'createCustomFood'),
                          onAction: _createCustomFood,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _openQuickCalories,
                          icon: const Icon(Icons.bolt_rounded),
                          label: Text(tr(context, 'quickAddCalories')),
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
                                ? tr(context, '100GCaloriesUnavailable')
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
                                              tr(context, 'editFood'),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              tr(context, 'deleteFood'),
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
                      label: Text(tr(context, 'customFood')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openQuickCalories,
                      icon: const Icon(Icons.bolt_rounded),
                      label: Text(tr(context, 'quickCalories')),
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
