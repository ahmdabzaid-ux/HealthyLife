import '../../models/app_notification.dart';

/// Why the inbox has nothing to show.
enum NotificationsFailure {
  /// There is no signed-in account, so there is nobody to ask about.
  signedOut,

  /// The server refused, failed or answered something unexpected.
  server,
}

/// The inbox as the screen sees it.
abstract class NotificationRepository {
  /// The newest notifications first: `GET /api/Notifications`.
  Future<List<AppNotification>> fetch();

  /// How many are unread: `GET /api/Notifications/unread-count`.
  Future<int> unreadCount();

  /// Marks one read: `PUT /api/Notifications/{id}/read`.
  Future<void> markRead(int id);
}

/// Thrown when the inbox cannot be read, with the reason the screen shows.
class NotificationsUnavailable implements Exception {
  const NotificationsUnavailable(this.failure);

  final NotificationsFailure failure;

  @override
  String toString() => 'NotificationsUnavailable($failure)';
}
