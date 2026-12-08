/// A manually recorded sleep session.
///
/// [startAt] is the bedtime date/time. [wakeUpAt] is the actual wake-up
/// date/time and may fall on the following calendar day.
enum SleepQuality { excellent, good, fair, poor }

class SleepRecord {
  const SleepRecord({
    required this.id,
    required this.startAt,
    required this.wakeUpAt,
    required this.quality,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final DateTime startAt;
  final DateTime wakeUpAt;
  final SleepQuality quality;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get durationMinutes => sleepWallClockMinutes(startAt, wakeUpAt);

  DateTime get sleepDate => DateTime(startAt.year, startAt.month, startAt.day);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'startAt': startAt.toIso8601String(),
    'wakeUpAt': wakeUpAt.toIso8601String(),
    'quality': quality.name,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory SleepRecord.fromJson(Map<String, dynamic> json) {
    final qualityName = json['quality'] as String? ?? 'good';
    final quality = SleepQuality.values.firstWhere(
      (value) => value.name == qualityName,
      orElse: () => SleepQuality.good,
    );
    final startAt = DateTime.parse(json['startAt'] as String);
    final wakeUpAt = DateTime.parse(json['wakeUpAt'] as String);
    final createdAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? startAt;
    final updatedAt =
        DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? createdAt;

    return SleepRecord(
      id: json['id'] as String,
      startAt: startAt,
      wakeUpAt: wakeUpAt,
      quality: quality,
      notes: json['notes'] as String? ?? '',
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

DateTime sleepDateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Minutes from bedtime to wake-up on the wall clock.
///
/// Counting clock time instead of elapsed time keeps a night that crosses a
/// daylight-saving change at its real length: 23:00 to 07:00 stays 8 hours on
/// the night the clocks move, even though only 7 hours of real time passed.
int sleepWallClockMinutes(DateTime startAt, DateTime wakeUpAt) {
  final startMinutes = startAt.hour * 60 + startAt.minute;
  final wakeMinutes = wakeUpAt.hour * 60 + wakeUpAt.minute;
  final dayGap = DateTime.utc(
    wakeUpAt.year,
    wakeUpAt.month,
    wakeUpAt.day,
  ).difference(DateTime.utc(startAt.year, startAt.month, startAt.day)).inDays;
  return dayGap * 24 * 60 + wakeMinutes - startMinutes;
}

String sleepFormatDate(DateTime value) {
  const months = <String>[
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
  return '${months[value.month - 1]} ${value.day}, ${value.year}';
}

String sleepFormatDuration(int totalMinutes) {
  if (totalMinutes <= 0) return '0m';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '${minutes}m';
  if (minutes == 0) return '${hours}h';
  return '${hours}h ${minutes}m';
}
