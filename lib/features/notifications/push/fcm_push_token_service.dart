import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/notifications/push/push_messaging.dart';
import 'package:sahajpath_app/features/notifications/push/push_token_service.dart';

/// Registers this install's FCM token for the signed-in parent or child (Full Step 5):
///   POST   /me/devices { token, platform }   on [register] and on every token refresh
///   DELETE /me/devices { token }             on [unregister]
///
/// The backend keeps one owner per token, so registering after a profile switch moves the
/// device to the new account. Nothing is registered when notification permission is refused.
/// Errors propagate to the caller, which ignores them (see `SessionCubit._quietly`); a refresh
/// that fails to post is retried at the next sign-in or app start.
class FcmPushTokenService implements PushTokenService {
  FcmPushTokenService(this._api, this._messaging, {String? platform})
    : _platform = platform ?? _currentPlatform();

  final ApiClient _api;
  final PushMessaging _messaging;
  final String _platform;

  /// The token posted for the current account, deleted on [unregister].
  String? _token;
  StreamSubscription<String>? _refreshes;

  /// Bumped by [unregister] so a [register] still in flight does not post the token for an
  /// account that has already signed out.
  int _generation = 0;

  static String _currentPlatform() =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';

  @override
  Future<void> register() async {
    final generation = ++_generation;
    if (!await _messaging.requestPermission()) return;
    if (generation != _generation) return;
    final token = await _messaging.getToken();
    if (token == null || token.isEmpty || generation != _generation) return;
    await _post(token);
    if (generation != _generation) return;
    _token = token;
    await _refreshes?.cancel();
    _refreshes = _messaging.onTokenRefresh.listen(
      (fresh) => unawaited(_onRefresh(fresh, generation)),
    );
  }

  Future<void> _onRefresh(String token, int generation) async {
    if (generation != _generation || token.isEmpty || token == _token) return;
    try {
      await _post(token);
      if (generation == _generation) _token = token;
    } catch (_) {
      // Retried at the next sign-in or app start.
    }
  }

  Future<void> _post(String token) =>
      _api.post('/me/devices', body: {'token': token, 'platform': _platform});

  @override
  Future<void> unregister() async {
    _generation++;
    final token = _token;
    _token = null;
    final refreshes = _refreshes;
    _refreshes = null;
    await refreshes?.cancel();
    if (token != null) {
      await _api.delete('/me/devices', body: {'token': token});
    }
  }
}
