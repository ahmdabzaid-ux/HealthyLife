import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../models/nutrition_models.dart';
import '../common/app_format.dart';
import '../../app/app_palette.dart';

Color get nutritionBlue => appPalette.accent;
Color get nutritionBackground => appPalette.background;
Color get nutritionText => appPalette.text;
Color get nutritionMuted => appPalette.muted;
Color get nutritionBorder => appPalette.border;
Color get nutritionPaleBlue => appPalette.tintBlue;
Color get nutritionProtein => appPalette.green;
Color get nutritionCarbs => appPalette.waterBlue;
Color get nutritionFat => appPalette.orange;

String nutritionTextFor(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

bool nutritionIsArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

String nutritionNumber(double? value, {int decimals = 0}) =>
    appNumber(value, decimals: decimals);

/// Same number for a text field the user edits: no thousands separator.
String nutritionFieldNumber(double? value, {int decimals = 0}) =>
    appFieldNumber(value, decimals: decimals);

/// Dates follow the app language: "Dec 6, 2026" / "6 ديسمبر 2026".
String nutritionFormatDate(BuildContext context, DateTime date) =>
    appFormatDate(context, date);

/// Short weekday labels used by the weekly chart, Monday first.
const List<String> _nutritionWeekdaysEn = <String>[
  'M',
  'T',
  'W',
  'T',
  'F',
  'S',
  'S',
];
const List<String> _nutritionWeekdaysAr = <String>[
  'ن',
  'ث',
  'ر',
  'خ',
  'ج',
  'س',
  'ح',
];

String nutritionWeekdayLetter(BuildContext context, DateTime date) {
  final labels = nutritionIsArabic(context)
      ? _nutritionWeekdaysAr
      : _nutritionWeekdaysEn;
  return labels[(date.weekday - 1) % 7];
}

/// Units are translated but keep Latin digits, like the rest of the app.
String nutritionUnit(BuildContext context, String unit) {
  if (!nutritionIsArabic(context)) return unit;
  switch (unit) {
    case 'kcal':
      return 'سعرة';
    case 'g':
      return 'جم';
    case 'mg':
      return 'مجم';
    default:
      return unit;
  }
}

String nutritionAmount(
  BuildContext context,
  double? value,
  String unit, {
  int decimals = 0,
}) =>
    '${nutritionNumber(value, decimals: decimals)} ${nutritionUnit(context, unit)}';

class NutritionNoun {
  const NutritionNoun({
    required this.enOne,
    required this.enMany,
    required this.arZero,
    required this.arOne,
    required this.arTwo,
    required this.arFew,
    required this.arMany,
  });

  final String enOne;
  final String enMany;
  final String arZero;
  final String arOne;
  final String arTwo;
  final String arFew;
  final String arMany;
}

const NutritionNoun nutritionItemsNoun = NutritionNoun(
  enOne: 'item',
  enMany: 'items',
  arZero: 'لا عناصر',
  arOne: 'عنصر واحد',
  arTwo: 'عنصران',
  arFew: 'عناصر',
  arMany: 'عنصرًا',
);

const NutritionNoun nutritionEntriesNoun = NutritionNoun(
  enOne: 'entry',
  enMany: 'entries',
  arZero: 'لا سجلات',
  arOne: 'سجل واحد',
  arTwo: 'سجلان',
  arFew: 'سجلات',
  arMany: 'سجلًا',
);

const NutritionNoun nutritionDaysNoun = NutritionNoun(
  enOne: 'day',
  enMany: 'days',
  arZero: 'لا أيام',
  arOne: 'يوم واحد',
  arTwo: 'يومان',
  arFew: 'أيام',
  arMany: 'يومًا',
);

/// Arabic needs its own forms: 1 عنصر واحد، 2 عنصران، 3 عناصر، 11 عنصرًا.
String nutritionCountText(BuildContext context, int count, NutritionNoun noun) {
  if (!nutritionIsArabic(context)) {
    return '$count ${count == 1 ? noun.enOne : noun.enMany}';
  }
  if (count == 0) return noun.arZero;
  if (count == 1) return noun.arOne;
  if (count == 2) return noun.arTwo;
  if (count <= 10) return '$count ${noun.arFew}';
  return '$count ${noun.arMany}';
}

/// Keeps a number/unit fragment in reading order inside an Arabic sentence.
String nutritionLtr(BuildContext context, String text) =>
    nutritionIsArabic(context) ? '\u2066$text\u2069' : text;

/// "100 g x 1.5" and "2 / 4" flip around the symbols in Arabic. The quantity
/// goes first in Arabic ("1.5 x 100 جم"), which keeps the reading order right
/// without embedding controls.
String nutritionServingWithQuantity(
  BuildContext context,
  String servingLabel,
  String quantity,
) => nutritionIsArabic(context)
    ? '$quantity × $servingLabel'
    : '$servingLabel × $quantity';

/// "2 / 4" and "0/7" flip around the slash in Arabic without isolation.
String nutritionFraction(BuildContext context, int part, int whole) =>
    nutritionLtr(context, '$part / $whole');

String nutritionRatio(BuildContext context, int part, int whole) =>
    nutritionLtr(context, '$part/$whole');

String nutritionMissingCaloriesLine(BuildContext context, int count) {
  if (!nutritionIsArabic(context)) {
    return '$count ${count == 1 ? 'entry has' : 'entries have'} unknown calories';
  }
  if (count == 1) return 'سجل واحد سعراته غير معروفة';
  if (count == 2) return 'سجلان سعراتهما غير معروفة';
  if (count <= 10) return '$count سجلات سعراتها غير معروفة';
  return '$count سجلًا سعراتها غير معروفة';
}

/// Serving labels are stored in English ("100 g", "1 entry"); show them in the
/// app language without touching the stored record.
String nutritionServingLabel(BuildContext context, String label) {
  if (!nutritionIsArabic(context)) return label;
  if (label == '1 entry') return 'حصة واحدة';
  return label.replaceAllMapped(
    RegExp(r'(\d+(?:\.\d+)?)\s*g\b'),
    (match) => '${match[1]} ${nutritionUnit(context, 'g')}',
  );
}

/// The name shown for a logged entry: the food's current name in the app
/// language when the food still exists, otherwise the stored snapshot.
String nutritionEntryTitle(
  BuildContext context,
  NutritionLogEntry entry, {
  String? foodName,
}) {
  if (foodName != null && foodName.trim().isNotEmpty) return foodName;
  if (entry.photoPath != null && entry.foodNameSnapshot == 'Photo meal') {
    return nutritionTextFor(context, 'Meal photo', 'وجبة بصورة');
  }
  if (entry.isQuickCalories && entry.foodNameSnapshot == 'Quick Add Calories') {
    return nutritionTextFor(context, 'Quick Add Calories', 'سعرات سريعة');
  }
  return entry.foodNameSnapshot;
}

String nutritionFoodFactsLabel(BuildContext context, FoodItem food) {
  final kcal = food.nutrientsPer100g.caloriesKcal;
  final serving = '100 ${nutritionUnit(context, 'g')}';
  if (kcal == null) return '$serving · ${nutritionUnit(context, 'kcal')} —';
  return '$serving · ${nutritionAmount(context, kcal, 'kcal')}';
}

String nutritionFormatMeal(String mealId, BuildContext context) {
  switch (mealId) {
    case 'breakfast':
      return nutritionTextFor(context, 'Breakfast', 'الفطار');
    case 'lunch':
      return nutritionTextFor(context, 'Lunch', 'الغداء');
    case 'dinner':
      return nutritionTextFor(context, 'Dinner', 'العشاء');
    default:
      return nutritionTextFor(context, 'Snacks', 'وجبات خفيفة');
  }
}

const List<String> nutritionMealIds = <String>[
  'breakfast',
  'lunch',
  'dinner',
  'snacks',
];

/// The nutrition screens use the app theme, which is built from the palette,
/// so the app has one definition of its look instead of one per section.
ThemeData nutritionTheme() => AppTheme.of(appPalette);

class NutritionCard extends StatelessWidget {
  const NutritionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: nutritionBorder.withValues(alpha: 0.8)),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: appPalette.shadow,
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class NutritionPrimaryButton extends StatelessWidget {
  const NutritionPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });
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
        backgroundColor: appPalette.primary,
        foregroundColor: appPalette.onPrimary,
        disabledBackgroundColor: nutritionBlue.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
  );
}

class NutritionSectionTitle extends StatelessWidget {
  const NutritionSectionTitle(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            color: nutritionText,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      if (actionLabel != null)
        if (onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              actionLabel!,
              style: TextStyle(
                color: nutritionBlue,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        else
          // A label with no action must not look like a button.
          Text(
            actionLabel!,
            style: TextStyle(
              color: nutritionMuted,
              fontWeight: FontWeight.w800,
            ),
          ),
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
      decoration: BoxDecoration(
        color: nutritionPaleBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? Icon(
              Icons.restaurant_rounded,
              color: nutritionBlue.withValues(alpha: 0.65),
              size: size * 0.48,
            )
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                Icons.restaurant_rounded,
                color: nutritionBlue.withValues(alpha: 0.65),
                size: size * 0.48,
              ),
            ),
    );
  }
}

class NutritionProgressRing extends StatelessWidget {
  const NutritionProgressRing({
    super.key,
    required this.consumed,
    required this.target,
    this.size = 150,
  });
  final double consumed;
  final double? target;
  final double size;

  @override
  Widget build(BuildContext context) {
    final progress = NutritionValues.safeProgress(consumed, target);
    final targetText = target == null ? '—' : nutritionNumber(target);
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
              backgroundColor: appPalette.tintBlue,
              valueColor: AlwaysStoppedAnimation<Color>(nutritionBlue),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  nutritionNumber(consumed),
                  style: TextStyle(
                    color: nutritionText,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  nutritionTextFor(
                    context,
                    'of $targetText kcal',
                    'من $targetText ${nutritionUnit(context, 'kcal')}',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: nutritionMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  target == null || target! <= 0
                      ? '—'
                      : '${(progress * 100).round()}%',
                  style: TextStyle(
                    color: nutritionBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class NutritionMacroTile extends StatelessWidget {
  const NutritionMacroTile({
    super.key,
    required this.label,
    required this.consumed,
    required this.target,
    required this.unit,
    required this.color,
  });
  final String label;
  final double? consumed;
  final double? target;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = NutritionValues.safeProgress(consumed, target);
    final localizedUnit = nutritionUnit(context, unit);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: nutritionMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              '${nutritionNumber(consumed, decimals: 1)} $localizedUnit',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: nutritionText,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: target == null || target! <= 0 ? 0 : progress,
                minHeight: 5,
                backgroundColor: color.withValues(alpha: 0.13),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              target == null
                  ? nutritionTextFor(context, 'Goal not set', 'لم يُحدد الهدف')
                  : nutritionTextFor(
                      context,
                      '/ ${nutritionNumber(target, decimals: 1)} $localizedUnit',
                      'من ${nutritionNumber(target, decimals: 1)} $localizedUnit',
                    ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: nutritionMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class NutritionEmptyState extends StatelessWidget {
  const NutritionEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.restaurant_menu_rounded,
    this.actionLabel,
    this.onAction,
  });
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
        Container(
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            color: nutritionPaleBlue,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: nutritionBlue, size: 30),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: nutritionText,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: nutritionMuted, height: 1.4),
        ),
        if (actionLabel != null) ...<Widget>[
          const SizedBox(height: 14),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ],
    ),
  );
}

class NutritionErrorState extends StatelessWidget {
  const NutritionErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(Icons.cloud_off_rounded, size: 34, color: nutritionMuted),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: nutritionMuted),
        ),
        TextButton(onPressed: onRetry, child: Text(appRetryLabel(context))),
      ],
    ),
  );
}

class NutritionFoodRow extends StatelessWidget {
  const NutritionFoodRow({
    super.key,
    required this.food,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.onAdd,
    this.isFavorite = false,
  });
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
    title: Text(
      food.nameFor(Localizations.localeOf(context).languageCode),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontWeight: FontWeight.w800, color: nutritionText),
    ),
    subtitle: Text(
      subtitle,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: nutritionMuted, fontSize: 13),
    ),
    trailing:
        trailing ??
        (onAdd != null
            ? IconButton(
                onPressed: onAdd,
                tooltip: nutritionTextFor(context, 'Add food', 'إضافة الطعام'),
                icon: Icon(
                  Icons.add_circle_rounded,
                  color: nutritionBlue,
                  size: 28,
                ),
              )
            : Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.chevron_right_rounded,
                color: isFavorite ? appPalette.purple : nutritionMuted,
              )),
  );
}
