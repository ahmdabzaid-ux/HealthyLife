import 'package:flutter/material.dart';

import '../../models/cardio_session.dart';
import '../../models/workout_models.dart';
import 'cardio_math.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';

/// Labels and pieces the cardio screens share, kept in the Workouts theme.

Color get cardioLowFill => appPalette.track;
Color get cardioModerateFill => appPalette.tint(appPalette.orange);
Color get cardioHighFill => appPalette.tint(appPalette.red);
Color get cardioModerateText => appPalette.orange;
Color get cardioHighText => appPalette.red;
Color get cardioSuccess => appPalette.green;
Color get cardioSuccessFill => appPalette.tint(appPalette.green);

String cardioCategoryLabel(BuildContext context, CardioCategory category) {
  return switch (category) {
    CardioCategory.indoor => workoutText(context, 'Indoor', 'داخلي'),
    CardioCategory.outdoor => workoutText(context, 'Outdoor', 'خارجي'),
    CardioCategory.bodyweight => workoutText(
      context,
      'Bodyweight',
      'وزن الجسم',
    ),
  };
}

String cardioIntensityLabel(BuildContext context, CardioIntensity intensity) {
  return switch (intensity) {
    CardioIntensity.light => workoutText(context, 'Low impact', 'خفيف'),
    CardioIntensity.moderate => workoutText(context, 'Moderate', 'متوسط'),
    CardioIntensity.high => workoutText(context, 'High intensity', 'عالي'),
  };
}

String cardioLevelLabel(BuildContext context, CardioLevel level) {
  return switch (level) {
    CardioLevel.beginner => workoutText(context, 'Beginner', 'مبتدئ'),
    CardioLevel.intermediate => workoutText(context, 'Intermediate', 'متوسط'),
    CardioLevel.advanced => workoutText(context, 'Advanced', 'متقدم'),
  };
}

Color cardioIntensityText(CardioIntensity intensity) {
  return switch (intensity) {
    CardioIntensity.light => WorkoutColors.muted,
    CardioIntensity.moderate => cardioModerateText,
    CardioIntensity.high => cardioHighText,
  };
}

Color cardioIntensityFill(CardioIntensity intensity) {
  return switch (intensity) {
    CardioIntensity.light => cardioLowFill,
    CardioIntensity.moderate => cardioModerateFill,
    CardioIntensity.high => cardioHighFill,
  };
}

String cardioActivityGoal(BuildContext context, CardioActivity activity) =>
    workoutText(context, activity.goalEn, activity.goalAr);

String cardioSessionTitle(BuildContext context, CardioSession session) =>
    workoutText(context, session.activityTitleEn, session.activityTitleAr);

/// "20–40 دقيقة" / "20–40 min".
///
/// The range goes through the left-to-right isolate so Arabic does not flip it
/// to "40–20".
String cardioDurationRange(BuildContext context, CardioActivity activity) {
  final range = workoutNumericRange(
    '${activity.minMinutes}\u2013${activity.maxMinutes}',
  );
  return workoutText(context, '$range min', '$range دقيقة');
}

/// "12 نشاط" / "12 activities".
String cardioCountLabel(BuildContext context, int count) {
  if (!workoutIsArabic(context)) {
    return count == 1 ? '1 activity' : '$count activities';
  }
  return workoutArabicCount(
    count,
    zero: 'لا توجد أنشطة',
    one: 'نشاط واحد',
    two: 'نشاطين',
    few: 'أنشطة',
    many: 'نشاط',
  );
}

/// A row of filter chips. [labels] holds the Arabic label first, English second.
class CardioFilterChips extends StatelessWidget {
  const CardioFilterChips({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<List<String>> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final isArabic = workoutIsArabic(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < labels.length; i++)
            Padding(
              padding: EdgeInsetsDirectional.only(
                end: i == labels.length - 1 ? 0 : 8,
              ),
              child: _CardioChip(
                label: labels[i][isArabic ? 0 : 1],
                active: i == index,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _CardioChip extends StatelessWidget {
  const _CardioChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? WorkoutColors.primary : appPalette.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: active ? WorkoutColors.primary : WorkoutColors.border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: active ? appPalette.onPrimary : WorkoutColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small rounded label, used for the activity's category, intensity and level.
class CardioTag extends StatelessWidget {
  const CardioTag({
    super.key,
    required this.label,
    this.color,
    this.background,
    this.icon,
  });

  final String label;
  final Color? color;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? WorkoutColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background ?? cardioLowFill,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The seven days ending today, with the total under them.
class CardioWeekStrip extends StatelessWidget {
  const CardioWeekStrip({super.key, required this.week, required this.today});

  final List<CardioDay> week;
  final DateTime today;

  static const List<String> _daysEn = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];
  static const List<String> _daysAr = <String>[
    'ن',
    'ث',
    'ر',
    'خ',
    'ج',
    'س',
    'ح',
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = workoutIsArabic(context);
    final total = cardioWeekMinutes(week);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: WorkoutColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  workoutText(context, 'Last 7 days', 'آخر 7 أيام'),
                  style: TextStyle(
                    color: WorkoutColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                total == 0
                    ? workoutText(
                        context,
                        'No minutes yet',
                        'لا توجد دقائق بعد',
                      )
                    : workoutText(
                        context,
                        '${workoutMinutesLabel(context, total)} total',
                        '${workoutMinutesLabel(context, total)} إجمالي',
                      ),
                style: TextStyle(
                  color: WorkoutColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: <Widget>[
              for (final day in week)
                Expanded(
                  child: _DayCell(
                    label: (isArabic ? _daysAr : _daysEn)[day.day.weekday - 1],
                    minutes: day.minutes,
                    isToday: cardioIsSameDay(day.day, today),
                    isArabic: isArabic,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.label,
    required this.minutes,
    required this.isToday,
    required this.isArabic,
  });

  final String label;
  final int? minutes;
  final bool isToday;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final hasMinutes = minutes != null && minutes! > 0;
    return Column(
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: isToday ? WorkoutColors.primary : WorkoutColors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hasMinutes
                ? WorkoutColors.paleBlue
                : (isToday ? appPalette.tintBlue : appPalette.background),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isToday ? WorkoutColors.primary : WorkoutColors.border,
              width: isToday ? 1.4 : 1,
            ),
          ),
          child: Text(
            hasMinutes ? '${minutes!}' : '\u2014',
            style: TextStyle(
              color: hasMinutes ? WorkoutColors.primary : WorkoutColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

/// One activity in the catalogue list.
class CardioActivityCard extends StatelessWidget {
  const CardioActivityCard({
    super.key,
    required this.activity,
    required this.onTap,
  });

  final CardioActivity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: WorkoutColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  _CardioVisual(activity: activity),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          cardioActivityTitle(context, activity),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: WorkoutColors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          cardioActivityDescription(context, activity),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: WorkoutColors.muted,
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  CardioTag(
                    label: cardioCategoryLabel(context, activity.category),
                    icon: switch (activity.category) {
                      CardioCategory.indoor => Icons.home_rounded,
                      CardioCategory.outdoor => Icons.park_rounded,
                      CardioCategory.bodyweight =>
                        Icons.accessibility_new_rounded,
                    },
                  ),
                  CardioTag(
                    label: cardioIntensityLabel(context, activity.intensity),
                    color: cardioIntensityText(activity.intensity),
                    background: cardioIntensityFill(activity.intensity),
                  ),
                  CardioTag(label: cardioLevelLabel(context, activity.level)),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: <Widget>[
                  Icon(
                    Icons.timer_outlined,
                    size: 13,
                    color: WorkoutColors.muted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    cardioDurationRange(context, activity),
                    style: TextStyle(
                      color: WorkoutColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    Icons.flag_outlined,
                    size: 13,
                    color: WorkoutColors.muted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      cardioActivityGoal(context, activity),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WorkoutColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    workoutText(context, 'Details', 'تفاصيل'),
                    style: TextStyle(
                      color: WorkoutColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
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

/// The activity's photo when the catalogue has one, and its icon until then.
class _CardioVisual extends StatelessWidget {
  const _CardioVisual({required this.activity});

  final CardioActivity activity;

  @override
  Widget build(BuildContext context) {
    final image = activity.imageAsset;
    if (image != null && image.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset(
          image,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _iconBox(),
        ),
      );
    }
    return _iconBox();
  }

  Widget _iconBox() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: WorkoutColors.paleBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Icon(activity.icon, color: WorkoutColors.primary, size: 26),
    );
  }
}

/// One logged session in the week log.
class CardioSessionTile extends StatelessWidget {
  const CardioSessionTile({
    super.key,
    required this.session,
    required this.onEdit,
    required this.onDelete,
  });

  final CardioSession session;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final parts = <String>[
      workoutMinutesLabel(context, session.minutes),
      if (session.distanceKm != null && session.distanceKm! > 0)
        workoutText(
          context,
          '${session.distanceKm!.toStringAsFixed(1)} km',
          '${session.distanceKm!.toStringAsFixed(1)} كم',
        ),
      if (session.calories != null)
        workoutText(
          context,
          '${session.calories} kcal',
          '${session.calories} سعرة',
        ),
    ];
    return Dismissible(
      key: ValueKey<String>('cardio-${session.id}'),
      background: Container(
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: WorkoutColors.paleBlue,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.edit_rounded, color: WorkoutColors.primary),
      ),
      secondaryBackground: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: cardioHighFill,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete_outline_rounded, color: cardioHighText),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onEdit();
          return false;
        }
        return true;
      },
      onDismissed: (_) => onDelete(),
      child: Material(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onEdit,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: WorkoutColors.border),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: WorkoutColors.paleBlue,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.directions_run_rounded,
                    size: 18,
                    color: WorkoutColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        cardioSessionTitle(context, session),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: WorkoutColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        parts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: WorkoutColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  workoutLocalizedDate(context, session.recordedAt),
                  style: TextStyle(color: WorkoutColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
