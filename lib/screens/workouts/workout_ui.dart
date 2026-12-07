import 'package:flutter/material.dart';

import '../../models/workout_models.dart';
import '../../app/app_palette.dart';

class WorkoutColors {
  WorkoutColors._();

  static Color get primary => appPalette.accent;
  static Color get primaryDark => appPalette.primaryDark;
  static Color get background => appPalette.background;
  static Color get text => appPalette.text;
  static Color get muted => appPalette.muted;
  static Color get border => appPalette.border;
  static Color get paleBlue => appPalette.tintBlue;
  static Color get palePurple => appPalette.tintPurple;
}

bool workoutIsArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

String workoutText(BuildContext context, String english, String arabic) =>
    workoutIsArabic(context) ? arabic : english;

String workoutSplitTitle(BuildContext context, WorkoutSplit split) =>
    workoutText(context, split.titleEn, split.titleAr);

String workoutSplitDescription(BuildContext context, WorkoutSplit split) =>
    workoutText(context, split.descriptionEn, split.descriptionAr);

String cardioActivityTitle(BuildContext context, CardioActivity activity) =>
    workoutText(context, activity.titleEn, activity.titleAr);

String cardioActivityDescription(
  BuildContext context,
  CardioActivity activity,
) => workoutText(context, activity.descriptionEn, activity.descriptionAr);

/// Wraps a numeric range such as `6–10` in a left-to-right isolate so that
/// Arabic text does not flip it to `10–6`.
String workoutNumericRange(String value) => '\u2066$value\u2069';

const List<String> _workoutMonthsEn = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _workoutMonthsAr = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// Dates follow the app language, like the rest of the app:
/// "Dec 6, 2026" / "6 ديسمبر 2026".
String workoutLocalizedDate(BuildContext context, DateTime date) {
  if (workoutIsArabic(context)) {
    return '${date.day} ${_workoutMonthsAr[date.month - 1]} ${date.year}';
  }
  return '${_workoutMonthsEn[date.month - 1]} ${date.day}, ${date.year}';
}

/// Arabic counts take their own forms: one, two, 3–10 and 11 and above.
String workoutArabicCount(
  int count, {
  required String zero,
  required String one,
  required String two,
  required String few,
  required String many,
}) {
  if (count <= 0) return zero;
  if (count == 1) return one;
  if (count == 2) return two;
  final int rest = count % 100;
  if (rest >= 3 && rest <= 10) return '$count $few';
  return '$count $many';
}

/// "3 جلسات محفوظة" instead of "3 جلسة محفوظة".
String workoutSessionCountLabel(BuildContext context, int count) {
  if (!workoutIsArabic(context)) {
    return count == 1
        ? '1 saved workout session'
        : '$count saved workout sessions';
  }
  return workoutArabicCount(
    count,
    zero: 'مفيش جلسات محفوظة',
    one: 'جلسة واحدة محفوظة',
    two: 'جلستان محفوظتان',
    few: 'جلسات محفوظة',
    many: 'جلسة محفوظة',
  );
}

/// "1 من 6 تمارين" instead of "1/6 تمارين".
String workoutExerciseProgressLabel(
  BuildContext context,
  int completed,
  int total,
) {
  if (!workoutIsArabic(context)) {
    return '$completed of $total exercises';
  }
  final String word = total >= 3 && total <= 10 ? 'تمارين' : 'تمرين';
  return '$completed من $total $word';
}

/// "3 تمارين النهارده" / "3 workouts today".
String workoutTodayWorkoutsLabel(BuildContext context, int count) {
  if (!workoutIsArabic(context)) {
    return count == 1 ? '1 workout today' : '$count workouts today';
  }
  return workoutArabicCount(
    count,
    zero: 'لا يوجد تمرين اليوم',
    one: 'تمرين واحد النهارده',
    two: 'تمرينين النهارده',
    few: 'تمارين النهارده',
    many: 'تمرين النهارده',
  );
}

String workoutMinutesLabel(BuildContext context, int minutes) {
  if (!workoutIsArabic(context)) return '$minutes min';
  if (minutes <= 0) return 'أقل من دقيقة';
  if (minutes == 1) return 'دقيقة واحدة';
  if (minutes == 2) return 'دقيقتان';
  if (minutes <= 10) return '$minutes دقائق';
  return '$minutes دقيقة';
}

String workoutExercisesDoneLabel(BuildContext context, int count) {
  if (!workoutIsArabic(context)) {
    return count == 1 ? '1 exercise' : '$count exercises';
  }
  if (count <= 0) return 'بدون حركات';
  if (count == 1) return 'حركة واحدة';
  if (count == 2) return 'حركتان';
  if (count <= 10) return '$count حركات';
  return '$count حركة';
}

/// Subtitle for the home dashboard's workouts card.
String workoutTodayDetailLabel(
  BuildContext context,
  int minutes,
  int exercises,
) {
  if (minutes <= 0 && exercises <= 0) {
    return workoutText(
      context,
      'Track your workout activity',
      'تابع نشاطك الرياضي',
    );
  }
  return '${workoutMinutesLabel(context, minutes)} • '
      '${workoutExercisesDoneLabel(context, exercises)}';
}

class WorkoutPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WorkoutPageAppBar({super.key, required this.title});

  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    title: Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
    ),
    backgroundColor: WorkoutColors.background,
    foregroundColor: WorkoutColors.text,
    elevation: 0,
    centerTitle: false,
  );
}

class WorkoutSectionTitle extends StatelessWidget {
  const WorkoutSectionTitle({
    super.key,
    required this.title,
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
            color: WorkoutColors.text,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      if (actionLabel != null && onAction != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: WorkoutColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          ),
          child: Text(
            actionLabel!,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
    ],
  );
}

class WorkoutImagePlaceholder extends StatelessWidget {
  const WorkoutImagePlaceholder({
    super.key,
    this.imageAsset,
    this.icon = Icons.fitness_center_rounded,
    this.height = 104,
    this.borderRadius = 16,
  });

  final String? imageAsset;
  final IconData icon;
  final double height;
  final double borderRadius;

  Widget _placeholder() => Container(
    height: height,
    width: double.infinity,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[appPalette.tintBlue, appPalette.surface],
      ),
      borderRadius: BorderRadius.circular(borderRadius),
    ),
    alignment: Alignment.center,
    child: Icon(
      icon,
      size: 38,
      color: WorkoutColors.primary.withValues(alpha: 0.72),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final asset = imageAsset;
    if (asset == null || asset.trim().isEmpty) return _placeholder();

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        asset,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      ),
    );
  }
}

class WorkoutPrimaryButton extends StatelessWidget {
  const WorkoutPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
  });

  final String label;

  /// Null shows the button disabled instead of looking tappable and doing
  /// nothing.
  final VoidCallback? onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      // The style sits on the label so the app's own font family still applies
      // instead of the label falling back to the platform default.
      label: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: appPalette.primary,
        foregroundColor: appPalette.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    ),
  );
}

class WorkoutGlassCard extends StatelessWidget {
  const WorkoutGlassCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: WorkoutColors.border),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: appPalette.shadow,
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class WorkoutSplitCard extends StatelessWidget {
  const WorkoutSplitCard({
    super.key,
    required this.split,
    required this.onTap,
    this.compact = false,
    this.isSelected = false,
  });

  final WorkoutSplit split;
  final VoidCallback onTap;
  final bool compact;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final title = workoutSplitTitle(context, split);
    final description = workoutSplitDescription(context, split);

    return Material(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: compact ? 164 : null,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: WorkoutColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              WorkoutImagePlaceholder(
                imageAsset: split.imageAsset,
                icon: split.icon,
                height: compact ? 82 : 112,
                borderRadius: 13,
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: WorkoutColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: compact ? 2 : 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: WorkoutColors.muted,
                  fontSize: 10.5,
                  height: 1.35,
                ),
              ),
              if (isSelected) ...<Widget>[
                const SizedBox(height: 7),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: WorkoutColors.paleBlue,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.check_circle_rounded,
                          size: 13,
                          color: WorkoutColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          workoutText(context, 'Active plan', 'الخطة النشطة'),
                          style: TextStyle(
                            color: WorkoutColors.primaryDark,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 7),
              Row(
                children: <Widget>[
                  Text(
                    workoutText(context, 'View overview', 'عرض النبذة'),
                    style: TextStyle(
                      color: WorkoutColors.primary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: WorkoutColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WorkoutFeatureCard extends StatelessWidget {
  const WorkoutFeatureCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.imageAsset,
    this.accent,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final String? imageAsset;
  /// Defaults to the palette's accent blue.
  final Color? accent;

  @override
  Widget build(BuildContext context) => Material(
    color: appPalette.surface,
    borderRadius: BorderRadius.circular(19),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: WorkoutColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            WorkoutImagePlaceholder(
              imageAsset: imageAsset,
              icon: icon,
              height: 92,
              borderRadius: 13,
            ),
            const SizedBox(height: 9),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: WorkoutColors.text,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: WorkoutColors.muted,
                fontSize: 10.5,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Text(
                  workoutText(context, 'Explore', 'استكشف'),
                  style: TextStyle(
                    color: accent ?? appPalette.accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: accent ?? appPalette.accent, size: 19),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class WorkoutSummaryMetric extends StatelessWidget {
  const WorkoutSummaryMetric({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Expanded(
    child: WorkoutGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: <Widget>[
          Icon(icon, color: WorkoutColors.primary, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: WorkoutColors.text,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: WorkoutColors.muted,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

class WorkoutHistoryEntryCard extends StatelessWidget {
  const WorkoutHistoryEntryCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.progressLabel,
    required this.onTap,
    this.progress,
    this.actionLabel,
    this.onAction,
    this.icon = Icons.fitness_center_rounded,
    this.iconColor,
    this.iconBackground,
  });

  final String title;
  final String subtitle;
  final String status;
  final String progressLabel;

  /// Null for sessions that have nothing to complete, such as cardio, which
  /// then show no bar at all.
  final double? progress;
  final VoidCallback onTap;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Cardio rows get a running icon so the list reads like the home one.
  final IconData icon;
  /// Default to the palette's accent blue on its pale blue.
  final Color? iconColor;
  final Color? iconBackground;

  @override
  Widget build(BuildContext context) => Material(
    color: appPalette.surface,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WorkoutColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconBackground ?? appPalette.tintBlue,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: iconColor ?? appPalette.accent),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: TextStyle(
                          color: WorkoutColors.text,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: WorkoutColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: WorkoutColors.muted,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    status,
                    style: TextStyle(
                      color: WorkoutColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
                Text(
                  progressLabel,
                  style: TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (progress != null) ...<Widget>[
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress!.clamp(0.0, 1.0).toDouble(),
                  minHeight: 7,
                  backgroundColor: WorkoutColors.paleBlue,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    WorkoutColors.primary,
                  ),
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 7),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.play_arrow_rounded, size: 17),
                  label: Text(actionLabel!),
                  style: TextButton.styleFrom(
                    foregroundColor: WorkoutColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

void showWorkoutComingSoon(
  BuildContext context,
  String english,
  String arabic,
) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(workoutText(context, english, arabic)),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
}
