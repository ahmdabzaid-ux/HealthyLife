import '../models/nutrition_models.dart';

/// Reads the nutrition of a meal from its photo.
///
/// This is the seam for food recognition: whoever connects the recognition
/// service implements this interface and passes it to the nutrition screen.
/// Nothing here calls a model or an API.
abstract class MealPhotoAnalyzer {
  /// Returns the values read from the photo, or null when the photo cannot be
  /// read. An entry whose photo has not been read keeps null calories and is
  /// shown as "تحليل" in the log.
  Future<NutritionValues?> analyze(String photoPath);
}

/// The default analyzer: nothing reads photos yet, so every photo is left for
/// later and the entry keeps its unknown calories.
class PendingMealPhotoAnalyzer implements MealPhotoAnalyzer {
  const PendingMealPhotoAnalyzer();

  @override
  Future<NutritionValues?> analyze(String photoPath) async => null;
}
