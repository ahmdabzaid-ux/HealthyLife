import 'package:flutter/material.dart';

import 'nutrition_ui.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';

/// The three ways to add food to a meal, picked from the sheet that opens when
/// the + on a meal card is tapped.
enum NutritionAddFoodChoice { photo, search, manual }

/// Opens the "add food" sheet and returns the picked way, or null when the
/// user closes it without picking anything.
Future<NutritionAddFoodChoice?> showNutritionAddFoodSheet(
  BuildContext context, {
  required String mealId,
  required DateTime date,
}) {
  return showModalBottomSheet<NutritionAddFoodChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    isScrollControlled: true,
    builder: (context) => Theme(
      data: nutritionTheme(),
      child: NutritionAddFoodSheet(mealId: mealId, date: date),
    ),
  );
}

/// "Add food" sheet: photograph the meal, search the food list, or type it in.
/// It knows the meal and the day, so the next screen does not ask again.
class NutritionAddFoodSheet extends StatelessWidget {
  const NutritionAddFoodSheet({
    super.key,
    required this.mealId,
    required this.date,
  });

  final String mealId;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final meal = nutritionFormatMeal(mealId, context);
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: appPalette.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: nutritionBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              tr(context, 'addFood'),
              style: TextStyle(
                color: nutritionText,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${tr(context, 'addTo')} $meal · ${nutritionFormatDate(context, date)}',
              style: TextStyle(color: nutritionMuted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            _NutritionAddFoodOption(
              icon: Icons.photo_camera_rounded,
              label: tr(context, 'takeAPhoto'),
              description: tr(context, 'photographTheMealAndLogIt'),
              onTap: () =>
                  Navigator.of(context).pop(NutritionAddFoodChoice.photo),
            ),
            const SizedBox(height: 10),
            _NutritionAddFoodOption(
              icon: Icons.search_rounded,
              label: tr(context, 'searchForFood'),
              description: tr(context, 'fromTheFoodListAndYourOwnFoods'),
              onTap: () =>
                  Navigator.of(context).pop(NutritionAddFoodChoice.search),
            ),
            const SizedBox(height: 10),
            _NutritionAddFoodOption(
              icon: Icons.edit_note_rounded,
              label: tr(context, 'enterManually'),
              description: tr(context, 'typeTheNameAndCaloriesYourself'),
              onTap: () =>
                  Navigator.of(context).pop(NutritionAddFoodChoice.manual),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: nutritionText,
                  side: BorderSide(color: nutritionBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  tr(context, 'cancel'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionAddFoodOption extends StatelessWidget {
  const _NutritionAddFoodOption({
    required this.icon,
    required this.label,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: appPalette.surface,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: nutritionBorder),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: nutritionPaleBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: nutritionBlue, size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: TextStyle(
                      color: nutritionText,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(color: nutritionMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: nutritionMuted, size: 20),
          ],
        ),
      ),
    ),
  );
}
