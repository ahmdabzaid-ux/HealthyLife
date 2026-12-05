import 'package:flutter/material.dart';

import '../../models/workout_models.dart';

class WorkoutColors {
  WorkoutColors._();

  static const Color primary = Color(0xFF245BFF);
  static const Color primaryDark = Color(0xFF1748D8);
  static const Color background = Color(0xFFF7F9FC);
  static const Color text = Color(0xFF172033);
  static const Color muted = Color(0xFF71809A);
  static const Color border = Color(0xFFE8EEF8);
  static const Color paleBlue = Color(0xFFEAF1FF);
  static const Color palePurple = Color(0xFFF1EDFF);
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
          style: const TextStyle(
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
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFFEAF1FF), Color(0xFFF4F6FF)],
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
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: WorkoutColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: WorkoutColors.border),
      boxShadow: const <BoxShadow>[
        BoxShadow(
          color: Color(0x0D263B68),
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
  });

  final WorkoutSplit split;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final title = workoutSplitTitle(context, split);
    final description = workoutSplitDescription(context, split);

    return Material(
      color: Colors.white,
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
                style: const TextStyle(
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
                style: const TextStyle(
                  color: WorkoutColors.muted,
                  fontSize: 10.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: <Widget>[
                  Text(
                    workoutText(context, 'View overview', 'عرض النبذة'),
                    style: const TextStyle(
                      color: WorkoutColors.primary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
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
    this.accent = WorkoutColors.primary,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final String? imageAsset;
  final Color accent;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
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
              style: const TextStyle(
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
              style: const TextStyle(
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
                    color: accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: accent, size: 19),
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
            style: const TextStyle(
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
            style: const TextStyle(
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
    required this.progress,
    required this.onTap,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String status;
  final String progressLabel;
  final double progress;
  final VoidCallback onTap;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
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
                    color: WorkoutColors.paleBlue,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.fitness_center_rounded,
                    color: WorkoutColors.primary,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          color: WorkoutColors.text,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: WorkoutColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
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
                    style: const TextStyle(
                      color: WorkoutColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
                Text(
                  progressLabel,
                  style: const TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0).toDouble(),
                minHeight: 7,
                backgroundColor: WorkoutColors.paleBlue,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  WorkoutColors.primary,
                ),
              ),
            ),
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
