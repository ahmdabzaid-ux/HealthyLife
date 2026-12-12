import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../models/app_notification.dart';
import '../../services/notifications/notification_repository.dart';
import '../../services/notifications/server_notification_repository.dart';
import '../../widgets/app_page_header.dart';
import '../water/water_home_screen.dart';
import 'notification_texts.dart';

/// The inbox: what the account server sent, newest first.
///
/// Unread rows are tinted and carry a dot, read rows are plain and carry the
/// arrow. A row can be swiped to mark it read without opening it, and opening
/// one marks it read too. There is no "mark all": the server has no endpoint
/// for it, so the screen does not offer what it cannot do.
class NotificationsInboxScreen extends StatefulWidget {
  const NotificationsInboxScreen({super.key, this.repository});

  final NotificationRepository? repository;

  @override
  State<NotificationsInboxScreen> createState() =>
      _NotificationsInboxScreenState();
}

class _NotificationsInboxScreenState extends State<NotificationsInboxScreen> {
  late final NotificationRepository _repository =
      widget.repository ?? ServerNotificationRepository();

  List<AppNotification> _items = <AppNotification>[];
  bool _loading = true;
  NotificationsFailure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      final List<AppNotification> items = await _repository.fetch();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on NotificationsUnavailable catch (error) {
      if (!mounted) return;
      setState(() {
        _failure = error.failure;
        _items = const <AppNotification>[];
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failure = NotificationsFailure.server;
        _items = const <AppNotification>[];
        _loading = false;
      });
    }
  }

  int get _unread => _items.where((AppNotification item) => !item.isRead).length;

  /// Marks one read, and puts it back unread when the server refuses so the
  /// screen never claims something that did not happen.
  Future<void> _markRead(AppNotification notification) async {
    if (notification.isRead) return;
    final int index = _items.indexWhere(
      (AppNotification item) => item.id == notification.id,
    );
    if (index < 0) return;
    setState(() => _items[index] = _items[index].copyWith(isRead: true));
    try {
      await _repository.markRead(notification.id);
    } on NotificationsUnavailable {
      if (!mounted) return;
      setState(() => _items[index] = _items[index].copyWith(isRead: false));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'notifCouldNotMarkRead'))),
      );
    }
  }

  /// Opening a notification marks it read and goes where it points.
  Future<void> _open(AppNotification notification) async {
    await _markRead(notification);
    if (!mounted) return;
    switch (notification.link) {
      case '/meals':
        // The inbox is opened from the nutrition screen, so going back is the
        // meal log.
        Navigator.of(context).maybePop();
      case '/water':
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => WaterHomeScreen()),
        );
      case '/medical':
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'notifScreenNotAdded'))),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppPageHeader(
      title: tr(context, 'notifications'),
      subtitle: _unread > 0
          ? trArgs(context, 'notifUnreadCount', <String>['$_unread'])
          : null,
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _failure != null
        ? _NotificationsMessage(
            icon: _failure == NotificationsFailure.signedOut
                ? Icons.lock_outline_rounded
                : Icons.cloud_off_rounded,
            title: _failure == NotificationsFailure.signedOut
                ? tr(context, 'notifSignInToSee')
                : tr(context, 'notifCouldNotLoad'),
            actionLabel: _failure == NotificationsFailure.signedOut
                ? null
                : tr(context, 'retry'),
            onAction: _failure == NotificationsFailure.signedOut ? null : _load,
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: _items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: <Widget>[
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.6,
                        child: _NotificationsMessage(
                          icon: Icons.notifications_off_rounded,
                          title: tr(context, 'notifEmptyTitle'),
                          message: tr(context, 'notifEmptyBody'),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int index) {
                      final AppNotification notification = _items[index];
                      return _NotificationRow(
                        notification: notification,
                        onTap: () => _open(notification),
                        onMarkRead: () => _markRead(notification),
                      );
                    },
                  ),
          ),
  );
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.notification,
    required this.onTap,
    required this.onMarkRead,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final Future<void> Function() onMarkRead;

  @override
  Widget build(BuildContext context) {
    final bool unread = !notification.isRead;
    return Dismissible(
      key: ValueKey<int>(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        decoration: BoxDecoration(
          color: appPalette.tint(appPalette.green),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.mark_email_read_rounded,
              color: appPalette.green,
              size: 21,
            ),
            const SizedBox(width: 8),
            Text(
              tr(context, 'notifMarkRead'),
              style: TextStyle(
                color: appPalette.green,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
      // The row stays in place and comes back read: the inbox is the server's
      // list, and nothing is hidden from it here.
      confirmDismiss: (_) async {
        await onMarkRead();
        return false;
      },
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: unread ? appPalette.tintBlue : appPalette.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: unread
                    ? appPalette.tintBlue
                    : appPalette.border.withValues(alpha: 0.8),
              ),
              boxShadow: unread
                  ? null
                  : <BoxShadow>[
                      BoxShadow(
                        color: appPalette.shadow,
                        blurRadius: 18,
                        offset: const Offset(0, 5),
                      ),
                    ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _NotificationTypeTile(type: notification.type),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        notificationTitle(context, notification),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: appPalette.text,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        notificationMessage(context, notification),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: appPalette.muted,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        notificationAge(
                          context,
                          notification.createdAt,
                          DateTime.now(),
                        ),
                        style: TextStyle(
                          color: appPalette.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // The dot says "new"; the chevron says "opens", so it
                      // stays on both rows and an unread one does not look
                      // like a label instead of a button.
                      if (unread)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsetsDirectional.only(end: 6),
                          decoration: BoxDecoration(
                            color: appPalette.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      Icon(
                        Icons.chevron_left_rounded,
                        color: appPalette.chevron,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The round icon that says what kind of notification this is.
class _NotificationTypeTile extends StatelessWidget {
  const _NotificationTypeTile({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color colour) = switch (type) {
      'Water' || 'WaterReminder' => (
        Icons.water_drop_rounded,
        appPalette.waterBlue,
      ),
      'Calories' => (Icons.restaurant_rounded, appPalette.orange),
      'MedicationReminder' => (Icons.medication_rounded, appPalette.purple),
      'VitalsReminder' => (Icons.monitor_heart_rounded, appPalette.red),
      _ => (Icons.notifications_rounded, appPalette.accent),
    };
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: appPalette.tint(colour),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: colour, size: 23),
    );
  }
}

/// The one shape the empty, signed-out and failed states share.
class _NotificationsMessage extends StatelessWidget {
  const _NotificationsMessage({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: appPalette.tintBlue,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, color: appPalette.accent, size: 40),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: appPalette.text,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (message != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: TextStyle(color: appPalette.muted, fontSize: 13),
            ),
          ],
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: appPalette.accent,
                  side: BorderSide(color: appPalette.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  actionLabel!,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
