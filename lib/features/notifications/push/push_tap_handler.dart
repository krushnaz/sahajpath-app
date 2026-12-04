import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/notifications/domain/inbox_notification.dart';
import 'package:sahajpath_app/features/notifications/presentation/inbox_refresh.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/notifications/push/push_messaging.dart';

/// Opens the right screen when a push is tapped (Full Step 5), and tells open inbox screens to
/// reload when a push arrives in the foreground.
///
/// A tapped push is only handled for a signed-in account: on a cold start it waits for the
/// saved session to be restored, and it is ignored when nobody is signed in. A child session
/// never opens a parent-only route (`/parent...`); the router's redirect still applies to the
/// rest. The inbox item is marked read with the signed-in account's token, so the backend
/// refuses it if the push was for someone else.
class PushTapHandler {
  PushTapHandler({
    required this._messaging,
    required this._session,
    required this._navigate,
    this._inbox,
    this._refresh,
    this._sessionWait = const Duration(seconds: 30),
  });

  final PushMessaging _messaging;
  final StateStreamable<SessionState> _session;
  final void Function(NotificationTarget target) _navigate;
  final NotificationInboxRepository? _inbox;
  final InboxRefreshSignal? _refresh;
  final Duration _sessionWait;

  final _subscriptions = <StreamSubscription<PushPayload>>[];

  /// Handles the push that launched the app (if any) and listens for later ones.
  Future<void> start() async {
    _subscriptions
      ..add(_messaging.onMessageOpenedApp.listen((p) => unawaited(open(p))))
      ..add(_messaging.onMessage.listen((_) => _refresh?.ping()));
    try {
      final initial = await _messaging.getInitialMessage();
      if (initial != null) await open(initial);
    } catch (error) {
      if (kDebugMode) debugPrint('[PUSH] initial message: $error');
    }
  }

  /// Handles one tapped push. Public for tests.
  Future<void> open(PushPayload payload) async {
    final state = await _settledSession();
    final session = state?.session;
    if (state?.status != SessionStatus.authenticated || session == null) {
      return;
    }

    final target = notificationTarget(payload.route);
    final parentOnly = target?.location.startsWith('/parent') ?? false;
    if (parentOnly && !session.isParent) return;

    if (target != null) _navigate(target);

    final id = payload.notificationId;
    if (id != null && _inbox != null) {
      try {
        await _inbox.markRead(id);
      } catch (_) {
        // The item stays unread; the inbox shows it again.
      }
    }
    _refresh?.ping();
  }

  /// The session once restoring has finished, or null if it does not finish in time.
  Future<SessionState?> _settledSession() async {
    if (_session.state.status != SessionStatus.unknown) return _session.state;
    try {
      return await _session.stream
          .firstWhere((s) => s.status != SessionStatus.unknown)
          .timeout(_sessionWait);
    } catch (_) {
      return null;
    }
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }
}
