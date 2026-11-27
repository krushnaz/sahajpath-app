import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

abstract interface class StudentRepository {
  Future<List<Student>> list();

  /// Records parent consent, then creates the child profile.
  Future<Student> createWithConsent(
    NewStudent student, {
    required String consentVersion,
  });

  /// Sets or resets the child's 4-digit PIN (parent only). Clears any lockout.
  Future<void> setPin(String studentId, String pin);

  /// Edits a child profile (`PATCH /students/:id`) and returns the updated profile.
  /// Throws a `Failure` (e.g. validation when the class is not offered by the board).
  Future<Student> updateStudent(String studentId, StudentUpdate update);
}
