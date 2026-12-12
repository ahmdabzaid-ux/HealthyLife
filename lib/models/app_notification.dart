import 'package:flutter/foundation.dart';

/// One notification from the account server.
///
/// The server keeps both languages: [title] and [message] are the Arabic text
/// it wrote, [titleEn] and [messageEn] the English one. The screen prefers its
/// own Modern Standard Arabic for the kinds it knows (see
/// `notification_texts.dart`) and falls back to what the server sent.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.titleEn,
    this.messageEn,
    this.link,
  });

  final int id;

  /// The kind the server tagged it with: `Water`, `WaterReminder`,
  /// `Calories`, `VitalsReminder`, `MedicationReminder`.
  final String type;
  final String title;
  final String message;
  final String? titleEn;
  final String? messageEn;

  /// Where the notification points: `/water`, `/meals` or `/medical`.
  final String? link;
  final bool isRead;
  final DateTime createdAt;

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    type: type,
    title: title,
    message: message,
    titleEn: titleEn,
    messageEn: messageEn,
    link: link,
    isRead: isRead ?? this.isRead,
    createdAt: createdAt,
  );

  /// Reads one row of `GET /api/Notifications`. Null when the row cannot
  /// describe a notification, so one bad row never hides the rest.
  static AppNotification? fromJson(Object? row) {
    if (row is! Map) return null;
    final Object? id = row['id'];
    final Object? title = row['title'];
    final Object? message = row['message'];
    if (id is! num) return null;
    if (title is! String || title.trim().isEmpty) return null;
    final Object? createdAt = row['createdAt'];
    return AppNotification(
      id: id.toInt(),
      type: row['type'] is String ? row['type'] as String : '',
      title: title.trim(),
      message: message is String ? message.trim() : '',
      titleEn: row['titleEn'] is String ? row['titleEn'] as String : null,
      messageEn: row['messageEn'] is String ? row['messageEn'] as String : null,
      link: row['link'] is String ? row['link'] as String : null,
      isRead: row['isRead'] == true,
      createdAt: createdAt is String
          ? (DateTime.tryParse(createdAt) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}
