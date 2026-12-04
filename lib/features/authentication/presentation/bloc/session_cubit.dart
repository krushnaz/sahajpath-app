import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/notifications/push/push_token_service.dart';

enum SessionStatus { unknown, authenticated, unauthenticated }

class SessionState extends Equatable {
  const SessionState._(this.status, this.session);

  const SessionState.unknown() : this._(SessionStatus.unknown, null);
  const SessionState.unauthenticated()
    : this._(SessionStatus.unauthenticated, null);
  const SessionState.authenticated(AuthSession session)
    : this._(SessionStatus.authenticated, session);

  final SessionStatus status;
  final AuthSession? session;

  @override
  List<Object?> get props => [status, session];
}

/// App-wide authentication state; the router redirects on it.
///
/// Push (Full Step 5): the device token is registered for whoever is signed in after every
/// sign-in, restore and profile switch, and unregistered before the session ends (while the
/// old access token still works). [PushTokenService] is a no-op until Firebase is set up.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this._restoreSession,
    required this._signOut,
    this._endChildSession,
    PushTokenService pushTokens = const NoopPushTokenService(),
  }) : _push = pushTokens,
       super(const SessionState.unknown());

  final RestoreSession _restoreSession;
  final SignOut _signOut;
  final EndChildSession? _endChildSession;
  final PushTokenService _push;

  /// Guards against re-entry: a failed unregister answering 401 must not start another
  /// sign-out.
  bool _signingOut = false;

  /// Restores the saved session. [minimumDuration] keeps the splash screen up long enough to be
  /// seen even when restoring is instant.
  Future<void> start({Duration minimumDuration = Duration.zero}) async {
    final results = await Future.wait<Object?>([
      _restoreSession(),
      Future<void>.delayed(minimumDuration),
    ]);
    final session = results.first as AuthSession?;
    emit(
      session == null
          ? const SessionState.unauthenticated()
          : SessionState.authenticated(session),
    );
    if (session != null) _registerPush();
  }

  void signedIn(AuthSession session) {
    emit(SessionState.authenticated(session));
    _registerPush();
  }

  /// Leaves a child's PIN session. On a parent's device this returns to the parent (profile
  /// chooser) without a new OTP; otherwise it signs out.
  Future<void> switchProfile() async {
    final current = state.session;
    if (current == null || current.isParent) return;
    await _unregisterPush();
    final parent = await _endChildSession?.call();
    if (parent == null) return signOut();
    emit(SessionState.authenticated(parent));
    _registerPush();
  }

  /// Signs out everyone on this device.
  Future<void> signOut() async {
    if (_signingOut) return;
    _signingOut = true;
    try {
      await _unregisterPush();
      await _signOut();
      emit(const SessionState.unauthenticated());
    } finally {
      _signingOut = false;
    }
  }

  /// Push is optional: never block or fail the session flow on it.
  void _registerPush() => unawaited(_quietly(_push.register));

  Future<void> _unregisterPush() => _quietly(_push.unregister);

  static Future<void> _quietly(Future<void> Function() call) async {
    try {
      await call().timeout(const Duration(seconds: 5));
    } catch (_) {
      // Ignored by design (see PushTokenService).
    }
  }
}
