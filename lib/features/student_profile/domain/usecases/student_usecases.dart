import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';

class ListStudents {
  const ListStudents(this._repository);
  final StudentRepository _repository;

  Future<List<Student>> call() => _repository.list();
}

class CreateStudent {
  const CreateStudent(this._repository);
  final StudentRepository _repository;

  Future<Student> call(NewStudent student, {required String consentVersion}) =>
      _repository.createWithConsent(student, consentVersion: consentVersion);
}

class SetStudentPin {
  const SetStudentPin(this._repository);
  final StudentRepository _repository;

  Future<void> call(String studentId, String pin) =>
      _repository.setPin(studentId, pin);
}

class UpdateStudent {
  const UpdateStudent(this._repository);
  final StudentRepository _repository;

  Future<Student> call(String studentId, StudentUpdate update) =>
      _repository.updateStudent(studentId, update);
}
