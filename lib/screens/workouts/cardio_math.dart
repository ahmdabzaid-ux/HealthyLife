import '../../models/cardio_session.dart';
import '../../models/workout_models.dart';
import '../../models/workout_session.dart';

/// Cardio numbers, worked out from the records. No Flutter imports, so the
/// estimates, the daily cap and the weekly window can be tested on their own.

/// The most cardio minutes one day can hold. Past this the app refuses the
/// session instead of quietly shortening it.
const int cardioDailyCapMinutes = 300;

/// Minutes in the shortest and longest session the form accepts.
const int cardioMinSessionMinutes = 5;
const int cardioMaxSessionMinutes = 300;

/// The default length of a new session.
const int cardioDefaultSessionMinutes = 30;

/// The Compendium formula: 0.0175 x MET x weight in kg x minutes.
///
/// Returns null when there is no weight on record, because the estimate cannot
/// be made up; the screens show a dash and ask for a weight instead.
int? cardioCalories({
  required double met,
  required double? weightKg,
  required int minutes,
}) {
  if (weightKg == null || weightKg <= 0 || minutes <= 0 || met <= 0) {
    return null;
  }
  return (0.0175 * met * weightKg * minutes).round();
}

bool cardioIsSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Every session recorded on [day].
List<CardioSession> cardioSessionsOnDay(
  List<CardioSession> sessions,
  DateTime day,
) => sessions
    .where((session) => cardioIsSameDay(session.recordedAt, day))
    .toList();

/// Minutes already logged on [day].
int cardioMinutesOnDay(List<CardioSession> sessions, DateTime day) {
  int total = 0;
  for (final session in cardioSessionsOnDay(sessions, day)) {
    total += session.minutes;
  }
  return total;
}

/// How many minutes are left under the daily cap on [day].
int cardioRemainingMinutes(List<CardioSession> sessions, DateTime day) {
  final left = cardioDailyCapMinutes - cardioMinutesOnDay(sessions, day);
  return left < 0 ? 0 : left;
}

/// True when adding [minutes] on [day] would pass the daily cap.
///
/// [replacing] is the session being edited, so its own minutes are not counted
/// twice.
bool cardioWouldExceedCap(
  List<CardioSession> sessions,
  DateTime day,
  int minutes, {
  CardioSession? replacing,
}) {
  final existing = cardioMinutesOnDay(
    sessions.where((session) => session.id != replacing?.id).toList(),
    day,
  );
  return existing + minutes > cardioDailyCapMinutes;
}

/// One day of the cardio week strip.
class CardioDay {
  const CardioDay({
    required this.day,
    required this.minutes,
    required this.sessions,
  });

  final DateTime day;

  /// Null when nothing was logged that day. A day with no session is not zero
  /// minutes of exercise; it is a day the app knows nothing about.
  final int? minutes;

  final List<CardioSession> sessions;
}

/// Seven days ending on [today], oldest first.
List<CardioDay> cardioWeek(List<CardioSession> sessions, DateTime today) {
  final start = DateTime(
    today.year,
    today.month,
    today.day,
  ).subtract(const Duration(days: 6));
  final days = <CardioDay>[];
  for (int i = 0; i < 7; i++) {
    final day = DateTime(start.year, start.month, start.day + i);
    final onDay = cardioSessionsOnDay(sessions, day);
    days.add(
      CardioDay(
        day: day,
        minutes: onDay.isEmpty
            ? null
            : onDay.fold<int>(0, (sum, session) => sum + session.minutes),
        sessions: onDay,
      ),
    );
  }
  return days;
}

/// Total minutes across the seven days shown.
int cardioWeekMinutes(List<CardioDay> week) =>
    week.fold<int>(0, (sum, day) => sum + (day.minutes ?? 0));

/// The catalogue filtered the way the screen shows it. [query] matches the
/// Arabic or the English name; the two filters are applied together.
List<CardioActivity> filterCardioActivities({
  required List<CardioActivity> activities,
  String query = '',
  CardioCategory? category,
  CardioIntensity? intensity,
}) {
  final needle = query.trim().toLowerCase();
  return activities.where((activity) {
    if (category != null && activity.category != category) return false;
    if (intensity != null && activity.intensity != intensity) return false;
    if (needle.isEmpty) return true;
    return activity.titleEn.toLowerCase().contains(needle) ||
        activity.titleAr.contains(needle) ||
        activity.descriptionEn.toLowerCase().contains(needle) ||
        activity.descriptionAr.contains(needle);
  }).toList();
}

/// A cardio session as a workout session, so the rest of the app counts it the
/// same way it counts a strength session: activity days, weekly sessions, the
/// goals card, the monthly report and the insights all read one list.
WorkoutSession cardioAsWorkoutSession(CardioSession session) {
  final start = session.recordedAt;
  return WorkoutSession(
    id: 'cardio:${session.id}',
    splitId: 'cardio',
    splitTitleEn: 'Cardio',
    splitTitleAr: 'كارديو',
    dayTitleEn: session.activityTitleEn,
    dayTitleAr: session.activityTitleAr,
    startedAt: start,
    finishedAt: start.add(Duration(minutes: session.minutes)),
    status: WorkoutSessionStatus.completed,
    exercises: const <WorkoutSessionExercise>[],
    calories: session.calories,
  );
}

/// The strength sessions and the cardio sessions as one history list.
List<WorkoutSession> mergeCardioIntoWorkouts({
  required List<WorkoutSession> workouts,
  required List<CardioSession> cardio,
}) {
  final merged = <WorkoutSession>[
    ...workouts,
    ...cardio.map(cardioAsWorkoutSession),
  ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  return merged;
}
