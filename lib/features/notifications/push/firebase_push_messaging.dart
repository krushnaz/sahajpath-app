import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:sahajpath_app/features/notifications/push/push_messaging.dart';

/// Starts Firebase for push (Full Step 5). Returns false, and the app runs without push, when
/// it fails (no `google-services.json`, unsupported platform, Play services missing...).
/// Called from `main` in real mode only; mock mode and tests never touch Firebase.
Future<bool> initializeFirebasePush() async {
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    return true;
  } catch (error) {
    if (kDebugMode) debugPrint('[PUSH] Firebase not started: $error');
    return false;
  }
}

/// Runs in a background isolate when a push arrives while the app is not in the foreground.
/// The OS already shows the notification (the backend sends a `notification` block) and the
/// inbox is fetched from the server on the next open, so there is nothing to do here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

/// [PushMessaging] over `FirebaseMessaging.instance`. Requires [initializeFirebasePush] first.
class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging([FirebaseMessaging? messaging])
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  static PushPayload _payload(RemoteMessage message) =>
      PushPayload.fromData(message.data);

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized || AuthorizationStatus.provisional => true,
      _ => false,
    };
  }

  @override
  // The classic FCM registration token, which the backend sends to with HTTP v1 `message.token`.
  // firebase_messaging 17 deprecates it for FID registration (`register()` + `onRegistered`);
  // moving needs a backend change (FID direct send), so the token API stays for now.
  // ignore: deprecated_member_use
  Future<String?> getToken() => _messaging.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Future<PushPayload?> getInitialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _payload(message);
  }

  @override
  Stream<PushPayload> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(_payload);

  @override
  Stream<PushPayload> get onMessage =>
      FirebaseMessaging.onMessage.map(_payload);
}
