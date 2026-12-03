import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';

/// Demo family used in mock mode (matches the approved design).
abstract final class DemoStudents {
  static const aarav = Student(
    id: 'stu_aarav',
    name: 'Aarav',
    board: 'CBSE',
    grade: 6,
    language: 'en',
    interests: ['Cricket', 'Space', 'Coding'],
    gender: Gender.male,
    hasPin: true,
  );
  static const anya = Student(
    id: 'stu_anya',
    name: 'Anya',
    board: 'CBSE',
    grade: 3,
    language: 'en',
    interests: ['Drawing', 'Music', 'Animals'],
    gender: Gender.female,
    hasPin: true,
  );

  /// Demo PIN for every mock child.
  static const pin = '1357';
}

/// In-memory [StudentRepository] for demo mode. Holds state for the app session only.
class MockStudentRepository implements StudentRepository {
  MockStudentRepository({List<Student>? seed})
    : _students = [
        ...(seed ?? const [DemoStudents.aarav, DemoStudents.anya]),
      ];

  final List<Student> _students;
  final Map<String, String> _pins = {
    DemoStudents.aarav.id: DemoStudents.pin,
    DemoStudents.anya.id: DemoStudents.pin,
  };
  var _nextId = 1;

  static const _latency = Duration(milliseconds: 250);

  @override
  Future<List<Student>> list() async {
    await Future<void>.delayed(_latency);
    return List.unmodifiable(_students);
  }

  @override
  Future<Student> createWithConsent(
    NewStudent student, {
    required String consentVersion,
  }) async {
    await Future<void>.delayed(_latency);
    final created = Student(
      id: 'stu_new_${_nextId++}',
      name: student.name,
      board: student.board,
      grade: student.grade,
      language: student.language,
      interests: student.interests,
      gender: student.gender,
    );
    _students.add(created);
    return created;
  }

  @override
  Future<void> setPin(String studentId, String pin) async {
    await Future<void>.delayed(_latency);
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index < 0) {
      throw const Failure(code: 'NOT_FOUND', message: 'Profile not found.');
    }
    _pins[studentId] = pin;
    _students[index] = _students[index].copyWith(hasPin: true);
  }

  @override
  Future<Student> updateStudent(String studentId, StudentUpdate update) async {
    await Future<void>.delayed(_latency);
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index < 0) {
      throw const Failure(code: 'NOT_FOUND', message: 'Profile not found.');
    }
    if (update.isEmpty) {
      throw const Failure(code: 'BAD_REQUEST', message: 'Nothing to update.');
    }
    final school = update.school?.trim();
    final updated = _students[index].copyWith(
      name: update.name?.trim(),
      board: update.board,
      grade: update.grade,
      language: update.language,
      interests: update.interests,
      gender: update.gender,
      school: school == null || school.isEmpty ? null : school,
      clearSchool: school != null && school.isEmpty,
      dailyGoalMinutes: update.dailyGoalMinutes,
      clearDailyGoal: update.clearDailyGoal,
    );
    _students[index] = updated;
    return updated;
  }

  /// Used by the mock auth repository to check a child's PIN.
  bool checkPin(String studentId, String pin) => _pins[studentId] == pin;

  Student? byId(String studentId) {
    for (final s in _students) {
      if (s.id == studentId) return s;
    }
    return null;
  }
}
