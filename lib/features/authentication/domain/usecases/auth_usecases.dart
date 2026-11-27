import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/repositories/auth_repository.dart';

class RequestOtp {
  const RequestOtp(this._repository);
  final AuthRepository _repository;

  Future<void> call(String phone) => _repository.requestOtp(phone);
}

class VerifyOtp {
  const VerifyOtp(this._repository);
  final AuthRepository _repository;

  Future<AuthSession> call({required String phone, required String otp}) =>
      _repository.verifyOtp(phone: phone, otp: otp);
}

class StudentPinLogin {
  const StudentPinLogin(this._repository);
  final AuthRepository _repository;

  Future<AuthSession> call({required String studentId, required String pin}) =>
      _repository.studentPinLogin(studentId: studentId, pin: pin);
}

class RestoreSession {
  const RestoreSession(this._repository);
  final AuthRepository _repository;

  Future<AuthSession?> call() => _repository.restore();
}

class EndChildSession {
  const EndChildSession(this._repository);
  final AuthRepository _repository;

  Future<AuthSession?> call() => _repository.endChildSession();
}

class SignOut {
  const SignOut(this._repository);
  final AuthRepository _repository;

  Future<void> call() => _repository.signOut();
}
