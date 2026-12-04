import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/notifications/data/notification_inbox_repository_impl.dart';
import 'package:sahajpath_app/features/notifications/domain/inbox_notification.dart';
import 'package:sahajpath_app/features/notifications/presentation/inbox_refresh.dart';
import 'package:sahajpath_app/features/notifications/push/fcm_push_token_service.dart';
import 'package:sahajpath_app/features/notifications/push/push_messaging.dart';
import 'package:sahajpath_app/features/notifications/push/push_token_service.dart';

/// Registers the Full Step 5 inbox (`/me/notifications`, real mode only: mock mode keeps the
/// parent/child demo lists) and push.
///
/// [pushMessaging] is given by `main` when Firebase started (real mode only). Then the device
/// token is registered with FCM ([FcmPushTokenService]) and [PushMessaging] is available for
/// the tap handler. Without it (mock mode, tests, Firebase failed) push is a no-op.
/// Must run before the session cubit is first read.
void registerNotificationsFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
  PushMessaging? pushMessaging,
}) {
  final push = useMock ? null : pushMessaging;
  if (push != null) {
    sl
      ..registerSingleton<PushMessaging>(push)
      ..registerLazySingleton<PushTokenService>(
        () => FcmPushTokenService(sl(), sl()),
      );
  } else {
    sl.registerLazySingleton<PushTokenService>(
      () => const NoopPushTokenService(),
    );
  }
  if (!useMock) {
    sl
      ..registerLazySingleton<NotificationInboxRepository>(
        () => NotificationInboxRepositoryImpl(sl()),
      )
      ..registerLazySingleton(InboxRefreshSignal.new);
  }
}

/// The inbox refresh signal, or null in mock mode (screens then never reload on push).
InboxRefreshSignal? inboxRefreshSignal(GetIt sl) =>
    sl.isRegistered<InboxRefreshSignal>() ? sl<InboxRefreshSignal>() : null;
