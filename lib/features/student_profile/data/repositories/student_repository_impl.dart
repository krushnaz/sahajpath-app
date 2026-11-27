import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/student_profile/data/models/student_model.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';

/// Contract (docs/API_DOCUMENTATION.md, proposed):
///   GET  /students            -> { items: [Student] }
///   POST /consents            -> 201  body { documentVersion, scope }
///   POST /students            -> 201  Student
///   PUT  /students/:id/pin    -> 204  body { pin }
///   PATCH /students/:id       -> 200  Student (same shape as GET /students/:id)
///         body { name?, board?, grade?, language?, school?, interests? }
class StudentRepositoryImpl implements StudentRepository {
  StudentRepositoryImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<Student>> list() async {
    final data = await _api.get('/students');
    if (data is! Map<String, dynamic> || data['items'] is! List) {
      throw const Failure.unknown('Malformed students response.');
    }
    return (data['items'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(StudentModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<Student> createWithConsent(
    NewStudent student, {
    required String consentVersion,
  }) async {
    await _api.post(
      '/consents',
      body: {'documentVersion': consentVersion, 'scope': 'PARENT_CHILD_DATA'},
    );
    final data = await _api.post(
      '/students',
      body: StudentModel.newToJson(student),
    );
    if (data is! Map<String, dynamic>) {
      throw const Failure.unknown('Malformed student response.');
    }
    return StudentModel.fromJson(data);
  }

  @override
  Future<void> setPin(String studentId, String pin) async {
    await _api.put('/students/$studentId/pin', body: {'pin': pin});
  }

  @override
  Future<Student> updateStudent(String studentId, StudentUpdate update) async {
    final data = await _api.patch(
      '/students/$studentId',
      body: StudentModel.updateToJson(update),
    );
    if (data is! Map<String, dynamic>) {
      throw const Failure.unknown('Malformed student response.');
    }
    return StudentModel.fromJson(data);
  }
}
