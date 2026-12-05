class WaterEntry {
  const WaterEntry({
    required this.id,
    required this.amountMl,
    required this.dateTime,
  });

  final String id;
  final int amountMl;
  final DateTime dateTime;

  WaterEntry copyWith({int? amountMl, DateTime? dateTime}) => WaterEntry(
        id: id,
        amountMl: amountMl ?? this.amountMl,
        dateTime: dateTime ?? this.dateTime,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'amountMl': amountMl,
        'dateTime': dateTime.toIso8601String(),
      };

  factory WaterEntry.fromJson(Map<String, dynamic> json) => WaterEntry(
        id: json['id'] as String,
        amountMl: (json['amountMl'] as num).toInt(),
        dateTime: DateTime.parse(json['dateTime'] as String),
      );
}

String waterFormatAmount(int amountMl) {
  if (amountMl >= 1000 && amountMl % 1000 == 0) {
    return '${amountMl ~/ 1000} L';
  }
  return '$amountMl ml';
}

String waterFormatLiters(int amountMl) {
  final value = amountMl / 1000;
  if (value == value.roundToDouble()) return '${value.toInt()}';
  return value.toStringAsFixed(1);
}

bool waterSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String waterFormatDate(DateTime date) {
  const months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

String waterFormatTime(DateTime dateTime) {
  final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
  final minute = dateTime.minute.toString().padLeft(2, '0');
  final period = dateTime.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}
