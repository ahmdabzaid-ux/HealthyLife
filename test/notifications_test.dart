import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/app/app_theme.dart';
import 'package:healthylife/models/app_notification.dart';
import 'package:healthylife/screens/notifications/notification_texts.dart';
import 'package:healthylife/screens/notifications/notifications_inbox_screen.dart';
import 'package:healthylife/screens/nutrition/nutrition_home_screen.dart';
import 'package:healthylife/services/notifications/notification_repository.dart';
import 'package:healthylife/services/notifications/server_notification_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';

import 'support/fake_nutrition_repository.dart';

Widget _app(Widget child, {Locale locale = const Locale('ar')}) => MaterialApp(
  locale: locale,
  theme: AppTheme.of(AppPalette.light),
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: child,
);

AppNotification _notification({
  required int id,
  String type = 'Water',
  String title = 'مبروك!',
  String message = 'حققت هدف المياه النهاردة، كمّل كده!',
  String? titleEn = 'Congratulations!',
  String? messageEn = 'You hit your water goal today. Keep it up!',
  String? link,
  bool isRead = false,
  Duration age = const Duration(minutes: 5),
}) => AppNotification(
  id: id,
  type: type,
  title: title,
  message: message,
  titleEn: titleEn,
  messageEn: messageEn,
  link: link,
  isRead: isRead,
  createdAt: DateTime.now().subtract(age),
);

class _FakeNotifications implements NotificationRepository {
  _FakeNotifications({List<AppNotification>? items, this.failure})
    : items = items ?? <AppNotification>[];

  List<AppNotification> items;
  NotificationsFailure? failure;
  final List<int> marked = <int>[];
  int fetches = 0;

  @override
  Future<List<AppNotification>> fetch() async {
    fetches++;
    if (failure != null) throw NotificationsUnavailable(failure!);
    return List<AppNotification>.of(items);
  }

  @override
  Future<int> unreadCount() async {
    if (failure != null) throw NotificationsUnavailable(failure!);
    return items.where((AppNotification item) => !item.isRead).length;
  }

  @override
  Future<void> markRead(int id) async {
    if (failure != null) throw NotificationsUnavailable(failure!);
    marked.add(id);
    items = <AppNotification>[
      for (final AppNotification item in items)
        if (item.id == id) item.copyWith(isRead: true) else item,
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  group('reading the server answer', () {
    test('a bare array of rows becomes the inbox, newest first', () {
      final List<AppNotification> items =
          ServerNotificationRepository.listFromBody(<Object?>[
            <String, Object?>{
              'id': 1,
              'title': 'تذكير المياه',
              'message': 'لسه ماسجّلتش مياه',
              'type': 'WaterReminder',
              'link': '/water',
              'isRead': false,
              'createdAt': '2026-12-12T00:00:00',
            },
            <String, Object?>{
              'id': 2,
              'title': 'مبروك!',
              'message': 'حققت هدف المياه',
              'type': 'Water',
              'isRead': true,
              'createdAt': '2026-12-12T02:00:00',
              'titleEn': 'Congratulations!',
              'messageEn': 'You hit your water goal today.',
            },
            // A row the app cannot read is skipped, not fatal.
            <String, Object?>{'id': 'not a number'},
          ]);

      expect(items.length, 2);
      expect(items.first.id, 2);
      expect(items.first.isRead, isTrue);
      expect(items.last.link, '/water');
      expect(items.last.titleEn, isNull);
    });

    test('the envelope shape is accepted too', () {
      final List<AppNotification> items =
          ServerNotificationRepository.listFromBody(<String, Object?>{
            'succeeded': true,
            'data': <Object?>[
              <String, Object?>{
                'id': 7,
                'title': 'مبروك!',
                'message': 'حققت هدف المياه',
                'type': 'Water',
                'createdAt': '2026-12-12T00:00:00',
              },
            ],
          });
      expect(items.single.id, 7);
    });

    test('an answer that is not a list is a failure, not an empty inbox', () {
      expect(
        () => ServerNotificationRepository.listFromBody('<html>500</html>'),
        throwsA(isA<NotificationsUnavailable>()),
      );
      expect(
        () => ServerNotificationRepository.listFromBody(null),
        throwsA(isA<NotificationsUnavailable>()),
      );
    });

    test('the unread count reads a number, a string, or the envelope', () {
      expect(ServerNotificationRepository.countFromBody(3), 3);
      expect(ServerNotificationRepository.countFromBody('4'), 4);
      expect(
        ServerNotificationRepository.countFromBody(<String, Object?>{'data': 5}),
        5,
      );
      expect(ServerNotificationRepository.countFromBody('nope'), isNull);
      expect(ServerNotificationRepository.countFromBody(null), isNull);
    });
  });

  group('the wording', () {
    testWidgets('known kinds are written in Modern Standard Arabic', (
      WidgetTester tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (BuildContext inner) {
              context = inner;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final AppNotification water = _notification(id: 1);
      expect(notificationTitle(context, water), 'مبروك!');
      expect(notificationMessage(context, water), 'حققت هدف الماء اليوم. واصل.');

      final AppNotification medicine = _notification(
        id: 2,
        type: 'MedicationReminder',
        title: 'تذكير بالدواء 💊',
        message: 'وقت جرعة فيتامين د (قرص)، متنساهاش!',
      );
      expect(notificationTitle(context, medicine), 'تذكير بالدواء');
      expect(
        notificationMessage(context, medicine),
        'حان موعد جرعتك. افتح السجل الصحي للتأكد.',
      );
    });

    testWidgets('an unknown kind keeps the server text', (
      WidgetTester tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (BuildContext inner) {
              context = inner;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      final AppNotification other = _notification(
        id: 3,
        type: 'SomethingNew',
        title: 'عنوان من السيرفر',
        message: 'نص من السيرفر',
      );
      expect(notificationTitle(context, other), 'عنوان من السيرفر');
      expect(notificationMessage(context, other), 'نص من السيرفر');
    });

    testWidgets('English comes from the server', (WidgetTester tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (BuildContext inner) {
              context = inner;
              return const SizedBox.shrink();
            },
          ),
          locale: const Locale('en'),
        ),
      );
      final AppNotification water = _notification(id: 4);
      expect(notificationTitle(context, water), 'Congratulations!');
      expect(
        notificationMessage(context, water),
        contains('water goal today'),
      );
    });

    testWidgets('the age reads in minutes, hours and days', (
      WidgetTester tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (BuildContext inner) {
              context = inner;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      final DateTime now = DateTime(2026, 12, 12, 12);
      String age(Duration elapsed) =>
          notificationAge(context, now.subtract(elapsed), now);
      // The four Arabic shapes, on every unit that has them.
      expect(age(const Duration(seconds: 20)), 'الآن');
      expect(age(const Duration(minutes: 1)), 'منذ دقيقة');
      expect(age(const Duration(minutes: 2)), 'منذ دقيقتين');
      expect(age(const Duration(minutes: 3)), 'منذ 3 دقائق');
      expect(age(const Duration(minutes: 10)), 'منذ 10 دقائق');
      expect(age(const Duration(minutes: 11)), 'منذ 11 دقيقة');
      expect(age(const Duration(minutes: 59)), 'منذ 59 دقيقة');
      expect(age(const Duration(hours: 1)), 'منذ ساعة');
      expect(age(const Duration(hours: 2)), 'منذ ساعتين');
      expect(age(const Duration(hours: 4)), 'منذ 4 ساعات');
      expect(age(const Duration(hours: 11)), 'منذ 11 ساعة');
      expect(age(const Duration(hours: 23)), 'منذ 23 ساعة');
      expect(age(const Duration(days: 1)), 'أمس');
      expect(age(const Duration(days: 2)), 'منذ يومين');
      expect(age(const Duration(days: 3)), 'منذ 3 أيام');
      expect(age(const Duration(days: 10)), 'منذ 10 أيام');
      expect(age(const Duration(days: 11)), 'منذ 11 يوم');
    });
  });

  group('the inbox', () {
    testWidgets('shows the unread row differently from the read one', (
      WidgetTester tester,
    ) async {
      final _FakeNotifications repository = _FakeNotifications(
        items: <AppNotification>[
          _notification(id: 1, link: '/water'),
          _notification(id: 2, isRead: true, title: 'ما شاء الله!'),
        ],
      );
      await tester.pumpWidget(
        _app(NotificationsInboxScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      expect(find.text('الإشعارات'), findsOneWidget);
      expect(find.text('1 غير مقروءة'), findsOneWidget);
      // Both rows carry the arrow, because both open; the dot only marks the
      // unread one. The dot is a drawn circle, so count the containers.
      expect(find.byIcon(Icons.chevron_left_rounded), findsNWidgets(2));
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).shape == BoxShape.circle,
        ),
        findsOneWidget,
      );
    });

    testWidgets('a tap marks it read and opens where it points', (
      WidgetTester tester,
    ) async {
      final _FakeNotifications repository = _FakeNotifications(
        items: <AppNotification>[
          _notification(id: 9, link: '/medical'),
        ],
      );
      await tester.pumpWidget(
        _app(NotificationsInboxScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('مبروك!'));
      await tester.pumpAndSettle();

      expect(repository.marked, <int>[9]);
      // /medical has no screen in the app yet, so it says so.
      expect(find.text('هذه الشاشة لم تُضف إلى التطبيق بعد.'), findsOneWidget);
    });

    testWidgets('a swipe marks it read and the row stays', (
      WidgetTester tester,
    ) async {
      final _FakeNotifications repository = _FakeNotifications(
        items: <AppNotification>[
          _notification(id: 5, link: '/water'),
        ],
      );
      await tester.pumpWidget(
        _app(NotificationsInboxScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      // RTL: end-to-start is a drag toward the start edge, i.e. rightwards.
      await tester.drag(find.text('مبروك!'), const Offset(400, 0));
      await tester.pumpAndSettle();

      expect(repository.marked, <int>[5]);
      // Still one row, now read: the arrow took the dot's place.
      expect(find.text('مبروك!'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    });

    testWidgets('with nothing to show it says so', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(NotificationsInboxScreen(repository: _FakeNotifications())),
      );
      await tester.pumpAndSettle();

      expect(find.text('لا توجد إشعارات'), findsOneWidget);
      expect(find.text('ستصلك هنا التذكيرات والإنجازات.'), findsOneWidget);
    });

    testWidgets('signed out asks for a sign-in instead of a list', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          NotificationsInboxScreen(
            repository: _FakeNotifications(
              failure: NotificationsFailure.signedOut,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('سجّل الدخول لعرض إشعاراتك.'), findsOneWidget);
      expect(find.text('حاول مرة أخرى'), findsNothing);
    });

    testWidgets('a failed load offers a retry that loads the list', (
      WidgetTester tester,
    ) async {
      final _FakeNotifications repository = _FakeNotifications(
        failure: NotificationsFailure.server,
      );
      await tester.pumpWidget(
        _app(NotificationsInboxScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      expect(find.text('تعذر تحميل إشعاراتك.'), findsOneWidget);

      repository.failure = null;
      repository.items = <AppNotification>[_notification(id: 1)];
      await tester.tap(find.text('حاول مرة أخرى'));
      await tester.pumpAndSettle();

      expect(find.text('مبروك!'), findsOneWidget);
    });
  });

  group('the bell', () {
    testWidgets('the nutrition header carries the count and opens the inbox', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final _FakeNotifications notifications = _FakeNotifications(
        items: <AppNotification>[
          _notification(id: 1),
          _notification(id: 2),
          _notification(id: 3),
          _notification(id: 4, isRead: true),
        ],
      );
      await tester.pumpWidget(
        _app(
          NutritionHomeScreen(
            repository: FakeNutritionRepository(),
            notifications: notifications,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.byTooltip('الإشعارات'));
      await tester.pumpAndSettle();

      expect(find.text('الإشعارات'), findsWidgets);
      expect(notifications.fetches, 1);
    });

    testWidgets('a bell with nothing unread shows no number', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          NutritionHomeScreen(
            repository: FakeNutritionRepository(),
            notifications: _FakeNotifications(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('الإشعارات'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byTooltip('الإشعارات'),
          matching: find.text('0'),
        ),
        findsNothing,
      );
    });

    testWidgets('a failing count leaves a plain bell, not a broken screen', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          NutritionHomeScreen(
            repository: FakeNutritionRepository(),
            notifications: _FakeNotifications(
              failure: NotificationsFailure.server,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('الإشعارات'), findsOneWidget);
      expect(find.text('التغذية'), findsOneWidget);
    });
  });
}
