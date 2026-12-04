import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/notifications/domain/inbox_notification.dart';
import 'package:sahajpath_app/features/notifications/notifications_injection.dart';
import 'package:sahajpath_app/features/notifications/presentation/inbox_refresh.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/notifications/push/fcm_push_token_service.dart';
import 'package:sahajpath_app/features/notifications/push/push_messaging.dart';
import 'package:sahajpath_app/features/notifications/push/push_tap_handler.dart';
import 'package:sahajpath_app/features/notifications/push/push_token_service.dart';

import '../support/fake_http.dart';

/// Firebase stand-in: everything is driven by the test.
class _FakeMessaging implements PushMessaging {
  bool permission = true;
  String? token = 'fcm-token-aaaaaaaaaaaaaaaaaaaa';
  PushPayload? initial;
  int permissionAsks = 0;

  final refreshes = StreamController<String>.broadcast();
  final opened = StreamController<PushPayload>.broadcast();
  final foreground = StreamController<PushPayload>.broadcast();

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return permission;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => refreshes.stream;

  @override
  Future<PushPayload?> getInitialMessage() async => initial;

  @override
  Stream<PushPayload> get onMessageOpenedApp => opened.stream;

  @override
  Stream<PushPayload> get onMessage => foreground.stream;
}

class _Session extends Cubit<SessionState> {
  _Session(super.initial);

  void set(SessionState state) => emit(state);
}

class _Inbox implements NotificationInboxRepository {
  final marked = <String>[];
  bool fail = false;

  @override
  Future<void> markRead(String id) async {
    if (fail) throw Exception('offline');
    marked.add(id);
  }

  @override
  Future<InboxPage> list({DateTime? before, int limit = 50}) =>
      throw UnimplementedError();

  @override
  Future<int> markAllRead() => throw UnimplementedError();
}

const _parent = AuthSession(
  accessToken: 'a',
  role: UserRole.parent,
  userId: 'p1',
);
const _child = AuthSession(
  accessToken: 'a',
  role: UserRole.student,
  userId: 's1',
);

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

/// Full Step 5 push in the app: FCM token registration and tapped pushes.
void main() {
  group('push payload', () {
    test('reads route, notificationId and kind; blanks are missing', () {
      expect(
        PushPayload.fromData({
          'route': ' /homework ',
          'notificationId': 'n1',
          'kind': 'HOMEWORK_DUE',
          'extra': 'x',
        }),
        const PushPayload(
          route: '/homework',
          notificationId: 'n1',
          kind: 'HOMEWORK_DUE',
        ),
      );
      expect(
        PushPayload.fromData({'route': '', 'notificationId': 7}),
        const PushPayload(),
      );
    });
  });

  group('FCM token service', () {
    late _FakeMessaging messaging;
    late FakeHttpAdapter adapter;
    late FcmPushTokenService service;

    setUp(() {
      messaging = _FakeMessaging();
      adapter = FakeHttpAdapter({
        'POST /me/devices': (_) => (status: 204, body: null),
        'DELETE /me/devices': (_) => (status: 204, body: null),
      });
      service = FcmPushTokenService(
        ApiClient(
          baseUrl: 'http://test/api/v1',
          dio: Dio()..httpClientAdapter = adapter,
          readToken: () async => 't',
          onUnauthorized: () {},
        ),
        messaging,
        platform: 'ANDROID',
      );
    });

    List<String> calls() => [
      for (final r in adapter.requests) '${r.method} ${r.path} ${r.data}',
    ];

    test('register posts the token; unregister deletes it', () async {
      await service.register();
      await service.unregister();
      expect(messaging.permissionAsks, 1);
      expect(calls(), [
        'POST /me/devices {token: fcm-token-aaaaaaaaaaaaaaaaaaaa, platform: ANDROID}',
        'DELETE /me/devices {token: fcm-token-aaaaaaaaaaaaaaaaaaaa}',
      ]);
    });

    test('a refreshed token is re-registered until unregister', () async {
      await service.register();
      messaging.refreshes.add('fcm-token-bbbbbbbbbbbbbbbbbbbb');
      await _settle();
      await service.unregister();
      messaging.refreshes.add('fcm-token-cccccccccccccccccccc');
      await _settle();
      expect(calls(), [
        'POST /me/devices {token: fcm-token-aaaaaaaaaaaaaaaaaaaa, platform: ANDROID}',
        'POST /me/devices {token: fcm-token-bbbbbbbbbbbbbbbbbbbb, platform: ANDROID}',
        // The newest token is the one removed.
        'DELETE /me/devices {token: fcm-token-bbbbbbbbbbbbbbbbbbbb}',
      ]);
    });

    test('nothing is registered without permission or token', () async {
      messaging.permission = false;
      await service.register();
      messaging
        ..permission = true
        ..token = null;
      await service.register();
      await service.unregister();
      expect(adapter.requests, isEmpty);
    });

    test('a profile switch moves the token to the new account', () async {
      await service.register();
      await service.unregister();
      await service.register();
      expect(calls(), [
        'POST /me/devices {token: fcm-token-aaaaaaaaaaaaaaaaaaaa, platform: ANDROID}',
        'DELETE /me/devices {token: fcm-token-aaaaaaaaaaaaaaaaaaaa}',
        'POST /me/devices {token: fcm-token-aaaaaaaaaaaaaaaaaaaa, platform: ANDROID}',
      ]);
    });

    test('a register still running when signed out posts nothing', () async {
      final permission = Completer<bool>();
      final slow = _SlowPermission(messaging, permission.future);
      final racing = FcmPushTokenService(
        ApiClient(
          baseUrl: 'http://test/api/v1',
          dio: Dio()..httpClientAdapter = adapter,
          readToken: () async => 't',
          onUnauthorized: () {},
        ),
        slow,
        platform: 'ANDROID',
      );
      final registering = racing.register();
      await racing.unregister();
      permission.complete(true);
      await registering;
      expect(adapter.requests, isEmpty);
    });

    test('server errors reach the caller (the session ignores them)', () async {
      adapter.routes['POST /me/devices'] = (_) => (status: 500, body: null);
      await expectLater(service.register(), throwsA(anything));
    });
  });

  group('push injection', () {
    test('mock mode and no Firebase keep the no-op service', () {
      final sl = GetIt.asNewInstance();
      registerNotificationsFeature(
        sl,
        useMock: true,
        pushMessaging: _FakeMessaging(),
      );
      expect(sl<PushTokenService>(), isA<NoopPushTokenService>());
      expect(sl.isRegistered<PushMessaging>(), isFalse);
      expect(inboxRefreshSignal(sl), isNull);

      final real = GetIt.asNewInstance();
      registerNotificationsFeature(real, useMock: false);
      expect(real<PushTokenService>(), isA<NoopPushTokenService>());
      expect(inboxRefreshSignal(real), isNotNull);
    });
  });

  group('tapped pushes', () {
    late _FakeMessaging messaging;
    late _Inbox inbox;
    late InboxRefreshSignal refresh;
    late List<NotificationTarget> opened;
    late int pings;

    setUp(() {
      messaging = _FakeMessaging();
      inbox = _Inbox();
      refresh = InboxRefreshSignal();
      opened = [];
      pings = 0;
      refresh.addListener(() => pings++);
    });

    PushTapHandler handler(_Session session) => PushTapHandler(
      messaging: messaging,
      session: session,
      inbox: inbox,
      refresh: refresh,
      navigate: opened.add,
      sessionWait: const Duration(milliseconds: 200),
    );

    test('a tap opens the route and marks the item read', () async {
      final h = handler(_Session(const SessionState.authenticated(_child)));
      await h.start();
      messaging.opened.add(
        const PushPayload(route: '/homework', notificationId: 'n1'),
      );
      await _settle();
      await _settle();
      expect(opened, [(location: Routes.homework, push: true)]);
      expect(inbox.marked, ['n1']);
      expect(pings, 1);
      await h.dispose();
    });

    test('the launching push waits for the session to be restored', () async {
      messaging.initial = const PushPayload(
        route: '/parent/reports/r1',
        notificationId: 'n2',
      );
      final session = _Session(const SessionState.unknown());
      final starting = handler(session).start();
      await _settle();
      expect(opened, isEmpty);
      session.set(const SessionState.authenticated(_parent));
      await starting;
      expect(opened, [(location: Routes.storedReport('r1'), push: true)]);
      expect(inbox.marked, ['n2']);
    });

    test('ignored when nobody is signed in', () async {
      messaging.initial = const PushPayload(
        route: '/home',
        notificationId: 'n3',
      );
      await handler(_Session(const SessionState.unauthenticated())).start();
      expect(opened, isEmpty);
      expect(inbox.marked, isEmpty);
    });

    test('ignored when the session never settles', () async {
      messaging.initial = const PushPayload(
        route: '/home',
        notificationId: 'n3',
      );
      await handler(_Session(const SessionState.unknown())).start();
      expect(opened, isEmpty);
    });

    test('a child never opens a parent route', () async {
      final h = handler(_Session(const SessionState.authenticated(_child)));
      await h.open(
        const PushPayload(route: '/parent/reports', notificationId: 'n4'),
      );
      expect(opened, isEmpty);
      expect(inbox.marked, isEmpty);
    });

    test(
      'unknown route: marked read, stays put; read failures ignored',
      () async {
        final h = handler(_Session(const SessionState.authenticated(_parent)));
        await h.open(
          const PushPayload(route: '/nowhere', notificationId: 'n5'),
        );
        expect(opened, isEmpty);
        expect(inbox.marked, ['n5']);

        inbox.fail = true;
        await h.open(
          const PushPayload(route: '/parent/home', notificationId: 'n6'),
        );
        expect(opened, [(location: Routes.parentHome, push: false)]);
      },
    );

    test('a foreground push asks open inbox screens to reload', () async {
      final h = handler(_Session(const SessionState.authenticated(_parent)));
      await h.start();
      messaging.foreground.add(const PushPayload(route: '/parent/home'));
      await _settle();
      expect(pings, 1);
      expect(opened, isEmpty);
      await h.dispose();
      messaging.foreground.add(const PushPayload(route: '/parent/home'));
      await _settle();
      expect(pings, 1);
    });
  });

  testWidgets('ReloadOnInboxChange reloads while shown', (tester) async {
    final signal = InboxRefreshSignal();
    var reloads = 0;
    await tester.pumpWidget(
      ReloadOnInboxChange(
        signal: signal,
        onRefresh: (_) => reloads++,
        child: const SizedBox(),
      ),
    );
    signal.ping();
    expect(reloads, 1);
    await tester.pumpWidget(const SizedBox());
    signal.ping();
    expect(reloads, 1);
  });
}

/// Holds [requestPermission] until the test completes [_answer].
class _SlowPermission implements PushMessaging {
  _SlowPermission(this._inner, this._answer);

  final _FakeMessaging _inner;
  final Future<bool> _answer;

  @override
  Future<bool> requestPermission() => _answer;

  @override
  Future<String?> getToken() => _inner.getToken();

  @override
  Stream<String> get onTokenRefresh => _inner.onTokenRefresh;

  @override
  Future<PushPayload?> getInitialMessage() => _inner.getInitialMessage();

  @override
  Stream<PushPayload> get onMessageOpenedApp => _inner.onMessageOpenedApp;

  @override
  Stream<PushPayload> get onMessage => _inner.onMessage;
}
