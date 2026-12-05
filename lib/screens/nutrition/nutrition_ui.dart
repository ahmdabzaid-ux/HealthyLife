import 'package:flutter/material.dart';

import '../../models/nutrition_models.dart';

const Color nutritionBlue = Color(0xFF245BFF);
const Color nutritionBackground = Color(0xFFF7F9FC);
const Color nutritionText = Color(0xFF172033);
const Color nutritionMuted = Color(0xFF75819A);
const Color nutritionBorder = Color(0xFFE4EBF7);
const Color nutritionPaleBlue = Color(0xFFEDF3FF);
const Color nutritionProtein = Color(0xFF28A86B);
const Color nutritionCarbs = Color(0xFF3288FF);
const Color nutritionFat = Color(0xFFFF9D45);

String nutritionTextFor(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

String nutritionNumber(double? value, {int decimals = 0}) {
  if (value == null) return '—';
  final rounded = value.toStringAsFixed(decimals);
  if (decimals == 0) return rounded;
  return rounded.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

String nutritionFormatDate(DateTime date) {
  const months = <String>['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

String nutritionFormatMeal(String mealId, BuildContext context) {
  switch (mealId) {
    case 'breakfast': return nutritionTextFor(context, 'Breakfast', 'الفطار');
    case 'lunch': return nutritionTextFor(context, 'Lunch', 'الغداء');
    case 'dinner': return nutritionTextFor(context, 'Dinner', 'العشاء');
    default: return nutritionTextFor(context, 'Snacks', 'وجبات خفيفة');
  }
}

const List<String> nutritionMealIds = <String>['breakfast', 'lunch', 'dinner', 'snacks'];

ThemeData nutritionTheme() => ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: nutritionBackground,
      colorScheme: ColorScheme.fromSeed(seedColor: nutritionBlue).copyWith(
        primary: nutritionBlue,
        surface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: nutritionBackground,
        foregroundColor: nutritionText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: nutritionText, fontSize: 20, fontWeight: FontWeight.w800),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: nutritionBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: nutritionBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: nutritionBlue, width: 1.5)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );

class NutritionCard extends StatelessWidget {
  const NutritionCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: nutritionBorder.withValues(alpha: 0.8)),
          boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x080E2B5C), blurRadius: 18, offset: Offset(0, 5))],
        ),
        child: child,
      );
}

class NutritionPrimaryButton extends StatelessWidget {
  const NutritionPrimaryButton({super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: icon == null ? const SizedBox.shrink() : Icon(icon),
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
          style: FilledButton.styleFrom(
            backgroundColor: nutritionBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor: nutritionBlue.withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      );
}

class NutritionSectionTitle extends StatelessWidget {
  const NutritionSectionTitle(this.title, {super.key, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: <Widget>[
          Expanded(child: Text(title, style: const TextStyle(color: nutritionText, fontSize: 16, fontWeight: FontWeight.w800))),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!, style: const TextStyle(color: nutritionBlue, fontWeight: FontWeight.w800))),
        ],
      );
}

class NutritionFoodThumb extends StatelessWidget {
  const NutritionFoodThumb({super.key, this.imageUrl, this.size = 52});
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: nutritionPaleBlue, borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? Icon(Icons.restaurant_rounded, color: nutritionBlue.withValues(alpha: 0.65), size: size * 0.48)
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(Icons.restaurant_rounded, color: nutritionBlue.withValues(alpha: 0.65), size: size * 0.48),
            ),
    );
  }
}

class NutritionProgressRing extends StatelessWidget {
  const NutritionProgressRing({super.key, required this.consumed, required this.target, this.size = 150});
  final double consumed;
  final double? target;
  final double size;

  @override
  Widget build(BuildContext context) {
    final progress = NutritionValues.safeProgress(consumed, target);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: target == null || target! <= 0 ? 0 : progress,
              strokeWidth: 11,
              strokeCap: StrokeCap.round,
              backgroundColor: const Color(0xFFE5EDFF),
              valueColor: const AlwaysStoppedAnimation<Color>(nutritionBlue),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(nutritionNumber(consumed), style: const TextStyle(color: nutritionText, fontSize: 25, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text(nutritionTextFor(context, 'of ${target == null ? '—' : nutritionNumber(target)} kcal', 'من ${target == null ? '—' : nutritionNumber(target)} سعرة'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: nutritionMuted, fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(target == null || target! <= 0 ? '—' : '${(progress * 100).round()}%',
                    style: const TextStyle(color: nutritionBlue, fontSize: 13, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NutritionMacroTile extends StatelessWidget {
  const NutritionMacroTile({super.key, required this.label, required this.consumed, required this.target, required this.unit, required this.color});
  final String label;
  final double? consumed;
  final double? target;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = NutritionValues.safeProgress(consumed, target);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(children: <Widget>[Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 5), Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: nutritionMuted, fontSize: 11, fontWeight: FontWeight.w700))) ]),
            const SizedBox(height: 7),
            Text('${nutritionNumber(consumed, decimals: 1)} $unit', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: nutritionText, fontWeight: FontWeight.w900, fontSize: 13)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(value: target == null || target! <= 0 ? 0 : progress, minHeight: 5, backgroundColor: color.withValues(alpha: 0.13), valueColor: AlwaysStoppedAnimation<Color>(color)),
            ),
            const SizedBox(height: 4),
            Text(target == null ? nutritionTextFor(context, 'Goal not set', 'لم يُحدد الهدف') : '/ ${nutritionNumber(target, decimals: 1)} $unit',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: nutritionMuted, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class NutritionEmptyState extends StatelessWidget {
  const NutritionEmptyState({super.key, required this.title, required this.message, this.icon = Icons.restaurant_menu_rounded, this.actionLabel, this.onAction});
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 12),
        child: Column(
          children: <Widget>[
            Container(width: 66, height: 66, decoration: const BoxDecoration(color: nutritionPaleBlue, shape: BoxShape.circle), child: Icon(icon, color: nutritionBlue, size: 30)),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(color: nutritionText, fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: nutritionMuted, height: 1.4)),
            if (actionLabel != null) ...<Widget>[
              const SizedBox(height: 14),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      );
}

class NutritionErrorState extends StatelessWidget {
  const NutritionErrorState({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          const Icon(Icons.cloud_off_rounded, size: 34, color: nutritionMuted),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: nutritionMuted)),
          TextButton(onPressed: onRetry, child: Text(nutritionTextFor(context, 'Retry', 'إعادة المحاولة'))),
        ]),
      );
}

class NutritionFoodRow extends StatelessWidget {
  const NutritionFoodRow({super.key, required this.food, required this.subtitle, required this.onTap, this.trailing, this.onAdd, this.isFavorite = false});
  final FoodItem food;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final VoidCallback? onAdd;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: NutritionFoodThumb(imageUrl: food.imageUrl, size: 50),
        title: Text(food.nameFor(Localizations.localeOf(context).languageCode), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: nutritionText)),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: nutritionMuted, fontSize: 12)),
        trailing: trailing ?? (onAdd != null
            ? IconButton(onPressed: onAdd, tooltip: nutritionTextFor(context, 'Add food', 'إضافة الطعام'), icon: const Icon(Icons.add_circle_rounded, color: nutritionBlue, size: 28))
            : Icon(isFavorite ? Icons.favorite_rounded : Icons.chevron_right_rounded, color: isFavorite ? Colors.pinkAccent : nutritionMuted)),
      );
}

String nutritionFoodFactsLabel(FoodItem food) {
  final kcal = food.nutrientsPer100g.caloriesKcal;
  return kcal == null ? '100 g · kcal —' : '100 g · ${nutritionNumber(kcal)} kcal';
}
