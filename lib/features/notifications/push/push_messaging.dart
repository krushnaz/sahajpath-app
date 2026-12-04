import 'package:equatable/equatable.dart';

/// The data part of a push sent by the backend (Full Step 5, `push-sender.ts`):
/// `{ route, notificationId, kind }`, all strings. Unknown keys are ignored.
class PushPayload extends Equatable {
  const PushPayload({this.route, this.notificationId, this.kind});

  /// Reads a FCM `RemoteMessage.data` map. Empty strings count as missing.
  factory PushPayload.fromData(Map<String, dynamic> data) {
    String? read(String key) {
      final value = data[key];
      if (value is! String) return null;
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    return PushPayload(
      route: read('route'),
      notificationId: read('notificationId'),
      kind: read('kind'),
    );
  }

  /// Server route, mapped to an app route by `notificationTarget`.
  final String? route;

  /// Inbox item id, marked read when the push is tapped.
  final String? notificationId;
  final String? kind;

  @override
  List<Object?> get props => [route, notificationId, kind];
}

/// The few Firebase Messaging calls the app uses, behind an interface so the token service and
/// the tap handler can be unit-tested without Firebase (see `FirebasePushMessaging`).
abstract interface class PushMessaging {
  /// Asks the OS for permission to show notifications (Android 13+ POST_NOTIFICATIONS; older
  /// Android grants it at install). Returns false when the user said no.
  Future<bool> requestPermission();

  /// This install's FCM registration token, or null when it cannot be read.
  Future<String?> getToken();

  /// New tokens issued by FCM (rare: reinstall, data cleared, token expiry).
  Stream<String> get onTokenRefresh;

  /// The push that launched the app from the terminated state by a tap, if any (once).
  Future<PushPayload?> getInitialMessage();

  /// Pushes tapped while the app was in the background.
  Stream<PushPayload> get onMessageOpenedApp;

  /// Pushes received while the app is in the foreground (the OS shows nothing for these).
  Stream<PushPayload> get onMessage;
}
