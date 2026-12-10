import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/services/meal_photo_analyzer.dart';

/// Stands in for the food-recognition service that is not connected yet.
class _FixedAnalyzer implements MealPhotoAnalyzer {
  _FixedAnalyzer(this.values);

  final NutritionValues? values;
  final List<String> seen = <String>[];

  @override
  Future<NutritionValues?> analyze(String photoPath) async {
    seen.add(photoPath);
    return values;
  }
}

void main() {
  group('PendingMealPhotoAnalyzer', () {
    test('leaves every photo unread, so the entry keeps unknown calories', () async {
      const MealPhotoAnalyzer analyzer = PendingMealPhotoAnalyzer();

      expect(await analyzer.analyze('/tmp/meal.jpg'), isNull);
      expect(await analyzer.analyze(''), isNull);
    });
  });

  test('the interface takes any analyzer and hands back its values', () async {
    final _FixedAnalyzer analyzer = _FixedAnalyzer(
      const NutritionValues(caloriesKcal: 420, proteinG: 22),
    );

    final NutritionValues? values = await analyzer.analyze('/tmp/meal.jpg');

    expect(analyzer.seen, <String>['/tmp/meal.jpg']);
    expect(values?.caloriesKcal, 420);
    expect(values?.proteinG, 22);
    expect(values?.carbsG, isNull);
  });
}
