import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/repositories/auth_repository.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';

/// In-memory [AuthRepository] for demo mode.
///
/// * Any valid Indian mobile gets a code; any 6-digit code except `000000` signs in.
/// * Child PINs are checked against [MockStudentRepository] (demo PIN: 1357).
/// * Sessions are not persisted: every cold start begins signed out.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._students);

  final MockStudentRepository _students;
  AuthSession? _session;
  AuthSession? _parent;

  static const _latency = Duration(milliseconds: 400);
  static const rejectedOtp = '000000';

  @override
  Future<void> requestOtp(String phone) => Future<void>.delayed(_latency);

  @override
  Future<AuthSession> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    await Future<void>.delayed(_latency);
    if (otp == rejectedOtp) {
      throw const Failure(
        code: 'INVALID_OTP',
        message: 'That code is not correct. Check the SMS and try again.',
        statusCode: 401,
      );
    }
    return _session = _parent = const AuthSession(
      accessToken: 'mock-parent-token',
      role: UserRole.parent,
      userId: 'parent_neha',
      displayName: 'Neha Sharma',
    );
  }

  @override
  Future<AuthSession> studentPinLogin({
    required String studentId,
    required String pin,
  }) async {
    await Future<void>.delayed(_latency);
    final student = _students.byId(studentId);
    if (student == null || !_students.checkPin(studentId, pin)) {
      throw const Failure(
        code: 'INVALID_CREDENTIALS',
        message: 'That PIN is not right. Try again.',
        statusCode: 401,
      );
    }
    return _session = AuthSession(
      accessToken: 'mock-student-token',
      role: UserRole.student,
      userId: student.id,
      displayName: student.name,
      student: student,
    );
  }

  @override
  Future<AuthSession?> restore() async => _session;

  @override
  Future<AuthSession?> endChildSession() async => _session = _parent;

  @override
  Future<void> signOut() async => _session = _parent = null;
}
