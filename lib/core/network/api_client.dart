import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:sahajpath_app/core/errors/failure.dart';

typedef TokenReader = Future<String?> Function();

/// Renews the session. Returns the new access token, null when the session is over, and throws
/// on network errors (so a flaky connection does not sign the user out).
typedef TokenRefresher = Future<String?> Function();

/// Thin Dio wrapper: attaches the bearer token, maps errors to [Failure], and on a 401 from an
/// authenticated call renews the session once and retries. If renewal is impossible it reports
/// the 401 so the session layer can sign the user out.
class ApiClient {
  ApiClient({
    required String baseUrl,
    required this._readToken,
    required this._onUnauthorized,
    TokenRefresher? refreshToken,
    Dio? dio,
  }) : _refresher = refreshToken,
       _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = const Duration(seconds: 10)
      ..receiveTimeout = const Duration(seconds: 20)
      ..headers = {'Accept': 'application/json'};
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _readToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: _onError,
      ),
    );
  }

  static const _retriedKey = 'sp_retried_after_refresh';

  final Dio _dio;
  final TokenReader _readToken;
  final void Function() _onUnauthorized;
  final TokenRefresher? _refresher;

  /// Shared while a refresh is running, so parallel 401s trigger one refresh only.
  Future<String?>? _refreshing;

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final options = error.requestOptions;
    final hadToken = options.headers.containsKey('Authorization');
    // Sign-in/refresh/logout calls never trigger a refresh (no loops, bad PIN is not expiry).
    final isAuthCall = options.path.startsWith('/auth/');
    if (error.response?.statusCode != 401 || !hadToken || isAuthCall) {
      return handler.next(error);
    }

    final refresher = _refresher;
    if (refresher == null || options.extra[_retriedKey] == true) {
      _onUnauthorized();
      return handler.next(error);
    }

    String? newToken;
    try {
      newToken = await (_refreshing ??= refresher().whenComplete(
        () => _refreshing = null,
      ));
    } catch (refreshError) {
      // Could not reach the server to renew: fail this request, keep the user signed in.
      if (kDebugMode) {
        debugPrint('[API ERROR] session refresh failed: $refreshError');
      }
      return handler.next(error);
    }
    if (newToken == null) {
      _onUnauthorized();
      return handler.next(error);
    }

    options
      ..headers['Authorization'] = 'Bearer $newToken'
      ..extra[_retriedKey] = true;
    try {
      handler.resolve(await _dio.fetch<Object?>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<Object?> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<Object?> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<Object?> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<Object?> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  /// [body] is for endpoints that take one (`DELETE /me/devices { token }`).
  Future<Object?> delete(String path, {Object? body}) =>
      _send('DELETE', path, body: body);

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method),
      );
      return response.data;
    } on DioException catch (error) {
      _logError(error);
      throw mapDioError(error);
    }
  }
}

/// Prints the real cause of a failed request to the console in debug builds only, so
/// "Cannot reach the server" can be diagnosed (wrong base URL, timeout, TLS, refused...).
/// Release builds print nothing: responses may contain child data.
void _logError(DioException error) {
  if (!kDebugMode) return;
  debugPrint(describeDioError(error));
}

/// One readable block describing a failed request. Never includes the Authorization header or
/// the request body (OTP, PIN, tokens). Public for unit testing.
String describeDioError(DioException error) {
  final options = error.requestOptions;
  final response = error.response;
  final buffer = StringBuffer()
    ..writeln('[API ERROR] ${options.method} ${options.uri}')
    ..writeln('  type: ${error.type.name}');
  if (response != null) {
    buffer
      ..writeln('  status: ${response.statusCode}')
      ..writeln('  response: ${_truncate('${response.data}')}');
  }
  // For HTTP errors Dio's message is generic boilerplate; status + body above say more.
  if (response == null && error.message != null) {
    buffer.writeln('  message: ${error.message}');
  }
  if (error.error != null) {
    buffer.writeln('  cause: ${error.error.runtimeType}: ${error.error}');
  }
  if (response == null) {
    buffer.writeln(
      '  hint: no response from ${options.baseUrl} '
      '(server down, wrong API_BASE_URL, adb reverse missing, or timeout)',
    );
  }
  return buffer.toString().trimRight();
}

String _truncate(String text, [int max = 1000]) => text.length <= max
    ? text
    : '${text.substring(0, max)}... (${text.length} chars)';

/// Converts transport and API errors into [Failure]. Public for unit testing.
Failure mapDioError(DioException error) {
  final response = error.response;
  if (response == null) {
    return const Failure.network();
  }
  final data = response.data;
  if (data is Map<String, dynamic> && data['code'] is String) {
    return Failure(
      code: data['code'] as String,
      message: (data['message'] as String?) ?? 'Request failed.',
      statusCode: response.statusCode,
    );
  }
  return Failure(
    code: Failure.unknownCode,
    message: 'Request failed.',
    statusCode: response.statusCode,
  );
}
