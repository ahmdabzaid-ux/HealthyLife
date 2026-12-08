import 'dart:math' as math;

DateTime nutritionDateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String nutritionDateKey(DateTime value) {
  final date = nutritionDateOnly(value);
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

double? _asDouble(dynamic value) =>
    value == null ? null : (value as num).toDouble();

class NutritionValues {
  const NutritionValues({
    this.caloriesKcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.fiberG,
    this.sugarG,
    this.sodiumMg,
    this.saturatedFatG,
  });

  final double? caloriesKcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final double? fiberG;
  final double? sugarG;
  final double? sodiumMg;
  final double? saturatedFatG;

  NutritionValues scale(double factor) => NutritionValues(
    caloriesKcal: caloriesKcal == null ? null : caloriesKcal! * factor,
    proteinG: proteinG == null ? null : proteinG! * factor,
    carbsG: carbsG == null ? null : carbsG! * factor,
    fatG: fatG == null ? null : fatG! * factor,
    fiberG: fiberG == null ? null : fiberG! * factor,
    sugarG: sugarG == null ? null : sugarG! * factor,
    sodiumMg: sodiumMg == null ? null : sodiumMg! * factor,
    saturatedFatG: saturatedFatG == null ? null : saturatedFatG! * factor,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'caloriesKcal': caloriesKcal,
    'proteinG': proteinG,
    'carbsG': carbsG,
    'fatG': fatG,
    'fiberG': fiberG,
    'sugarG': sugarG,
    'sodiumMg': sodiumMg,
    'saturatedFatG': saturatedFatG,
  };

  factory NutritionValues.fromJson(Map<String, dynamic> json) =>
      NutritionValues(
        caloriesKcal: _asDouble(json['caloriesKcal']),
        proteinG: _asDouble(json['proteinG']),
        carbsG: _asDouble(json['carbsG']),
        fatG: _asDouble(json['fatG']),
        fiberG: _asDouble(json['fiberG']),
        sugarG: _asDouble(json['sugarG']),
        sodiumMg: _asDouble(json['sodiumMg']),
        saturatedFatG: _asDouble(json['saturatedFatG']),
      );

  static NutritionValues fromPer100g(
    NutritionValues values,
    double grams,
    double quantity,
  ) {
    return values.scale((grams * quantity) / 100.0);
  }

  static double? sumKnown(
    Iterable<NutritionValues> values,
    double? Function(NutritionValues) pick,
  ) {
    final present = values.map(pick).whereType<double>().toList();
    if (present.isEmpty) return null;
    return present.fold<double>(0, (sum, value) => sum + value);
  }

  static int countMissing(
    Iterable<NutritionValues> values,
    double? Function(NutritionValues) pick,
  ) => values.where((item) => pick(item) == null).length;

  static double safeProgress(double? consumed, double? target) {
    if (consumed == null || target == null || target <= 0) return 0;
    return (consumed / target).clamp(0.0, 1.0).toDouble();
  }

  static double roundToOne(double value) => (value * 10).roundToDouble() / 10;

  static double clampQuantity(double value) => math.max(0.01, value);
}

class FoodServingOption {
  const FoodServingOption({
    required this.id,
    required this.label,
    required this.grams,
  });

  final String id;
  final String label;
  final double grams;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'label': label,
    'grams': grams,
  };

  factory FoodServingOption.fromJson(Map<String, dynamic> json) =>
      FoodServingOption(
        id: json['id'] as String,
        label: json['label'] as String,
        grams: (json['grams'] as num).toDouble(),
      );
}

class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.nutrientsPer100g,
    this.localizedName,
    this.imageUrl,
    this.source = 'user',
    this.isCustom = false,
    this.servings = const <FoodServingOption>[],
    this.updatedAt,
  });

  final String id;
  final String name;
  final String? localizedName;
  final String? imageUrl;
  final String source;
  final bool isCustom;
  final List<FoodServingOption> servings;
  final NutritionValues nutrientsPer100g;
  final DateTime? updatedAt;

  String nameFor(String languageCode) {
    if (languageCode == 'ar' &&
        localizedName != null &&
        localizedName!.trim().isNotEmpty) {
      return localizedName!;
    }
    return name;
  }

  List<FoodServingOption> get effectiveServings => servings.isEmpty
      ? const <FoodServingOption>[
          FoodServingOption(id: 'grams-100', label: '100 g', grams: 100),
        ]
      : servings;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'localizedName': localizedName,
    'imageUrl': imageUrl,
    'source': source,
    'isCustom': isCustom,
    'servings': servings.map((item) => item.toJson()).toList(),
    'nutrientsPer100g': nutrientsPer100g.toJson(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory FoodItem.fromJson(Map<String, dynamic> json) => FoodItem(
    id: json['id'] as String,
    name: json['name'] as String,
    localizedName: json['localizedName'] as String?,
    imageUrl: json['imageUrl'] as String?,
    source: json['source'] as String? ?? 'unknown',
    isCustom: json['isCustom'] as bool? ?? false,
    servings: (json['servings'] as List<dynamic>? ?? const <dynamic>[])
        .map(
          (item) => FoodServingOption.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList(),
    nutrientsPer100g: NutritionValues.fromJson(
      Map<String, dynamic>.from(
        json['nutrientsPer100g'] as Map? ?? const <String, dynamic>{},
      ),
    ),
    updatedAt: json['updatedAt'] == null
        ? null
        : DateTime.parse(json['updatedAt'] as String),
  );
}

class NutritionLogEntry {
  const NutritionLogEntry({
    required this.id,
    required this.foodNameSnapshot,
    required this.mealId,
    required this.date,
    required this.loggedAt,
    required this.servingLabelSnapshot,
    required this.servingGrams,
    required this.quantity,
    required this.nutrientsSnapshot,
    this.foodId,
    this.isQuickCalories = false,
    this.note,
    this.photoPath,
    this.deletedAt,
  });

  final String id;
  final String? foodId;
  final String foodNameSnapshot;
  final String mealId;
  final DateTime date;
  final DateTime loggedAt;
  final String servingLabelSnapshot;
  final double servingGrams;
  final double quantity;
  final NutritionValues nutrientsSnapshot;
  final bool isQuickCalories;
  final String? note;

  /// A photo of the meal kept with the entry as a reference, in the app's own
  /// folder. Null for entries logged without a photo.
  final String? photoPath;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  NutritionLogEntry copyWith({
    String? foodId,
    String? foodNameSnapshot,
    String? mealId,
    DateTime? date,
    DateTime? loggedAt,
    String? servingLabelSnapshot,
    double? servingGrams,
    double? quantity,
    NutritionValues? nutrientsSnapshot,
    bool? isQuickCalories,
    String? note,
    String? photoPath,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    bool clearNote = false,
  }) => NutritionLogEntry(
    id: id,
    foodId: foodId ?? this.foodId,
    foodNameSnapshot: foodNameSnapshot ?? this.foodNameSnapshot,
    mealId: mealId ?? this.mealId,
    date: nutritionDateOnly(date ?? this.date),
    loggedAt: loggedAt ?? this.loggedAt,
    servingLabelSnapshot: servingLabelSnapshot ?? this.servingLabelSnapshot,
    servingGrams: servingGrams ?? this.servingGrams,
    quantity: quantity ?? this.quantity,
    nutrientsSnapshot: nutrientsSnapshot ?? this.nutrientsSnapshot,
    isQuickCalories: isQuickCalories ?? this.isQuickCalories,
    note: clearNote ? null : (note ?? this.note),
    photoPath: photoPath ?? this.photoPath,
    deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'foodId': foodId,
    'foodNameSnapshot': foodNameSnapshot,
    'mealId': mealId,
    'date': nutritionDateKey(date),
    'loggedAt': loggedAt.toIso8601String(),
    'servingLabelSnapshot': servingLabelSnapshot,
    'servingGrams': servingGrams,
    'quantity': quantity,
    'nutrientsSnapshot': nutrientsSnapshot.toJson(),
    'isQuickCalories': isQuickCalories,
    'note': note,
    'photoPath': photoPath,
    'deletedAt': deletedAt?.toIso8601String(),
  };

  factory NutritionLogEntry.fromJson(Map<String, dynamic> json) =>
      NutritionLogEntry(
        id: json['id'] as String,
        foodId: json['foodId'] as String?,
        foodNameSnapshot: json['foodNameSnapshot'] as String? ?? 'Food entry',
        mealId: json['mealId'] as String? ?? 'snacks',
        date: DateTime.parse(json['date'] as String),
        loggedAt: DateTime.parse(json['loggedAt'] as String),
        servingLabelSnapshot: json['servingLabelSnapshot'] as String? ?? '—',
        servingGrams: (json['servingGrams'] as num? ?? 0).toDouble(),
        quantity: (json['quantity'] as num? ?? 1).toDouble(),
        nutrientsSnapshot: NutritionValues.fromJson(
          Map<String, dynamic>.from(
            json['nutrientsSnapshot'] as Map? ?? const <String, dynamic>{},
          ),
        ),
        isQuickCalories: json['isQuickCalories'] as bool? ?? false,
        note: json['note'] as String?,
        photoPath: json['photoPath'] as String?,
        deletedAt: json['deletedAt'] == null
            ? null
            : DateTime.parse(json['deletedAt'] as String),
      );
}

class NutritionTargets {
  const NutritionTargets({
    required this.effectiveFrom,
    this.caloriesKcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.macroTargetMode = 'grams',
    this.proteinPercent,
    this.carbsPercent,
    this.fatPercent,
  });

  final DateTime effectiveFrom;
  final double? caloriesKcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final String macroTargetMode;
  final double? proteinPercent;
  final double? carbsPercent;
  final double? fatPercent;

  double? get effectiveProteinG =>
      macroTargetMode == 'percent' &&
          caloriesKcal != null &&
          proteinPercent != null
      ? caloriesKcal! * proteinPercent! / 100 / 4
      : proteinG;
  double? get effectiveCarbsG =>
      macroTargetMode == 'percent' &&
          caloriesKcal != null &&
          carbsPercent != null
      ? caloriesKcal! * carbsPercent! / 100 / 4
      : carbsG;
  double? get effectiveFatG =>
      macroTargetMode == 'percent' && caloriesKcal != null && fatPercent != null
      ? caloriesKcal! * fatPercent! / 100 / 9
      : fatG;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'effectiveFrom': nutritionDateKey(effectiveFrom),
    'caloriesKcal': caloriesKcal,
    'proteinG': proteinG,
    'carbsG': carbsG,
    'fatG': fatG,
    'macroTargetMode': macroTargetMode,
    'proteinPercent': proteinPercent,
    'carbsPercent': carbsPercent,
    'fatPercent': fatPercent,
  };

  factory NutritionTargets.fromJson(Map<String, dynamic> json) =>
      NutritionTargets(
        effectiveFrom: DateTime.parse(json['effectiveFrom'] as String),
        caloriesKcal: _asDouble(json['caloriesKcal']),
        proteinG: _asDouble(json['proteinG']),
        carbsG: _asDouble(json['carbsG']),
        fatG: _asDouble(json['fatG']),
        macroTargetMode: json['macroTargetMode'] as String? ?? 'grams',
        proteinPercent: _asDouble(json['proteinPercent']),
        carbsPercent: _asDouble(json['carbsPercent']),
        fatPercent: _asDouble(json['fatPercent']),
      );
}

class SavedNutritionMealItem {
  const SavedNutritionMealItem({
    this.foodId,
    required this.foodName,
    required this.servingLabel,
    required this.servingGrams,
    required this.quantity,
    required this.nutrients,
  });

  final String? foodId;
  final String foodName;
  final String servingLabel;
  final double servingGrams;
  final double quantity;
  final NutritionValues nutrients;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'foodId': foodId,
    'foodName': foodName,
    'servingLabel': servingLabel,
    'servingGrams': servingGrams,
    'quantity': quantity,
    'nutrients': nutrients.toJson(),
  };

  factory SavedNutritionMealItem.fromJson(Map<String, dynamic> json) =>
      SavedNutritionMealItem(
        foodId: json['foodId'] as String?,
        foodName: json['foodName'] as String,
        servingLabel: json['servingLabel'] as String? ?? '—',
        servingGrams: (json['servingGrams'] as num? ?? 0).toDouble(),
        quantity: (json['quantity'] as num? ?? 1).toDouble(),
        nutrients: NutritionValues.fromJson(
          Map<String, dynamic>.from(
            json['nutrients'] as Map? ?? const <String, dynamic>{},
          ),
        ),
      );
}

class SavedNutritionMeal {
  const SavedNutritionMeal({
    required this.id,
    required this.name,
    required this.items,
    required this.createdAt,
    this.isRecipe = false,
  });

  final String id;
  final String name;
  final List<SavedNutritionMealItem> items;
  final DateTime createdAt;
  final bool isRecipe;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'items': items.map((item) => item.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'isRecipe': isRecipe,
  };

  factory SavedNutritionMeal.fromJson(Map<String, dynamic> json) =>
      SavedNutritionMeal(
        id: json['id'] as String,
        name: json['name'] as String,
        items: (json['items'] as List<dynamic>? ?? const <dynamic>[])
            .map(
              (item) => SavedNutritionMealItem.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        isRecipe: json['isRecipe'] as bool? ?? false,
      );
}

class NutritionFoodSelection {
  const NutritionFoodSelection({
    required this.servingId,
    required this.quantity,
  });

  final String servingId;
  final double quantity;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'servingId': servingId,
    'quantity': quantity,
  };

  factory NutritionFoodSelection.fromJson(Map<String, dynamic> json) =>
      NutritionFoodSelection(
        servingId: json['servingId'] as String,
        quantity: (json['quantity'] as num).toDouble(),
      );
}
