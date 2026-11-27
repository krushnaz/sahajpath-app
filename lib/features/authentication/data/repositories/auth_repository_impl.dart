import 'dart:convert';

import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/storage/secure_store.dart';
import 'package:sahajpath_app/features/authentication/data/models/auth_session_model.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/repositories/auth_repository.dart';

/// Contract (docs/API_DOCUMENTATION.md):
///   POST /auth/otp/request  { phone: "+91XXXXXXXXXX" }    -> 204
///   POST /auth/otp/verify   { phone, otp }               -> { accessToken, refreshToken, parent }
///   POST /auth/student/pin  { studentId, pin }           -> { accessToken, refreshToken, student }
///   POST /auth/refresh      { refreshToken }             -> { accessToken, refreshToken, principal }
///   POST /auth/logout       { refreshToken }             -> 204
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._api, this._store);

  final ApiClient _api;
  final SecureStore _store;

  /// The current session (parent, or a child's PIN session) — its token is sent with requests.
  static const sessionKey = 'sp_session';

  /// The parent's session, kept while a child uses the app so "Switch profile" needs no new OTP.
  static const parentSessionKey = 'sp_parent_session';

  /// Reads the stored access token; used by the API client's auth interceptor.
  Future<String?> readAccessToken() async => (await restore())?.accessToken;

  /// Renews the current session with its refresh token (called by the API client on a 401).
  ///
  /// Returns the new access token, or null when the session cannot be renewed (no refresh
  /// token, expired, revoked or account disabled) — the caller then signs out. Network errors
  /// are rethrown so a flaky connection does not sign anyone out.
  Future<String?> refreshAccessToken() async {
    final current = await restore();
    final refreshToken = current?.refreshToken;
    if (current == null || refreshToken == null) return null;
    try {
      final data = await _api.post(
        '/auth/refresh',
        body: {'refreshToken': refreshToken},
      );
      final renewed = AuthSessionModel.applyRefresh(current, data);
      await _persist(renewed);
      if (renewed.isParent) await _writeParent(renewed);
      return renewed.accessToken;
    } on Failure catch (failure) {
      if (failure.isNetwork) rethrow;
      return null;
    }
  }

  @override
  Future<void> requestOtp(String phone) async {
    await _api.post('/auth/otp/request', body: {'phone': phone});
  }

  @override
  Future<AuthSession> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    final data = await _api.post(
      '/auth/otp/verify',
      body: {'phone': phone, 'otp': otp},
    );
    final session = await _persist(AuthSessionModel.parentFromJson(data));
    await _writeParent(session);
    return session;
  }

  @override
  Future<AuthSession> studentPinLogin({
    required String studentId,
    required String pin,
  }) async {
    final data = await _api.post(
      '/auth/student/pin',
      body: {'studentId': studentId, 'pin': pin},
    );
    return _persist(AuthSessionModel.studentFromJson(data));
  }

  @override
  Future<AuthSession?> restore() => _read(sessionKey);

  @override
  Future<AuthSession?> endChildSession() async {
    final parent = await _read(parentSessionKey);
    if (parent == null) return null;
    final current = await restore();
    if (current != null && !current.isParent) await _revoke(current);
    return _persist(parent);
  }

  @override
  Future<void> signOut() async {
    final current = await restore();
    final parent = await _read(parentSessionKey);
    await _store.delete(sessionKey);
    await _store.delete(parentSessionKey);
    // Server-side revocation is best effort: local sign-out must work offline too.
    if (current != null) await _revoke(current);
    if (parent != null && parent.refreshToken != current?.refreshToken) {
      await _revoke(parent);
    }
  }

  Future<void> _revoke(AuthSession session) async {
    final token = session.refreshToken;
    if (token == null) return;
    try {
      await _api.post('/auth/logout', body: {'refreshToken': token});
    } on Failure {
      // Ignored: the token expires on its own; it is already gone from this device.
    }
  }

  Future<AuthSession?> _read(String key) async {
    final raw = await _store.read(key);
    if (raw == null) return null;
    try {
      return AuthSessionModel.fromStoredJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      // Corrupt or outdated payload: treat as signed out rather than crash on launch.
      await _store.delete(key);
      return null;
    }
  }

  Future<void> _writeParent(AuthSession session) => _store.write(
    parentSessionKey,
    jsonEncode(AuthSessionModel.toJson(session)),
  );

  Future<AuthSession> _persist(AuthSession session) async {
    await _store.write(
      sessionKey,
      jsonEncode(AuthSessionModel.toJson(session)),
    );
    return session;
  }
}
