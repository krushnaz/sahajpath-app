/// Registers this device for push notifications with the backend (Full Step 5):
///   POST   /me/devices { token, platform: ANDROID|IOS|WEB }  after sign-in
///   DELETE /me/devices { token }                            before sign-out
///
/// The session layer calls [register] after every sign-in/restore/profile switch and
/// [unregister] before the session ends, while the old access token is still valid.
/// Implementations must never throw: push is optional and must not block signing in or out.
abstract interface class PushTokenService {
  Future<void> register();
  Future<void> unregister();
}

/// Used in mock mode, in tests and when Firebase failed to start. It does nothing and calls no
/// API. Real mode uses `FcmPushTokenService`.
class NoopPushTokenService implements PushTokenService {
  const NoopPushTokenService();

  @override
  Future<void> register() async {}

  @override
  Future<void> unregister() async {}
}
