import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';

abstract interface class AuthRepository {
  Future<void> requestOtp(String phone);
  Future<AuthSession> verifyOtp({required String phone, required String otp});
  Future<AuthSession> studentPinLogin({
    required String studentId,
    required String pin,
  });

  /// Returns the persisted session, or null when signed out.
  Future<AuthSession?> restore();

  /// Ends a child's PIN session on a parent-held device and makes the parent session current
  /// again. Returns the parent session, or null when no parent is signed in on this device.
  Future<AuthSession?> endChildSession();

  /// Signs out everyone on this device (parent and any child session).
  Future<void> signOut();
}
