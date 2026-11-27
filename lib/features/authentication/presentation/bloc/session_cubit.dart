import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';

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
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this._restoreSession,
    required this._signOut,
    this._endChildSession,
  }) : super(const SessionState.unknown());

  final RestoreSession _restoreSession;
  final SignOut _signOut;
  final EndChildSession? _endChildSession;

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
  }

  void signedIn(AuthSession session) =>
      emit(SessionState.authenticated(session));

  /// Leaves a child's PIN session. On a parent's device this returns to the parent (profile
  /// chooser) without a new OTP; otherwise it signs out.
  Future<void> switchProfile() async {
    final current = state.session;
    if (current == null || current.isParent) return;
    final parent = await _endChildSession?.call();
    if (parent == null) return signOut();
    emit(SessionState.authenticated(parent));
  }

  /// Signs out everyone on this device.
  Future<void> signOut() async {
    await _signOut();
    emit(const SessionState.unauthenticated());
  }
}
