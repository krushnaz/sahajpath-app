import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/storage/secure_store.dart';
import 'package:sahajpath_app/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';

import '../support/fake_http.dart';

void main() {
  late MemorySecureStore store;
  late FakeHttpAdapter adapter;
  late AuthRepositoryImpl repository;

  setUp(() {
    store = MemorySecureStore();
    adapter = FakeHttpAdapter({
      'POST /auth/otp/request': (_) => (status: 204, body: null),
      'POST /auth/otp/verify': (_) => (
        status: 200,
        body: {
          'accessToken': 'parent-token',
          'parent': {'id': 'p1', 'name': 'Asha'},
        },
      ),
      'POST /auth/student/pin': (_) => (
        status: 200,
        body: {
          'accessToken': 'student-token',
          'student': {
            'id': 's1',
            'name': 'Riya',
            'board': 'CBSE',
            'grade': 5,
            'language': 'mr',
            'interests': ['Cricket'],
          },
        },
      ),
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final api = ApiClient(
      baseUrl: 'http://test/api/v1',
      dio: dio,
      readToken: () async => null,
      onUnauthorized: () {},
    );
    repository = AuthRepositoryImpl(api, store);
  });

  test('verifyOtp returns a parent session and persists it', () async {
    final session = await repository.verifyOtp(
      phone: '+919876543210',
      otp: '123456',
    );
    expect(session.role, UserRole.parent);
    expect(session.accessToken, 'parent-token');
    expect(adapter.requests.last.data, {
      'phone': '+919876543210',
      'otp': '123456',
    });
    expect(await repository.restore(), session);
  });

  test('student PIN login carries the child profile', () async {
    final session = await repository.studentPinLogin(
      studentId: 'RIYA01',
      pin: '1234',
    );
    expect(session.role, UserRole.student);
    expect(session.student?.grade, 5);
    expect(session.student?.language, 'mr');
    expect(await repository.restore(), session);
  });

  test('signOut clears the stored session', () async {
    await repository.verifyOtp(phone: '+919876543210', otp: '123456');
    await repository.signOut();
    expect(await repository.restore(), isNull);
  });

  group('refresh tokens', () {
    late List<Map<String, dynamic>> refreshBodies;
    late List<Map<String, dynamic>> logoutBodies;
    late int refreshStatus;

    setUp(() {
      refreshBodies = [];
      logoutBodies = [];
      refreshStatus = 200;
      adapter.routes['POST /auth/otp/verify'] = (_) => (
        status: 200,
        body: {
          'accessToken': 'parent-token',
          'refreshToken': 'rt-1',
          'parent': {'id': 'p1', 'name': 'Asha'},
        },
      );
      adapter.routes['POST /auth/refresh'] = (o) {
        refreshBodies.add(o.data as Map<String, dynamic>);
        if (refreshStatus != 200) {
          return (
            status: refreshStatus,
            body: {'code': 'SESSION_EXPIRED', 'message': 'x'},
          );
        }
        return (
          status: 200,
          body: {
            'accessToken': 'parent-token-2',
            'refreshToken': 'rt-2',
            'principal': {'type': 'PARENT', 'id': 'p1'},
          },
        );
      };
      adapter.routes['POST /auth/logout'] = (o) {
        logoutBodies.add(o.data as Map<String, dynamic>);
        return (status: 204, body: null);
      };
    });

    test('stores the refresh token and rotates it on refresh', () async {
      await repository.verifyOtp(phone: '+919876543210', otp: '123456');
      expect((await repository.restore())?.refreshToken, 'rt-1');

      expect(await repository.refreshAccessToken(), 'parent-token-2');
      expect(refreshBodies.single, {'refreshToken': 'rt-1'});
      final renewed = await repository.restore();
      expect(renewed?.accessToken, 'parent-token-2');
      expect(renewed?.refreshToken, 'rt-2');
      expect(renewed?.displayName, 'Asha');
    });

    test('returns null when the server says the session is over', () async {
      await repository.verifyOtp(phone: '+919876543210', otp: '123456');
      refreshStatus = 401;
      expect(await repository.refreshAccessToken(), isNull);
    });

    test(
      'returns null without calling the server when there is no refresh token',
      () async {
        expect(await repository.refreshAccessToken(), isNull);
        expect(refreshBodies, isEmpty);
      },
    );

    test('signOut revokes the sign-in on the server', () async {
      await repository.verifyOtp(phone: '+919876543210', otp: '123456');
      await repository.signOut();
      expect(logoutBodies, [
        {'refreshToken': 'rt-1'},
      ]);
      expect(await repository.restore(), isNull);
    });

    test('signOut still works offline', () async {
      await repository.verifyOtp(phone: '+919876543210', otp: '123456');
      adapter.routes.remove('POST /auth/logout');
      await repository.signOut();
      expect(await repository.restore(), isNull);
    });
  });

  test('a corrupt stored session is discarded, not thrown', () async {
    await store.write(AuthRepositoryImpl.sessionKey, '{not json');
    expect(await repository.restore(), isNull);
    expect(await store.read(AuthRepositoryImpl.sessionKey), isNull);
  });
}
