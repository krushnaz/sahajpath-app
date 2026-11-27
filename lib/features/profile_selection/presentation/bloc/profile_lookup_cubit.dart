import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

/// Finds one of the parent's children by id (used when the PIN screen is opened by URL rather
/// than from the chooser, which passes the [Student] directly).
class ProfileLookupCubit extends LoadCubit<Student> {
  ProfileLookupCubit(this._listStudents, this.studentId);

  final ListStudents _listStudents;
  final String studentId;

  @override
  Future<Student> fetch() async {
    final students = await _listStudents();
    for (final student in students) {
      if (student.id == studentId) return student;
    }
    throw const Failure(code: 'NOT_FOUND', message: 'Profile not found.');
  }
}
