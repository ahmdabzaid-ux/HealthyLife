import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/nutrition_models.dart';
import '../../services/local_nutrition_repository.dart';
import '../../services/meal_photo_analyzer.dart';
import '../../services/nutrition_photo_store.dart';
import '../../services/nutrition_repository.dart';
import '../common/day_watcher.dart';
import 'nutrition_add_food_sheet.dart';
import 'nutrition_support_screens.dart';
import 'nutrition_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

/// Nutrition tab/screen. No Water Tracking is included here.
/// Inject a backend-backed NutritionRepository when the API contract is ready.
class NutritionHomeScreen extends StatefulWidget {
  NutritionHomeScreen({
    super.key,
    NutritionRepository? repository,
    MealPhotoAnalyzer? mealPhotoAnalyzer,
    this.onBack,
  }) : repository = repository ?? LocalNutritionRepository(),
       mealPhotoAnalyzer =
           mealPhotoAnalyzer ?? const PendingMealPhotoAnalyzer();

  final NutritionRepository repository;

  /// Where a meal photo is read. Nothing reads photos yet, so a photo entry keeps
  /// its calories unknown and the log shows it as being analyzed.
  final MealPhotoAnalyzer mealPhotoAnalyzer;
  final VoidCallback? onBack;

  @override
  State<NutritionHomeScreen> createState() => _NutritionHomeScreenState();
}

class _NutritionHomeScreenState extends State<NutritionHomeScreen>
    with WidgetsBindingObserver {
  DateTime _selectedDate = nutritionDateOnly(DateTime.now());
  List<NutritionLogEntry> _entries = <NutritionLogEntry>[];
  NutritionTargets? _targets;
  bool _loading = true;
  String? _error;
  String _languageCode = 'en';
  bool _started = false;
  Map<String, FoodItem> _foodsById = <String, FoodItem>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _languageCode = Localizations.localeOf(context).languageCode;
    if (!_started) {
      _started = true;
      _load();
    }
  }

  // Keeps the screen on "today" when the day changes under an open app.
  late final DayWatcher _dayWatcher = DayWatcher(_handleNewDay);

  void _handleNewDay(DateTime day) {
    if (!mounted) return;
    final today = nutritionDateOnly(day);
    final yesterday = DateTime(day.year, day.month, day.day - 1);
    // A day the user picked deliberately is left alone.
    if (!_sameDate(_selectedDate, today) &&
        !_sameDate(_selectedDate, yesterday)) {
      return;
    }
    setState(() => _selectedDate = today);
    _load();
  }

  static bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  /// A stored zero means "no goal", so it is not used as a target.
  static double? _positiveOrNull(double? value) =>
      value == null || value <= 0 ? null : value;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await widget.repository.getEntriesForDate(_selectedDate);
      final targets = await widget.repository.getTargetsForDate(_selectedDate);
      // The stored entry keeps an English name snapshot; resolve the current
      // name in the app language so the log matches the food list.
      final foods = <String, FoodItem>{};
      if (_languageCode == 'ar') {
        for (final entry in entries) {
          final foodId = entry.foodId;
          if (foodId == null) continue;
          final food = await widget.repository.getFoodById(foodId);
          if (food != null) foods[entry.id] = food;
        }
      }
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _targets = targets;
        _foodsById = foods;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  List<NutritionLogEntry> _mealEntries(String mealId) =>
      _entries.where((entry) => entry.mealId == mealId).toList();

  double _sumCalories(Iterable<NutritionLogEntry> entries) => entries
      .map((entry) => entry.nutrientsSnapshot.caloriesKcal)
      .whereType<double>()
      .fold<double>(0, (sum, value) => sum + value);

  double? _sumMacro(
    Iterable<NutritionLogEntry> entries,
    double? Function(NutritionValues) pick,
  ) {
    final values = entries
        .map((entry) => pick(entry.nutrientsSnapshot))
        .toList();
    if (values.isEmpty) return 0;
    final known = values.whereType<double>().toList();
    if (known.isEmpty) return null;
    return known.fold<double>(0, (sum, value) => sum + value);
  }

  int _missing(
    Iterable<NutritionLogEntry> entries,
    double? Function(NutritionValues) pick,
  ) => entries.where((entry) => pick(entry.nutrientsSnapshot) == null).length;

  Future<void> _changeDate(int dayDelta) async {
    // Calendar days, not 24-hour blocks: a DST change must not skip or stall a day.
    final next = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day + dayDelta,
    );
    if (next.isAfter(nutritionDateOnly(DateTime.now()))) return;
    setState(() => _selectedDate = nutritionDateOnly(next));
    await _load();
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: nutritionDateOnly(DateTime.now()),
      builder: (context, child) => Theme(data: nutritionTheme(), child: child!),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDate = nutritionDateOnly(picked));
    await _load();
  }

  /// The + on a meal card asks how to add the food first.
  Future<void> _addFood(String mealId) async {
    final choice = await showNutritionAddFoodSheet(
      context,
      mealId: mealId,
      date: _selectedDate,
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case NutritionAddFoodChoice.search:
        await _searchFood(mealId);
      case NutritionAddFoodChoice.manual:
        await _quickCalories(mealId);
      case NutritionAddFoodChoice.photo:
        await _addFoodFromPhoto(mealId);
    }
  }

  Future<void> _searchFood(String mealId) async {
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => NutritionAddFoodScreen(
          repository: widget.repository,
          date: _selectedDate,
          mealId: mealId,
        ),
      ),
    );
    if (!mounted) return;
    if (result is String) _showUndoAdd(result);
    await _load();
  }

  /// Takes a photo of the meal and keeps it with the entry as a reference; the
  /// user still types the name and the calories in.
  Future<void> _addFoodFromPhoto(String mealId) async {
    XFile? photo;
    try {
      photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        imageQuality: 85,
      );
    } catch (error) {
      AppLog.warn('lib/screens/nutrition/nutrition_home_screen.dart', error);
      if (mounted) {
        _message(
          nutritionTextFor(
            context,
            'Could not open the camera.',
            'تعذر فتح الكاميرا.',
          ),
        );
      }
      return;
    }
    final path = photo?.path;
    if (path == null || !mounted) return;
    // The camera's file is temporary, so keep a copy inside the app.
    final storedPath = await const NutritionPhotoStore().save(path) ?? path;
    if (!mounted) return;
    final NutritionLogEntry entry;
    try {
      entry = await widget.repository.addPhotoEntry(
        mealId: mealId,
        date: _selectedDate,
        photoPath: storedPath,
      );
    } catch (error) {
      AppLog.warn('lib/screens/nutrition/nutrition_home_screen.dart', error);
      if (mounted) {
        _message(
          nutritionTextFor(
            context,
            'Could not save the photo.',
            'تعذر حفظ الصورة.',
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    _message(
      nutritionTextFor(
        context,
        'Meal saved with its photo.',
        'تم حفظ الوجبة مع الصورة.',
      ),
    );
    await _load();
    await _fillFromPhoto(entry);
  }

  /// Hands the photo to the analyzer. It returns null while nothing reads
  /// photos, so the entry keeps unknown calories until the service is connected.
  Future<void> _fillFromPhoto(NutritionLogEntry entry) async {
    final photoPath = entry.photoPath;
    if (photoPath == null) return;
    final values = await widget.mealPhotoAnalyzer.analyze(photoPath);
    if (values == null || !mounted) return;
    try {
      await widget.repository.updateEntry(
        entry.copyWith(nutrientsSnapshot: values),
      );
      if (mounted) await _load();
    } catch (error) {
      AppLog.warn('lib/screens/nutrition/nutrition_home_screen.dart', error);
      // The meal is already saved; a failed fill leaves the calories unknown.
    }
  }

  void _showUndoAdd(String entryId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nutritionTextFor(context, 'Food added', 'تمت إضافة الطعام'),
        ),
        action: SnackBarAction(
          label: nutritionTextFor(context, 'Undo', 'تراجع'),
          onPressed: () async {
            await widget.repository.deleteEntry(entryId);
            if (mounted) await _load();
          },
        ),
      ),
    );
  }

  Future<void> _editEntry(NutritionLogEntry entry) async {
    if (entry.isQuickCalories || entry.photoPath != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => NutritionQuickCaloriesScreen(
            repository: widget.repository,
            date: entry.date,
            mealId: entry.mealId,
            entry: entry,
          ),
        ),
      );
      await _load();
      return;
    }
    FoodItem? food;
    if (entry.foodId != null) {
      food = await widget.repository.getFoodById(entry.foodId!);
    }
    food = _foodFromEntrySnapshot(entry, food);
    if (!mounted) return;
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => NutritionFoodDetailsScreen(
          repository: widget.repository,
          food: food!,
          date: entry.date,
          mealId: entry.mealId,
          entry: entry,
        ),
      ),
    );
    if (!mounted) return;
    if (result is String && result.startsWith('deleted:')) {
      final id = result.substring('deleted:'.length);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nutritionTextFor(context, 'Entry removed', 'تم حذف السجل'),
          ),
          action: SnackBarAction(
            label: nutritionTextFor(context, 'Undo', 'تراجع'),
            onPressed: () async {
              await widget.repository.restoreEntry(id);
              if (mounted) await _load();
            },
          ),
        ),
      );
    }
    await _load();
  }

  FoodItem _foodFromEntrySnapshot(NutritionLogEntry entry, [FoodItem? source]) {
    final factor = entry.servingGrams <= 0
        ? 0.0
        : entry.servingGrams * entry.quantity / 100.0;
    double? per100(double? value) =>
        value == null || factor <= 0 ? null : value / factor;
    final savedServing = FoodServingOption(
      id: 'snapshot_serving_${entry.id}',
      label: entry.servingLabelSnapshot,
      grams: entry.servingGrams > 0 ? entry.servingGrams : 100,
    );
    final sourceServings = source?.servings ?? const <FoodServingOption>[];
    final servings =
        sourceServings.any((item) => item.label == savedServing.label)
        ? sourceServings
        : <FoodServingOption>[savedServing, ...sourceServings];
    return FoodItem(
      id: entry.foodId ?? 'snapshot_${entry.id}',
      name: source?.name ?? entry.foodNameSnapshot,
      localizedName: source?.localizedName,
      imageUrl: source?.imageUrl,
      source: source?.source ?? 'entry_snapshot',
      isCustom: source?.isCustom ?? false,
      servings: servings,
      nutrientsPer100g: NutritionValues(
        caloriesKcal: per100(entry.nutrientsSnapshot.caloriesKcal),
        proteinG: per100(entry.nutrientsSnapshot.proteinG),
        carbsG: per100(entry.nutrientsSnapshot.carbsG),
        fatG: per100(entry.nutrientsSnapshot.fatG),
        fiberG: per100(entry.nutrientsSnapshot.fiberG),
        sugarG: per100(entry.nutrientsSnapshot.sugarG),
        sodiumMg: per100(entry.nutrientsSnapshot.sodiumMg),
        saturatedFatG: per100(entry.nutrientsSnapshot.saturatedFatG),
      ),
    );
  }

  Future<void> _deleteEntry(NutritionLogEntry entry) async {
    await widget.repository.deleteEntry(entry.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nutritionTextFor(context, 'Entry removed', 'تم حذف السجل'),
        ),
        action: SnackBarAction(
          label: nutritionTextFor(context, 'Undo', 'تراجع'),
          onPressed: () async {
            await widget.repository.restoreEntry(entry.id);
            if (mounted) _load();
          },
        ),
      ),
    );
    await _load();
  }

  Future<void> _quickCalories(String mealId) async {
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => NutritionQuickCaloriesScreen(
          repository: widget.repository,
          date: _selectedDate,
          mealId: mealId,
        ),
      ),
    );
    if (!mounted) return;
    if (result is String) _showUndoAdd(result);
    await _load();
  }

  Future<void> _saveMeal(String mealId) async {
    final mealName = nutritionFormatMeal(mealId, context);
    final controller = TextEditingController(
      text: nutritionTextFor(context, 'My $mealName', 'وجبة $mealName'),
    );
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(nutritionTextFor(context, 'Save Meal', 'حفظ وجبة')),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: nutritionTextFor(context, 'Meal name', 'اسم الوجبة'),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(nutritionTextFor(context, 'Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(nutritionTextFor(context, 'Save', 'حفظ')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    try {
      await widget.repository.saveMealTemplate(
        name: name,
        sourceDate: _selectedDate,
        sourceMealId: mealId,
      );
      if (mounted) {
        _message(
          nutritionTextFor(
            context,
            'Meal saved for reuse.',
            'تم حفظ الوجبة لإعادة استخدامها.',
          ),
        );
      }
    } catch (error) {
      AppLog.warn('lib/screens/nutrition/nutrition_home_screen.dart', error);
      if (mounted) {
        _message(
          nutritionTextFor(
            context,
            'There are no entries in this meal to save.',
            'لا توجد أطعمة في هذه الوجبة لحفظها.',
          ),
        );
      }
    }
  }

  Future<void> _copyMeal(String mealId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NutritionCopyEntriesScreen(
          repository: widget.repository,
          sourceDate: _selectedDate,
          sourceMealId: mealId,
        ),
      ),
    );
    await _load();
  }

  Future<void> _openGoals() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NutritionGoalsScreen(
          repository: widget.repository,
          date: _selectedDate,
        ),
      ),
    );
    await _load();
  }

  Future<void> _openMacroDetails() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NutritionMacroDetailsScreen(
          repository: widget.repository,
          date: _selectedDate,
        ),
      ),
    );
  }

  Future<void> _openWeekly() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NutritionWeeklySummaryScreen(
          repository: widget.repository,
          endDate: _selectedDate,
        ),
      ),
    );
  }

  Future<void> _openCustomFood() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            NutritionCustomFoodScreen(repository: widget.repository),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openSavedMeals() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NutritionSavedMealsScreen(
          repository: widget.repository,
          date: _selectedDate,
        ),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openCopyEntries() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NutritionCopyEntriesScreen(
          repository: widget.repository,
          sourceDate: _selectedDate,
        ),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openMore() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NutritionSettingsScreen(
          repository: widget.repository,
          date: _selectedDate,
        ),
      ),
    );
    await _load();
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    _dayWatcher.scheduleCheck();
    final calories = _sumCalories(_entries);
    final calorieGoal = _positiveOrNull(_targets?.caloriesKcal);
    final remaining = calorieGoal == null ? null : calorieGoal - calories;
    final isToday =
        nutritionDateKey(_selectedDate) == nutritionDateKey(DateTime.now());
    final missingCalories = _missing(_entries, (values) => values.caloriesKcal);
    return Theme(
      data: nutritionTheme(),
      child: Scaffold(
        appBar: AppPageHeader(
          title: nutritionTextFor(context, 'Nutrition', 'التغذية'),
          actions: <Widget>[
            IconButton(
              tooltip: nutritionTextFor(
                context,
                'Weekly Summary',
                'الملخص الأسبوعي',
              ),
              onPressed: _openWeekly,
              icon: const Icon(Icons.insights_rounded),
            ),
            IconButton(
              tooltip: nutritionTextFor(
                context,
                'Nutrition Goals',
                'أهداف التغذية',
              ),
              onPressed: _openGoals,
              icon: const Icon(Icons.flag_outlined),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'quick') _quickCalories('snacks');
                if (value == 'custom') _openCustomFood();
                if (value == 'saved') _openSavedMeals();
                if (value == 'copy') _openCopyEntries();
                if (value == 'settings') _openMore();
              },
              itemBuilder: (_) => <PopupMenuEntry<String>>[
                PopupMenuItem(
                  value: 'quick',
                  child: Text(
                    nutritionTextFor(
                      context,
                      'Quick Add Calories',
                      'إضافة سعرات سريعًا',
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'custom',
                  child: Text(
                    nutritionTextFor(
                      context,
                      'Create Custom Food',
                      'إنشاء طعام مخصص',
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'saved',
                  child: Text(
                    nutritionTextFor(
                      context,
                      'Saved Meals & Recipes',
                      'الوجبات والوصفات المحفوظة',
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'copy',
                  child: Text(
                    nutritionTextFor(
                      context,
                      'Copy Meal or Day',
                      'نسخ وجبة أو يوم',
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'settings',
                  child: Text(
                    nutritionTextFor(
                      context,
                      'Nutrition Settings',
                      'إعدادات التغذية',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? NutritionErrorState(
                message: nutritionTextFor(
                  context,
                  'Could not load your nutrition records.',
                  'تعذر تحميل سجلات التغذية.',
                ),
                onRetry: _load,
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 24),
                  children: <Widget>[
                    _dateNavigation(isToday),
                    const SizedBox(height: 12),
                    NutritionCard(
                      child: Column(
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      nutritionTextFor(
                                        context,
                                        'Daily Calories',
                                        'السعرات اليومية',
                                      ),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        color: nutritionText,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      nutritionTextFor(
                                        context,
                                        'Consumed',
                                        'المستهلك',
                                      ),
                                      style: TextStyle(
                                        color: nutritionMuted,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      nutritionAmount(
                                        context,
                                        calories,
                                        'kcal',
                                      ),
                                      style: TextStyle(
                                        fontSize: 21,
                                        color: nutritionText,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      nutritionTextFor(
                                        context,
                                        'Remaining',
                                        'المتبقي',
                                      ),
                                      style: TextStyle(
                                        color: nutritionMuted,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      calorieGoal == null
                                          ? nutritionTextFor(
                                              context,
                                              'Set your goal',
                                              'حدد هدفك',
                                            )
                                          : nutritionAmount(
                                              context,
                                              remaining,
                                              'kcal',
                                            ),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color:
                                            remaining != null && remaining < 0
                                            ? appPalette.red
                                            : nutritionBlue,
                                      ),
                                    ),
                                    if (calorieGoal != null &&
                                        remaining != null &&
                                        remaining < 0)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          nutritionTextFor(
                                            context,
                                            'Target exceeded',
                                            'تم تجاوز الهدف',
                                          ),
                                          style: TextStyle(
                                            color: nutritionMuted,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    if (missingCalories > 0)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          nutritionMissingCaloriesLine(
                                            context,
                                            missingCalories,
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
                              NutritionProgressRing(
                                consumed: calories,
                                target: calorieGoal,
                                size: 134,
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: _calorieStat(
                                  nutritionTextFor(context, 'Target', 'الهدف'),
                                  calorieGoal == null
                                      ? '—'
                                      : nutritionAmount(
                                          context,
                                          calorieGoal,
                                          'kcal',
                                        ),
                                ),
                              ),
                              Expanded(
                                child: _calorieStat(
                                  nutritionTextFor(
                                    context,
                                    'Meals logged',
                                    'وجبات مسجلة',
                                  ),
                                  nutritionFraction(
                                    context,
                                    _entries.isEmpty
                                        ? 0
                                        : nutritionMealIds
                                              .where(
                                                (id) =>
                                                    _mealEntries(id).isNotEmpty,
                                              )
                                              .length,
                                    4,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _calorieStat(
                                  nutritionTextFor(
                                    context,
                                    'Entries',
                                    'السجلات',
                                  ),
                                  '${_entries.length}',
                                ),
                              ),
                            ],
                          ),
                          if (calorieGoal == null)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton.icon(
                                onPressed: _openGoals,
                                icon: const Icon(Icons.flag_outlined),
                                label: Text(
                                  nutritionTextFor(
                                    context,
                                    'Set your calorie goal',
                                    'حدد هدف السعرات',
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    NutritionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          NutritionSectionTitle(
                            nutritionTextFor(
                              context,
                              'Macronutrients',
                              'العناصر الغذائية',
                            ),
                            actionLabel: nutritionTextFor(
                              context,
                              'See Details',
                              'عرض التفاصيل',
                            ),
                            onAction: _openMacroDetails,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: <Widget>[
                              NutritionMacroTile(
                                label: nutritionTextFor(
                                  context,
                                  'Protein',
                                  'بروتين',
                                ),
                                consumed: _sumMacro(
                                  _entries,
                                  (value) => value.proteinG,
                                ),
                                target: _positiveOrNull(
                                  _targets?.effectiveProteinG,
                                ),
                                unit: 'g',
                                color: nutritionProtein,
                              ),
                              NutritionMacroTile(
                                label: nutritionTextFor(
                                  context,
                                  'Carbs',
                                  'كربوهيدرات',
                                ),
                                consumed: _sumMacro(
                                  _entries,
                                  (value) => value.carbsG,
                                ),
                                target: _positiveOrNull(
                                  _targets?.effectiveCarbsG,
                                ),
                                unit: 'g',
                                color: nutritionCarbs,
                              ),
                              NutritionMacroTile(
                                label: nutritionTextFor(context, 'Fat', 'دهون'),
                                consumed: _sumMacro(
                                  _entries,
                                  (value) => value.fatG,
                                ),
                                target: _positiveOrNull(
                                  _targets?.effectiveFatG,
                                ),
                                unit: 'g',
                                color: nutritionFat,
                              ),
                            ],
                          ),
                          if (_missing(_entries, (value) => value.proteinG) >
                                  0 ||
                              _missing(_entries, (value) => value.carbsG) > 0 ||
                              _missing(_entries, (value) => value.fatG) > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                nutritionTextFor(
                                  context,
                                  'Some entries have missing macro values. Known totals may be partial.',
                                  'بعض السجلات تفتقد قيم الماكروز؛ قد تكون الإجماليات جزئية.',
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
                    const SizedBox(height: 18),
                    NutritionSectionTitle(
                      nutritionTextFor(context, 'Today’s Meals', 'وجبات اليوم'),
                      actionLabel: nutritionTextFor(
                        context,
                        'Add calories',
                        'إضافة سعرات',
                      ),
                      onAction: () => _quickCalories('snacks'),
                    ),
                    if (_entries.isEmpty)
                      NutritionCard(
                        child: NutritionEmptyState(
                          title: nutritionTextFor(
                            context,
                            'No food logged yet',
                            'لم يتم تسجيل طعام بعد',
                          ),
                          message: nutritionTextFor(
                            context,
                            'Start tracking your meals to see your nutrition summary. The app will not add fake food records.',
                            'ابدأ تسجيل وجباتك لمتابعة التغذية. لن يضيف التطبيق سجلات طعام وهمية.',
                          ),
                          actionLabel: nutritionTextFor(
                            context,
                            'Add Your First Food',
                            'أضف أول طعام',
                          ),
                          onAction: () => _addFood('breakfast'),
                        ),
                      ),
                    ...nutritionMealIds.map(_mealCard),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openWeekly,
                      icon: const Icon(Icons.insights_rounded),
                      label: Text(
                        nutritionTextFor(
                          context,
                          'Review Weekly Summary',
                          'راجع الملخص الأسبوعي',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  String _entryTitle(NutritionLogEntry entry) => nutritionEntryTitle(
    context,
    entry,
    foodName: _foodsById[entry.id]?.nameFor(_languageCode),
  );

  Widget _dateNavigation(bool isToday) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: <Widget>[
        IconButton(
          tooltip: nutritionTextFor(context, 'Previous day', 'اليوم السابق'),
          onPressed: () => _changeDate(-1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _chooseDate,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                color: appPalette.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: nutritionBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: nutritionBlue,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      isToday
                          ? nutritionTextFor(
                              context,
                              'Today · ${nutritionFormatDate(context, _selectedDate)}',
                              'اليوم · ${nutritionFormatDate(context, _selectedDate)}',
                            )
                          : nutritionFormatDate(context, _selectedDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: nutritionText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: nutritionTextFor(context, 'Next day', 'اليوم التالي'),
          onPressed: isToday ? null : () => _changeDate(1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
        if (!isToday)
          TextButton(
            onPressed: () {
              setState(() => _selectedDate = nutritionDateOnly(DateTime.now()));
              _load();
            },
            child: Text(nutritionTextFor(context, 'Today', 'اليوم')),
          ),
      ],
    ),
  );

  Widget _calorieStat(String label, String value) => Column(
    children: <Widget>[
      Text(label, style: TextStyle(color: nutritionMuted, fontSize: 13)),
      const SizedBox(height: 4),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: nutritionText,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  Widget _mealCard(String mealId) {
    final entries = _mealEntries(mealId);
    final calories = _sumCalories(entries);
    final macroIncomplete = entries.any(
      (entry) =>
          entry.nutrientsSnapshot.proteinG == null ||
          entry.nutrientsSnapshot.carbsG == null ||
          entry.nutrientsSnapshot.fatG == null,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NutritionCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: nutritionPaleBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_mealIcon(mealId), color: nutritionBlue),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        nutritionFormatMeal(mealId, context),
                        style: TextStyle(
                          color: nutritionText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${nutritionAmount(context, calories, 'kcal')} · ${nutritionCountText(context, entries.length, nutritionItemsNoun)}${macroIncomplete && entries.isNotEmpty ? ' · ${nutritionTextFor(context, 'partial nutrients', 'بيانات جزئية')}' : ''}',
                        style: TextStyle(color: nutritionMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: nutritionTextFor(context, 'Add food', 'إضافة طعام'),
                  onPressed: () => _addFood(mealId),
                  icon: Icon(
                    Icons.add_circle_rounded,
                    color: nutritionBlue,
                    size: 29,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'quick') _quickCalories(mealId);
                    if (value == 'save') _saveMeal(mealId);
                    if (value == 'copy') _copyMeal(mealId);
                  },
                  itemBuilder: (_) => <PopupMenuEntry<String>>[
                    PopupMenuItem(
                      value: 'quick',
                      child: Text(
                        nutritionTextFor(
                          context,
                          'Quick Add Calories',
                          'إضافة سعرات سريعًا',
                        ),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'save',
                      child: Text(
                        nutritionTextFor(context, 'Save Meal', 'حفظ الوجبة'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'copy',
                      child: Text(
                        nutritionTextFor(context, 'Copy Meal', 'نسخ الوجبة'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (entries.isNotEmpty) ...<Widget>[
              const Divider(height: 10),
              ...entries.map(
                (entry) => Dismissible(
                  key: ValueKey<String>(entry.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: AlignmentDirectional.centerEnd,
                    padding: EdgeInsetsDirectional.only(end: 18),
                    decoration: BoxDecoration(
                      color: appPalette.tint(appPalette.red),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: appPalette.red,
                    ),
                  ),
                  confirmDismiss: (_) async => true,
                  onDismissed: (_) => _deleteEntry(entry),
                  child: Material(
                    color: Colors.transparent,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      onTap: () => _editEntry(entry),
                      title: Text(
                        _entryTitle(entry),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: nutritionText,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        nutritionServingWithQuantity(
                          context,
                          nutritionServingLabel(
                            context,
                            entry.servingLabelSnapshot,
                          ),
                          nutritionNumber(entry.quantity, decimals: 2),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: nutritionMuted, fontSize: 13),
                      ),
                      leading: entry.photoPath == null
                          ? null
                          : _entryPhoto(entry.photoPath!),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            _entryCaloriesLabel(entry),
                            style: TextStyle(
                              color: nutritionText,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: nutritionMuted,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 10),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    nutritionTextFor(
                      context,
                      'No items yet. Add food to this meal.',
                      'لا توجد عناصر بعد. أضف طعامًا لهذه الوجبة.',
                    ),
                    style: TextStyle(color: nutritionMuted, fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// A meal saved from a photo has no calories until the photo is read.
  String _entryCaloriesLabel(NutritionLogEntry entry) {
    final calories = entry.nutrientsSnapshot.caloriesKcal;
    if (calories != null) return nutritionAmount(context, calories, 'kcal');
    if (entry.photoPath != null) {
      return nutritionTextFor(context, 'Analyzing…', 'قيد التحليل');
    }
    return '— ${nutritionUnit(context, 'kcal')}';
  }

  Widget _entryPhoto(String path) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Image.file(
      File(path),
      width: 40,
      height: 40,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        width: 40,
        height: 40,
        color: nutritionPaleBlue,
        child: Icon(Icons.image_rounded, color: nutritionBlue, size: 18),
      ),
    ),
  );

  IconData _mealIcon(String mealId) {
    switch (mealId) {
      case 'breakfast':
        return Icons.wb_sunny_outlined;
      case 'lunch':
        return Icons.lunch_dining_rounded;
      case 'dinner':
        return Icons.dinner_dining_rounded;
      default:
        return Icons.cookie_outlined;
    }
  }
}
