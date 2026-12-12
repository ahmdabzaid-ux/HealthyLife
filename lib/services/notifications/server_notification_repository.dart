import '../../models/app_notification.dart';
import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../api/api_routes.dart';
import '../app_feedback.dart';
import '../auth_service.dart';
import 'notification_repository.dart';

/// The inbox, read from the account server.
///
/// The server sends the list as a bare array (not the `{succeeded, data}`
/// envelope the other endpoints use) and the unread count as a bare number, so
/// both shapes are accepted here. Nothing is cached: a notification that is
/// gone from the server must not stay on the screen.
class ServerNotificationRepository implements NotificationRepository {
  ServerNotificationRepository({ApiClient? client, AuthService? auth})
    : _clientOverride = client,
      _authOverride = auth;

  final ApiClient? _clientOverride;
  final AuthService? _authOverride;

  ApiClient get _client => _clientOverride ?? ApiClient.shared;
  AuthService get _auth => _authOverride ?? AuthService.instance;

  bool get _signedIn => _auth.currentAccount != null;

  @override
  Future<List<AppNotification>> fetch() async {
    if (!_signedIn) {
      throw const NotificationsUnavailable(NotificationsFailure.signedOut);
    }
    try {
      final ApiResponse response = await _client.get(ApiRoutes.notifications);
      return listFromBody(response.body);
    } on ApiException catch (error) {
      // A refusal, a 500 (the controller is not guarded yet) or a timeout: the
      // screen says it could not load, it never shows a broken list.
      AppLog.warn(
        'lib/services/notifications/server_notification_repository.dart',
        error,
      );
      throw const NotificationsUnavailable(NotificationsFailure.server);
    } catch (error) {
      AppLog.warn(
        'lib/services/notifications/server_notification_repository.dart',
        error,
      );
      throw const NotificationsUnavailable(NotificationsFailure.server);
    }
  }

  @override
  Future<int> unreadCount() async {
    if (!_signedIn) {
      throw const NotificationsUnavailable(NotificationsFailure.signedOut);
    }
    try {
      final ApiResponse response = await _client.get(
        ApiRoutes.notificationsUnreadCount,
      );
      final int? count = countFromBody(response.body);
      if (count == null) {
        throw const NotificationsUnavailable(NotificationsFailure.server);
      }
      return count;
    } on NotificationsUnavailable {
      rethrow;
    } on ApiException catch (error) {
      AppLog.warn(
        'lib/services/notifications/server_notification_repository.dart',
        error,
      );
      throw const NotificationsUnavailable(NotificationsFailure.server);
    } catch (error) {
      AppLog.warn(
        'lib/services/notifications/server_notification_repository.dart',
        error,
      );
      throw const NotificationsUnavailable(NotificationsFailure.server);
    }
  }

  @override
  Future<void> markRead(int id) async {
    if (!_signedIn) {
      throw const NotificationsUnavailable(NotificationsFailure.signedOut);
    }
    try {
      await _client.put(ApiRoutes.notificationRead(id));
    } on ApiException catch (error) {
      AppLog.warn(
        'lib/services/notifications/server_notification_repository.dart',
        error,
      );
      throw const NotificationsUnavailable(NotificationsFailure.server);
    } catch (error) {
      AppLog.warn(
        'lib/services/notifications/server_notification_repository.dart',
        error,
      );
      throw const NotificationsUnavailable(NotificationsFailure.server);
    }
  }

  /// The rows of `GET /api/Notifications`. Rows that cannot describe a
  /// notification are skipped instead of failing the whole list.
  static List<AppNotification> listFromBody(Object? body) {
    final Object? rows = body is Map ? body['data'] : body;
    if (rows is! List) {
      throw const NotificationsUnavailable(NotificationsFailure.server);
    }
    final List<AppNotification> notifications = <AppNotification>[];
    for (final Object? row in rows) {
      final AppNotification? notification = AppNotification.fromJson(row);
      if (notification != null) notifications.add(notification);
    }
    notifications.sort(
      (AppNotification a, AppNotification b) =>
          b.createdAt.compareTo(a.createdAt),
    );
    return notifications;
  }

  /// The number of `GET /api/Notifications/unread-count`, or null when the
  /// answer is not a number.
  static int? countFromBody(Object? body) {
    final Object? value = body is Map ? body['data'] : body;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}
