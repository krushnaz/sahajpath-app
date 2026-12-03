import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';

import '../support/fake_http.dart';

void main() {
  ApiClient build(
    FakeHttpAdapter adapter, {
    String? token,
    void Function()? onUnauthorized,
  }) {
    final dio = Dio()..httpClientAdapter = adapter;
    return ApiClient(
      baseUrl: 'http://test/api/v1',
      dio: dio,
      readToken: () async => token,
      onUnauthorized: onUnauthorized ?? () {},
    );
  }

  test('attaches the bearer token', () async {
    final adapter = FakeHttpAdapter({
      'GET /students': (_) => (status: 200, body: {'items': []}),
    });
    await build(adapter, token: 'abc').get('/students');
    expect(adapter.requests.single.headers['Authorization'], 'Bearer abc');
  });

  test('maps API error bodies to Failure with code and status', () async {
    final adapter = FakeHttpAdapter({
      'POST /auth/student/pin': (_) => (
        status: 401,
        body: {'code': 'INVALID_CREDENTIALS', 'message': 'Wrong PIN'},
      ),
    });
    await expectLater(
      build(adapter).post('/auth/student/pin', body: {}),
      throwsA(
        isA<Failure>()
            .having((f) => f.code, 'code', 'INVALID_CREDENTIALS')
            .having((f) => f.statusCode, 'status', 401),
      ),
    );
  });

  test('network errors become Failure.network', () async {
    final adapter = FakeHttpAdapter({});
    await expectLater(
      build(adapter).get('/anything'),
      throwsA(isA<Failure>().having((f) => f.isNetwork, 'isNetwork', true)),
    );
  });

  group('describeDioError', () {
    test('connection failure names the URL, cause and a hint', () {
      final error = DioException.connectionError(
        requestOptions: RequestOptions(
          baseUrl: 'http://127.0.0.1:4000/api/v1',
          path: '/auth/otp/request',
          method: 'POST',
        ),
        reason: 'Connection refused',
      );
      final text = describeDioError(error);
      expect(
        text,
        contains('POST http://127.0.0.1:4000/api/v1/auth/otp/request'),
      );
      expect(text, contains('type: connectionError'));
      expect(text, contains('Connection refused'));
      expect(text, contains('hint: no response'));
    });

    test(
      'API error shows status and body but never the token or request body',
      () {
        final options = RequestOptions(
          baseUrl: 'http://test/api/v1',
          path: '/auth/student/pin',
          method: 'POST',
          headers: {'Authorization': 'Bearer secret-token'},
          data: {'pin': '1234'},
        );
        final text = describeDioError(
          DioException.badResponse(
            statusCode: 401,
            requestOptions: options,
            response: Response(
              requestOptions: options,
              statusCode: 401,
              data: {'code': 'INVALID_CREDENTIALS'},
            ),
          ),
        );
        expect(text, contains('status: 401'));
        expect(text, contains('INVALID_CREDENTIALS'));
        expect(text, isNot(contains('secret-token')));
        expect(text, isNot(contains('1234')));
        expect(text, isNot(contains('hint:')));
      },
    );
  });

  test('401 on an authenticated call triggers onUnauthorized', () async {
    var called = 0;
    final adapter = FakeHttpAdapter({
      'GET /students': (_) =>
          (status: 401, body: {'code': 'UNAUTHORIZED', 'message': 'x'}),
    });
    final client = build(adapter, token: 't', onUnauthorized: () => called++);
    await expectLater(client.get('/students'), throwsA(isA<Failure>()));
    expect(called, 1);
  });

  test(
    '401 on an unauthenticated call (bad login) does not sign out',
    () async {
      var called = 0;
      final adapter = FakeHttpAdapter({
        'POST /auth/otp/verify': (_) =>
            (status: 401, body: {'code': 'INVALID_OTP', 'message': 'x'}),
      });
      final client = build(adapter, onUnauthorized: () => called++);
      await expectLater(
        client.post('/auth/otp/verify', body: {}),
        throwsA(isA<Failure>()),
      );
      expect(called, 0);
    },
  );

  group('session renewal', () {
    ApiClient withRefresher(
      FakeHttpAdapter adapter, {
      required Future<String?> Function() refresher,
      required String Function() token,
      void Function()? onUnauthorized,
    }) {
      final dio = Dio()..httpClientAdapter = adapter;
      return ApiClient(
        baseUrl: 'http://test/api/v1',
        dio: dio,
        readToken: () async => token(),
        onUnauthorized: onUnauthorized ?? () {},
        refreshToken: refresher,
      );
    }

    FakeHandler acceptOnly(String good) =>
        (options) => options.headers['Authorization'] == 'Bearer $good'
        ? (status: 200, body: {'ok': true})
        : (status: 401, body: {'code': 'UNAUTHENTICATED', 'message': 'x'});

    test('renews once and retries the request with the new token', () async {
      var current = 'old';
      var refreshes = 0;
      final adapter = FakeHttpAdapter({'GET /students': acceptOnly('new')});
      final client = withRefresher(
        adapter,
        token: () => current,
        refresher: () async {
          refreshes++;
          return current = 'new';
        },
      );
      expect(await client.get('/students'), {'ok': true});
      expect(refreshes, 1);
      expect(adapter.requests.last.headers['Authorization'], 'Bearer new');
    });

    test('parallel 401s share a single refresh', () async {
      var current = 'old';
      var refreshes = 0;
      final adapter = FakeHttpAdapter({
        'GET /a': acceptOnly('new'),
        'GET /b': acceptOnly('new'),
      });
      final client = withRefresher(
        adapter,
        token: () => current,
        refresher: () async {
          refreshes++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return current = 'new';
        },
      );
      await Future.wait([client.get('/a'), client.get('/b')]);
      expect(refreshes, 1);
    });

    test('signs out when the session cannot be renewed', () async {
      var signedOut = 0;
      final adapter = FakeHttpAdapter({'GET /students': acceptOnly('never')});
      final client = withRefresher(
        adapter,
        token: () => 'old',
        refresher: () async => null,
        onUnauthorized: () => signedOut++,
      );
      await expectLater(client.get('/students'), throwsA(isA<Failure>()));
      expect(signedOut, 1);
    });

    test(
      'keeps the user signed in when renewal hits a network error',
      () async {
        var signedOut = 0;
        final adapter = FakeHttpAdapter({'GET /students': acceptOnly('never')});
        final client = withRefresher(
          adapter,
          token: () => 'old',
          refresher: () async => throw const Failure.network(),
          onUnauthorized: () => signedOut++,
        );
        await expectLater(client.get('/students'), throwsA(isA<Failure>()));
        expect(signedOut, 0);
      },
    );

    test('a 401 after a successful renewal signs out (no loop)', () async {
      var signedOut = 0;
      var refreshes = 0;
      final adapter = FakeHttpAdapter({'GET /students': acceptOnly('never')});
      final client = withRefresher(
        adapter,
        token: () => 'old',
        refresher: () async {
          refreshes++;
          return 'new';
        },
        onUnauthorized: () => signedOut++,
      );
      await expectLater(client.get('/students'), throwsA(isA<Failure>()));
      expect(refreshes, 1);
      expect(signedOut, 1);
    });

    test('auth endpoints never trigger a renewal', () async {
      var refreshes = 0;
      final adapter = FakeHttpAdapter({
        'POST /auth/refresh': (_) =>
            (status: 401, body: {'code': 'SESSION_EXPIRED', 'message': 'x'}),
      });
      final client = withRefresher(
        adapter,
        token: () => 'old',
        refresher: () async {
          refreshes++;
          return 'new';
        },
      );
      await expectLater(
        client.post('/auth/refresh', body: {}),
        throwsA(isA<Failure>()),
      );
      expect(refreshes, 0);
    });
  });
}
