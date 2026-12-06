/// One saved cardio session.
///
/// The activity's names and MET value are snapshotted at save time, so an old
/// session keeps the numbers it was logged with even if the catalogue changes.
class CardioSession {
  const CardioSession({
    required this.id,
    required this.activityId,
    required this.activityTitleEn,
    required this.activityTitleAr,
    required this.minutes,
    required this.recordedAt,
    required this.met,
    this.distanceKm,
    this.calories,
    this.weightKg,
  });

  final String id;
  final String activityId;
  final String activityTitleEn;
  final String activityTitleAr;

  /// How long the session lasted, in minutes.
  final int minutes;

  /// The day the session counts for. Defaults to the day it was logged.
  final DateTime recordedAt;

  final double met;

  /// Distance in kilometres, when the activity tracks one.
  final double? distanceKm;

  /// The estimate worked out at save time, or null when the account has no
  /// weight yet. Null is stored as null, never as zero.
  final int? calories;

  /// The body weight the estimate used, so the number can be explained later.
  final double? weightKg;

  CardioSession copyWith({
    int? minutes,
    DateTime? recordedAt,
    double? distanceKm,
    int? calories,
    double? weightKg,
    bool clearDistance = false,
  }) => CardioSession(
    id: id,
    activityId: activityId,
    activityTitleEn: activityTitleEn,
    activityTitleAr: activityTitleAr,
    minutes: minutes ?? this.minutes,
    recordedAt: recordedAt ?? this.recordedAt,
    met: met,
    distanceKm: clearDistance ? null : (distanceKm ?? this.distanceKm),
    calories: calories ?? this.calories,
    weightKg: weightKg ?? this.weightKg,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'activityId': activityId,
    'activityTitleEn': activityTitleEn,
    'activityTitleAr': activityTitleAr,
    'minutes': minutes,
    'recordedAt': recordedAt.toIso8601String(),
    'met': met,
    'distanceKm': distanceKm,
    'calories': calories,
    'weightKg': weightKg,
  };

  factory CardioSession.fromJson(Map<String, dynamic> json) => CardioSession(
    id: json['id'] as String? ?? '',
    activityId: json['activityId'] as String? ?? '',
    activityTitleEn: json['activityTitleEn'] as String? ?? '',
    activityTitleAr: json['activityTitleAr'] as String? ?? '',
    minutes: (json['minutes'] as num?)?.toInt() ?? 0,
    recordedAt:
        DateTime.tryParse(json['recordedAt'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    met: (json['met'] as num?)?.toDouble() ?? 0,
    distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    calories: (json['calories'] as num?)?.toInt(),
    weightKg: (json['weightKg'] as num?)?.toDouble(),
  );
}
