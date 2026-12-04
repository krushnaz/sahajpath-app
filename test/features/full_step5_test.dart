import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/repositories/auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/setup_options_repository.dart';
import 'package:sahajpath_app/features/notifications/data/notification_inbox_repository_impl.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/notifications/push/push_token_service.dart';
import 'package:sahajpath_app/features/parent_dashboard/data/repositories/parent_dashboard_repository_impl.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/student_account/data/repositories/student_account_repository_impl.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_home/data/repositories/home_repository_impl.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';

import '../support/fake_http.dart';

class _Students extends Mock implements StudentRepository {}

class _Auth extends Mock implements AuthRepository {}

class _Push implements PushTokenService {
  final calls = <String>[];

  @override
  Future<void> register() async => calls.add('register');

  @override
  Future<void> unregister() async => calls.add('unregister');
}

/// Full Step 5 inbox in the app (docs/API_DOCUMENTATION.md, "Full Step 5").
void main() {
  ApiClient client(FakeHttpAdapter adapter) => ApiClient(
    baseUrl: 'http://test/api/v1',
    dio: Dio()..httpClientAdapter = adapter,
    readToken: () async => 't',
    onUnauthorized: () {},
  );

  final now = DateTime.utc(2026, 12, 4, 12).toLocal();

  Map<String, dynamic> item(
    String id,
    String kind,
    String route, {
    bool read = false,
    Duration ago = const Duration(hours: 2),
  }) => {
    'id': id,
    'kind': kind,
    'studentId': 's1',
    'title': 'Title $id',
    'body': 'Body $id',
    'route': route,
    'read': read,
    'createdAt': now.toUtc().subtract(ago).toIso8601String(),
  };

  Map<String, dynamic> inbox(List<Object> items, {int unread = 1}) => {
    'items': items,
    'unread': unread,
    'nextBefore': null,
  };

  group('inbox repository', () {
    test('parses items, unread and cursor; skips broken items', () {
      final page = NotificationInboxRepositoryImpl.parse({
        'items': [
          item('n1', 'LOW_SCORE', '/parent/reports'),
          {'id': '', 'createdAt': '2026-12-04T10:00:00.000Z'},
          {'id': 'n3'},
        ],
        'unread': 3,
        'nextBefore': '2026-12-01T10:00:00.000Z',
      });
      expect(page.items.map((n) => n.id), ['n1']);
      expect(page.items.single.kind, 'LOW_SCORE');
      expect(page.items.single.route, '/parent/reports');
      expect(page.items.single.studentId, 's1');
      expect(page.items.single.read, isFalse);
      expect(page.unread, 3);
      expect(page.nextBefore, DateTime.utc(2026, 12, 1, 10));
      expect(NotificationInboxRepositoryImpl.parse({}).items, isEmpty);
    });

    test('list sends limit/before; mark read and read-all', () async {
      final adapter = FakeHttpAdapter({
        'GET /me/notifications': (_) => (status: 200, body: inbox([])),
        'POST /me/notifications/n%201/read': (_) => (status: 204, body: null),
        'POST /me/notifications/read-all': (_) =>
            (status: 200, body: {'updated': 4}),
      });
      final repo = NotificationInboxRepositoryImpl(client(adapter));
      await repo.list(before: DateTime.utc(2026, 12, 1), limit: 80);
      expect(adapter.requests.first.queryParameters, {
        'limit': 50,
        'before': '2026-12-01T00:00:00.000Z',
      });
      await repo.markRead('n 1');
      expect(await repo.markAllRead(), 4);
      expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
        'GET /me/notifications',
        'POST /me/notifications/n%201/read',
        'POST /me/notifications/read-all',
      ]);
    });
  });

  group('parent alerts', () {
    test('come from the inbox with server words and routes', () async {
      final adapter = FakeHttpAdapter({
        'GET /me/notifications': (_) => (
          status: 200,
          body: inbox([
            item('a', 'LOW_SCORE', '/parent/reports'),
            item('b', 'MISSED_DAYS', '/parent/home', read: true),
            item('c', 'HOMEWORK_DUE', '/parent/home'),
            item('d', 'SOMETHING_NEW', '/nowhere'),
          ]),
        ),
        'POST /me/notifications/a/read': (_) => (status: 204, body: null),
        'POST /me/notifications/read-all': (_) =>
            (status: 200, body: {'updated': 2}),
      });
      final repo = ParentDashboardRepositoryImpl(
        client(adapter),
        _Students(),
        now: () => now,
      );
      final alerts = await repo.alerts();
      expect(alerts.map((a) => a.kind), [
        AlertKind.lowScore,
        AlertKind.missedDay,
        AlertKind.homework,
        AlertKind.other,
      ]);
      expect(alerts.map((a) => a.category), [
        AlertCategory.scores,
        AlertCategory.study,
        AlertCategory.study,
        AlertCategory.study,
      ]);
      expect(alerts.first.title, 'Title a');
      expect(alerts.first.body, 'Body a');
      expect(alerts.first.timeLabel, '2 h ago');
      expect(alerts.first.actionLabel, NotificationStrings.viewReport);
      expect(alerts.first.route, '/parent/reports');
      expect(alerts[1].read, isTrue);
      expect(alerts.last.actionLabel, NotificationStrings.gotIt);

      await repo.markAlertRead('a');
      await repo.markAlertsRead();
      expect(adapter.requests.skip(1).map((r) => '${r.method} ${r.path}'), [
        'POST /me/notifications/a/read',
        'POST /me/notifications/read-all',
      ]);
    });
  });

  group('child notifications', () {
    test('come from the inbox and open their route', () async {
      final adapter = FakeHttpAdapter({
        'GET /me/notifications': (_) => (
          status: 200,
          body: inbox([
            item('h', 'HOMEWORK_OVERDUE', '/homework'),
            item('r', 'REVISION_DUE', '/home', ago: const Duration(days: 3)),
          ]),
        ),
        'POST /me/notifications/h/read': (_) => (status: 204, body: null),
      });
      final api = client(adapter);
      final repo = StudentAccountRepositoryImpl(
        api,
        SetupOptionsRepositoryImpl(api),
        now: () => now,
      );
      final items = await repo.notifications('s1');
      expect(items.map((n) => n.kind), [
        NotificationKind.homework,
        NotificationKind.practice,
      ]);
      expect(
        items.every((n) => n.action == NotificationAction.openRoute),
        true,
      );
      expect(items.first.actionLabel, NotificationStrings.openHomework);
      expect(items.first.route, '/homework');
      expect(items.last.actionLabel, NotificationStrings.open);
      expect(items.last.timeLabel, isNot(contains('ago')));
      await repo.markNotificationRead('s1', 'h');
      expect(adapter.requests.last.path, '/me/notifications/h/read');
    });

    test('home bell shows the inbox unread count; 0 when it fails', () async {
      final home = {'todayMinutes': 0, 'streakDays': 0, 'subjects': []};
      final ok = FakeHttpAdapter({
        'GET /students/s1/home': (_) => (status: 200, body: home),
        'GET /me/notifications': (_) =>
            (status: 200, body: inbox([], unread: 5)),
      });
      expect(
        (await HomeRepositoryImpl(client(ok)).overview('s1'))
            .unreadNotifications,
        5,
      );
      expect(ok.requests.last.queryParameters, containsPair('limit', 1));
      final failing = FakeHttpAdapter({
        'GET /students/s1/home': (_) => (status: 200, body: home),
      });
      expect(
        (await HomeRepositoryImpl(client(failing)).overview('s1'))
            .unreadNotifications,
        0,
      );
    });
  });

  group('route mapping', () {
    test('known server routes map to app routes', () {
      expect(notificationTarget('/homework'), (
        location: Routes.homework,
        push: true,
      ));
      expect(notificationTarget('/home'), (location: Routes.home, push: false));
      expect(notificationTarget('/parent/home'), (
        location: Routes.parentHome,
        push: false,
      ));
      expect(notificationTarget('/parent/reports'), (
        location: Routes.parentReports,
        push: false,
      ));
      expect(notificationTarget('/admin'), isNull);
      expect(notificationTarget(''), isNull);
      expect(notificationTarget(null), isNull);
    });

    test('time labels', () {
      final n = DateTime(2026, 12, 4, 12);
      expect(NotificationStrings.timeLabel(n, n), 'Just now');
      expect(
        NotificationStrings.timeLabel(
          n.subtract(const Duration(minutes: 5)),
          n,
        ),
        '5 min ago',
      );
      expect(
        NotificationStrings.timeLabel(DateTime(2026, 12, 3, 20), n),
        'Yesterday',
      );
      expect(NotificationStrings.timeLabel(DateTime(2026, 12, 1), n), '1 Dec');
    });
  });

  group('push token service', () {
    const parent = AuthSession(
      accessToken: 't',
      role: UserRole.parent,
      userId: 'p1',
    );

    test('registers after sign-in and unregisters before sign-out', () async {
      final auth = _Auth();
      final push = _Push();
      when(() => auth.signOut()).thenAnswer((_) async {
        push.calls.add('signOut');
      });
      final session = SessionCubit(
        restoreSession: RestoreSession(auth),
        signOut: SignOut(auth),
        pushTokens: push,
      );
      session.signedIn(parent);
      await Future<void>.delayed(Duration.zero);
      await session.signOut();
      expect(push.calls, ['register', 'unregister', 'signOut']);
      expect(session.state, const SessionState.unauthenticated());
      await session.close();
    });

    test('the no-op does nothing', () async {
      const noop = NoopPushTokenService();
      await noop.register();
      await noop.unregister();
    });
  });
}
